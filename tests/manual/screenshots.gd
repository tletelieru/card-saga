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
	[&"escoba_table", PHONE, {}, 3],
	[&"escoba_table", PHONE, {&"theme": 2, &"players": 2}, 9],
	[&"escoba_table", SMALL, {&"text_size": 2, &"players": 3}, 7],
	[&"escoba_table", WIDE, {}, 8],
	[&"escoba_table", PHONE, {&"round_over": true}, 999],
	[&"escoba_table", PHONE, {&"open_scores": true}, 9],
	[&"result", PHONE, {&"game": &"escoba"}, 9999],
	[&"rules", PHONE, {&"game": &"escoba", &"tab": 1}, 0],
	[&"setup", PHONE, {&"game": &"escoba"}, 0],
	[&"home", PHONE, {&"pick": true}, 0],
	[&"lobby", PHONE, {&"game": &"escoba"}, 0],
	[&"trebol_table", PHONE, {}, 9],
	[&"trebol_table", PHONE, {&"theme": 2, &"until": 6}, 20],
	[&"trebol_table", SMALL, {&"text_size": 2, &"until": 6, &"players": 3}, 24],
	[&"trebol_table", SMALL, {&"text_size": 2, &"players": 3}, 5],
	[&"trebol_table", WIDE, {&"until": 6}, 30],
	[&"trebol_table", PHONE, {&"round_over": true}, 999],
	[&"trebol_table", PHONE, {&"open_scores": true, &"until": 3}, 9],
	[&"result", PHONE, {&"game": &"trebol"}, 9999],
	[&"rules", PHONE, {&"game": &"trebol", &"tab": 2}, 0],
	[&"home", PHONE, {&"pick": true}, 0],
	[&"tele_table", PHONE, {}, 17],
	[&"tele_table", PHONE, {&"theme": 2, &"players": 6}, 32],
	[&"tele_table", SMALL, {&"text_size": 2, &"players": 5}, 41],
	[&"tele_table", WIDE, {&"players": 6}, 40],
	[&"tele_table", PHONE, {&"round_over": true, &"bots": true}, 9999],
	[&"tele_table", PHONE, {&"open_scores": true, &"until": 3, &"bots": true}, 9],
	[&"result", PHONE, {&"game": &"tele", &"bots": true}, 9999],
	[&"rules", PHONE, {&"game": &"tele", &"tab": 1}, 0],
	[&"carioca_table", PHONE, {&"bots": true, &"until": 2}, 40],
	[&"carioca_table", PHONE, {&"theme": 2, &"players": 5, &"bots": true, &"until": 7}, 150],
	[&"carioca_table", SMALL, {&"text_size": 2, &"players": 5, &"bots": true, &"until": 5}, 70],
	[&"carioca_table", WIDE, {&"players": 5, &"bots": true, &"until": 4}, 60],
	[&"carioca_table", PHONE, {&"round_over": true, &"bots": true}, 9999],
	[&"carioca_table", PHONE, {&"open_scores": true, &"until": 9, &"bots": true}, 9],
	[&"result", PHONE, {&"game": &"carioca", &"bots": true}, 9999],
	[&"rules", PHONE, {&"game": &"carioca", &"tab": 1}, 0],
	[&"carioca_table", PHONE, {&"laying": true, &"bots": true, &"until": 5}, 12],
	[&"setup", PHONE, {&"game": &"one"}, 0],
	[&"one_table", PHONE, {&"bots": true}, 9],
	[&"one_table", PHONE, {&"theme": 2, &"players": 6, &"bots": true}, 24],
	[&"one_table", SMALL, {&"text_size": 2, &"players": 6}, 40],
	[&"one_table", WIDE, {&"players": 5, &"bots": true}, 20],
	[&"one_table", PHONE, {&"round_over": true, &"bots": true}, 9999],
	[&"one_table", PHONE, {&"color": true, &"bots": true}, 5],
	[&"result", PHONE, {&"game": &"one", &"bots": true}, 9999],
	[&"rules", PHONE, {&"game": &"one", &"tab": 1}, 0],
	[&"rules", PHONE, {&"game": &"one", &"tab": 2}, 0],
	[&"lobby", PHONE, {&"game": &"one"}, 0],
	[
		&"escoba_table",
		PHONE,
		{&"round_over": true, &"reduced_motion": false, &"outcome": true},
		999
	],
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
	var only := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		only = argument.split(",")
	for index in SHOTS.size():
		if not only.is_empty() and not str(index) in only:
			continue
		var values: Dictionary = settings.get(&"_values")
		values.assign(saved)
		values.merge({&"theme": 1, &"language": "es", &"player_name": "Nico"}, true)
		values.merge({&"reduced_motion": true, &"music": false, &"effects": false}, true)
		values.merge(SHOTS[index][2] as Dictionary, true)
		settings.call(&"_apply")
		var extra: Dictionary = SHOTS[index][2]
		var game: StringName = extra.get(&"game", _game_of(SHOTS[index][0] as StringName))
		router.set(&"game", game)
		_play(session, game, extra, SHOTS[index][3] as int)
		var host := SubViewport.new()
		host.size = SHOTS[index][1]
		host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(host)
		var screens: Dictionary = router.get(&"SCREENS")
		var path: String = screens[SHOTS[index][0]]
		if SHOTS[index][0] == &"lobby":
			await _open_table(root.get_node(^"Lobby"), game)
			root.get_node(^"Lobby").set(&"server", SHOTS[index][2].get(&"server", ""))
		if SHOTS[index][2].has(&"away"):
			await _lose_guest(root.get_node(^"Lobby"), session)
		var screen: Node = (load(path) as PackedScene).instantiate()
		host.add_child(screen)
		await process_frame
		if extra.has(&"open_scores"):
			screen.call(&"_show_scores")
		if extra.has(&"outcome"):
			for frame in 4:
				await process_frame
			for piece in screen.find_children("*", "OxOutcome", true, false):
				piece.set(&"elapsed", 1.1)
		if extra.has(&"laying"):
			screen.call(&"_on_lay_down")
		if extra.has(&"color"):
			screen.call(&"_open_starting_picker")
		if extra.has(&"tab"):
			screen.call(&"_fill", extra[&"tab"])
		if extra.has(&"pick"):
			screen.call(&"_on_mode", 0)
		for frame in 8:
			await process_frame
		host.get_texture().get_image().save_png("%s/%02d_%s.png" % [OUTPUT, index, SHOTS[index][0]])
		host.queue_free()
		await process_frame
	session.call(&"leave")
	root.get_node(^"Lobby").call(&"leave")
	quit()


func _game_of(screen: StringName) -> StringName:
	var name := String(screen)
	return StringName(name.trim_suffix("_table")) if name.ends_with("_table") else &"brisca"


func _open_table(lobby: Node, game: StringName = &"brisca") -> void:
	if lobby.call(&"is_active") and lobby.get(&"client").room["game"] != String(game):
		_guests.clear()
		lobby.call(&"leave")
	if not lobby.call(&"is_active"):
		lobby.call(&"create_table", game, 4, &"medium", 45)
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


func _play(session: Node, game: StringName, extra: Dictionary, moves: int) -> void:
	if moves == 0:
		return
	session.call(&"start", game, extra.get(&"players", 4), &"easy", false, 5)
	session.set(&"fresh", false)
	session.set(&"paused", true)
	var host: Object = session.get(&"_host")
	host.set(&"bot_delay_ms", 0)
	host.set(&"reaction_scale", 0.0)
	var done := 0
	var from := 0
	for step in 20000:
		var view: Dictionary = session.call(&"view")
		if view["over"] or (extra.has(&"round_over") and view["round_over"]):
			return
		if view.get("round_over", false) and not (view["waiting"] as PackedInt32Array).is_empty():
			session.call(&"submit", {"type": &"next"})
			continue
		var legal: Array[Dictionary] = view["legal"]
		if game == &"one" and view["turn"] != 0:
			legal = []
		if view.get("round", 1) < extra.get(&"until", 1):
			from = host.get(&"seq")
		if done - from >= moves and not legal.is_empty():
			return
		if legal.is_empty():
			host.call(&"advance", step)
			OS.delay_usec(100)
			continue
		var action := legal[-1]
		if extra.has(&"bots"):
			action = GameRegistry.module(game).create_bot(&"easy").choose(view, legal, step, 0)
		session.call(&"submit", action)
		done = host.get(&"seq")
