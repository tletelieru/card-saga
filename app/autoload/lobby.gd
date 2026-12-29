extends Node

signal room_changed
signal status_changed
signal failed(reason: StringName)
signal ended(reason: StringName)

const SAVE_SECONDS := 20.0
const ONLINE_CONNECT_MS := 10000

var client: RoomClient
var hotspot := false
var scanned: JoinLink
var server := ""
var end_reason := &""
var _room: Room
var _gate: RoomGate
var _server: WebSocketHost
var _caller: LanDiscovery
var _hosts: Array[String] = []
var _port := 0
var _round := 0
var _room_at := 0
var _leaving: Array[RoomClient] = []
var _closing: Array[RoomGate] = []
var _closing_until := 0
var _old_servers: Array[WebSocketHost] = []
var _since_save := 0.0


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	_finish_leaving(now)
	if _room != null:
		_room.tick(_gate.poll(now))
	if _caller != null:
		_caller.poll(now)
	if client != null:
		client.poll(now)
		_since_save += delta
		if _since_save > SAVE_SECONDS:
			_since_save = 0.0
			_remember()


func is_supported() -> bool:
	return not OS.has_feature("web")


func is_active() -> bool:
	return client != null


func is_online() -> bool:
	return client != null and not server.is_empty()


func app_version() -> String:
	return ProjectSettings.get_setting("application/config/version")


func is_host() -> bool:
	return _room != null


func link() -> JoinLink:
	if is_online():
		return JoinLink.online(server, client.code)
	var hosts := LanDiscovery.addresses() if is_host() else _hosts
	return JoinLink.create(hosts, _port, client.code)


func create_table(
	game: StringName, players: int, level: StringName, turn_seconds: int, options: Dictionary = {}
) -> Error:
	var room := Room.create(game, players, level)
	room.turn_seconds = turn_seconds
	room.options = GameRegistry.module(game).clean_options(options)
	return _open(room, "")


func resume_table(saved: Dictionary) -> Error:
	var room := Room.continue_match(saved["host"] as MatchHost)
	room.turn_seconds = saved["details"].get("turn_seconds", room.turn_seconds)
	return _open(room, room.creator_token())


func join(hosts: Array[String], port: int, code: String, token: String = "") -> void:
	leave()
	_hosts = hosts
	_port = port
	var openers: Array[Callable] = []
	for address in hosts:
		openers.append(WebSocketClient.open.bind("ws://%s:%d" % [address, port]))
	_use(RoomClient.create(openers, code, Settings.text(&"player_name"), token))


func create_online(
	game: StringName, players: int, level: StringName, turn_seconds: int, options: Dictionary = {}
) -> void:
	var request := {
		"game": String(game),
		"players": players,
		"level": String(level),
		"turn_seconds": turn_seconds,
		"options": options,
	}
	_go_online("", "", request)


func join_online(code: String, token: String = "") -> void:
	_go_online(code, token, {})


func rejoin(table: Dictionary) -> void:
	if not (table["server"] as String).is_empty():
		join_online(table["code"] as String, table["token"] as String)
		return
	var hosts: Array[String] = []
	hosts.assign(table["hosts"] as Array)
	join(hosts, table["port"] as int, table["code"] as String, table["token"] as String)


func leave() -> void:
	if client == null:
		return
	var old := client
	client = null
	server = ""
	_disconnect(old)
	old.leave()
	_leaving.append(old)
	RecentTable.clear()
	_shut()


func away_seconds(seat: int) -> int:
	var details := client.seat(seat)
	if details["online"] or details["bot"]:
		return -1
	var away: int = details["away_ms"] + Time.get_ticks_msec() - _room_at
	return maxi(ceili((Room.COVER_AFTER_MS - away) / 1000.0), 0)


func _go_online(code: String, token: String, request: Dictionary) -> void:
	leave()
	server = ServerLogin.address
	var opener := WebSocketClient.open.bind(ServerAddress.socket_url(server), ONLINE_CONNECT_MS)
	var next := RoomClient.create([opener], code, Settings.text(&"player_name"), token)
	next.login = ServerLogin.fields()
	next.create_request = request
	_use(next)


func _open(room: Room, token: String) -> Error:
	leave()
	var server := WebSocketHost.new()
	var error := server.listen()
	if error != OK:
		return error
	_server = server
	_port = server.port
	_room = room
	_room.bot_name = tr("BOT_NAME")
	_room.match_changed.connect(_on_match_changed)
	_room.match_ended.connect(SavedMatch.clear)
	_gate = RoomGate.for_room(room)
	_gate.add_transport(server)
	var inside := LoopbackTransport.create_host()
	_gate.add_transport(inside)
	_caller = LanDiscovery.new()
	_use(RoomClient.create([inside.create_client], room.code, Settings.text(&"player_name"), token))
	return OK


func _use(next: RoomClient) -> void:
	client = next
	client.app_version = app_version()
	end_reason = &""
	_round = 0
	client.joined.connect(_remember)
	client.room_changed.connect(_on_room_changed)
	client.status_changed.connect(status_changed.emit)
	client.view_received.connect(_on_view)
	client.rejected.connect(Session.refuse)
	client.refused.connect(_on_refused)
	client.closed.connect(_on_closed)
	DisplayServer.screen_set_keep_on(true)


func _disconnect(old: RoomClient) -> void:
	old.joined.disconnect(_remember)
	old.room_changed.disconnect(_on_room_changed)
	old.status_changed.disconnect(status_changed.emit)
	old.view_received.disconnect(_on_view)
	old.rejected.disconnect(Session.refuse)
	old.refused.disconnect(_on_refused)
	old.closed.disconnect(_on_closed)


func _shut() -> void:
	DisplayServer.screen_set_keep_on(false)
	if _room == null:
		return
	_caller.stop()
	_caller = null
	_closing.append(_gate)
	_old_servers.append(_server)
	_closing_until = Time.get_ticks_msec() + RoomClient.LINGER_MS * 2
	_room = null
	_gate = null
	_server = null


func _finish_leaving(now: int) -> void:
	for gate in _closing:
		gate.poll(now)
	for old in _leaving.duplicate() as Array[RoomClient]:
		old.poll(now)
		if old.is_drained():
			_leaving.erase(old)
	if not _closing.is_empty() and now > _closing_until:
		for server in _old_servers:
			server.stop()
		_old_servers.clear()
		_closing.clear()


func _on_room_changed() -> void:
	_room_at = Time.get_ticks_msec()
	if _caller != null:
		(
			_caller
			. announce(
				{
					"id": _room.id,
					"port": _port,
					"name": Settings.text(&"player_name"),
					"game": String(_room.game),
					"taken": _room.people(),
					"seats": _room.players,
				}
			)
		)
	room_changed.emit()


func _on_view(view: Dictionary, _seq: int) -> void:
	if client.round_number != _round:
		_round = client.round_number
		if not view["over"]:
			Session.follow(client)
			Router.open_table()
			return
	Session.receive()


func _on_refused(reason: StringName) -> void:
	_drop(reason)
	failed.emit(reason)


func _on_closed(reason: StringName) -> void:
	_drop(reason)
	ended.emit(reason)


func _drop(reason: StringName) -> void:
	end_reason = reason
	_disconnect(client)
	client = null
	server = ""
	if not reason in [&"lost", &"unreachable"]:
		RecentTable.clear()
	_shut()


func _on_match_changed(host: MatchHost) -> void:
	if host.is_over():
		return
	var details := {
		"mode": &"local", "level": _room.level, "hints": false, "turn_seconds": _room.turn_seconds
	}
	var error := SavedMatch.write(host, details)
	if error != OK:
		push_error("Match not saved: %s" % error_string(error))


func _remember() -> void:
	if is_host() or client == null or not client.is_joined():
		return
	var owner_name := ""
	for seat: Dictionary in client.room["seats"]:
		if seat["player"] == client.room["creator"]:
			owner_name = seat["name"]
	(
		RecentTable
		. write(
			{
				"hosts": Array(_hosts),
				"port": _port,
				"server": server,
				"code": client.code,
				"token": client.token,
				"game": String(client.room["game"]),
				"owner": owner_name,
				"at": int(Time.get_unix_time_from_system()),
			}
		)
	)
