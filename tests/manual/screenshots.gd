extends SceneTree

const OUTPUT := "res://build/screens"
const PHONE := Vector2i(390, 844)
const SMALL := Vector2i(360, 640)
const WIDE := Vector2i(1280, 800)
const SHOTS: Array[Array] = [
	[&"welcome", PHONE, {}, 0],
	[&"home", PHONE, {}, 9],
	[&"settings", PHONE, {}, 0],
	[&"home", PHONE, {&"theme": 2}, 0],
	[&"settings", SMALL, {&"theme": 2, &"text_size": 2}, 0],
	[&"home", SMALL, {&"text_size": 2, &"pixel_font": false}, 0],
	[&"home", WIDE, {&"language": "en"}, 0],
	[&"setup", PHONE, {}, 0],
	[&"rules", PHONE, {}, 0],
	[&"history", PHONE, {}, 0],
	[&"brisca_table", PHONE, {}, 9],
	[&"brisca_table", PHONE, {&"theme": 2}, 22],
	[&"brisca_table", SMALL, {&"text_size": 2, &"players": 3}, 7],
	[&"brisca_table", WIDE, {}, 14],
	[&"result", PHONE, {}, 99],
	[&"local", PHONE, {}, 0],
	[&"connect", PHONE, {}, 0],
	[&"lobby", PHONE, {}, 0],
	[&"lobby", SMALL, {&"theme": 2, &"text_size": 2}, 0],
	[&"brisca_table", PHONE, {&"away": true}, 0],
	[&"result", SMALL, {&"text_size": 2, &"theme": 2}, 99],
	[&"access", PHONE, {}, 0],
	[&"online", PHONE, {}, 0],
	[&"lobby", PHONE, {&"server": "https://juego.example.com"}, 0],
	[&"access", SMALL, {&"text_size": 2, &"theme": 2}, 0],
]

var _action_id := 0
var _guests: Array[Object] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var settings := root.get_node(^"Settings")
	var router := root.get_node(^"Router")
	var session := root.get_node(^"Session")
	var saved: Dictionary = (settings.get(&"_values") as Dictionary).duplicate()
	(load("res://app/storage/saved_match.gd") as GDScript).set(&"path", "user://shot_match.save")
	(load("res://app/storage/history_store.gd") as GDScript).set(
		&"path", "user://shot_history.json"
	)
	for index in SHOTS.size():
		var values: Dictionary = settings.get(&"_values")
		values.assign(saved)
		values.merge({&"theme": 1, &"language": "es", &"player_name": "Nico"}, true)
		values.merge({&"reduced_motion": true, &"music": false, &"effects": false}, true)
		values.merge(SHOTS[index][2] as Dictionary, true)
		settings.call(&"_apply")
		var players: int = SHOTS[index][2].get(&"players", 4)
		_play(session, players, SHOTS[index][3] as int)
		var host := SubViewport.new()
		host.size = SHOTS[index][1]
		host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(host)
		var screens: Dictionary = router.get(&"SCREENS")
		var path: String = screens[SHOTS[index][0]]
		if SHOTS[index][0] == &"lobby":
			await _open_table(root.get_node(^"Lobby"))
			root.get_node(^"Lobby").set(&"server", SHOTS[index][2].get(&"server", ""))
		if SHOTS[index][2].has(&"away"):
			await _lose_guest(root.get_node(^"Lobby"), session)
		host.add_child((load(path) as PackedScene).instantiate())
		for frame in 8:
			await process_frame
		host.get_texture().get_image().save_png("%s/%02d_%s.png" % [OUTPUT, index, SHOTS[index][0]])
		host.queue_free()
		await process_frame
	session.call(&"leave")
	root.get_node(^"Lobby").call(&"leave")
	quit()


func _open_table(lobby: Node) -> void:
	if not lobby.call(&"is_active"):
		lobby.call(&"create_table", &"brisca", 4, &"medium", 45)
		for frame in 20:
			await process_frame
		var room: Object = lobby.get(&"_room")
		var gate: Object = lobby.get(&"_gate")
		var inside: Object = (gate.get(&"_links") as Dictionary).keys()[1]
		for person: String in ["Rocío", "Ana"]:
			var opener: Callable = inside.create_client
			var client: Object = (load("res://net/session/room_client.gd") as GDScript).call(
				&"create", [opener] as Array[Callable], room.get(&"code"), person
			)
			_guests.append(client)
			for step in 10:
				client.call(&"poll", Time.get_ticks_msec())
				await process_frame
		_guests[0].call(&"set_ready", true)
	for frame in 10:
		await process_frame


func _lose_guest(lobby: Node, session: Node) -> void:
	await _open_table(lobby)
	_guests[1].call(&"set_ready", true)
	await process_frame
	await process_frame
	(lobby.get(&"client") as Object).call(&"start")
	for frame in 10:
		await process_frame
	session.set(&"fresh", false)
	(lobby.get(&"_room") as Object).call(&"drop", _link_of(lobby))


func _link_of(lobby: Node) -> Object:
	var members: Dictionary = (lobby.get(&"_room") as Object).get(&"_members")
	return members[1].link


func _play(session: Node, players: int, moves: int) -> void:
	if moves == 0:
		return
	session.call(&"start", &"brisca", players, &"easy", false, 5)
	session.set(&"fresh", false)
	session.set(&"paused", true)
	var host: Object = session.get(&"_host")
	host.set(&"bot_delay_ms", 0)
	var done := 0
	for step in 20000:
		var view: Dictionary = session.call(&"view")
		if view["over"]:
			return
		var legal: Array[Dictionary] = view["legal"]
		if done >= moves and not legal.is_empty():
			return
		if legal.is_empty():
			host.call(&"advance", step)
			OS.delay_usec(100)
			continue
		session.call(&"submit", legal[-1])
		done = (view["tricks"] as Array).size() * players
