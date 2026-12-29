extends SceneTree

const URL := "ws://127.0.0.1:47790/ws"
const LIMIT_MS := 5000

var _clients: Array[Object] = []
var _sent: Dictionary[Object, int] = {}
var _waits := PackedInt32Array()
var _over := 0
var _lost := 0
var _game := "brisca"
var _refused: Dictionary[String, int] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var rooms := args[0].to_int() if args.size() > 0 else 100
	var level := args[1] if args.size() > 1 else "medium"
	var seconds := args[2].to_int() if args.size() > 2 else 60
	var url := args[3] if args.size() > 3 else URL
	_game = args[4] if args.size() > 4 else "brisca"
	for index in rooms:
		_clients.append(_open(url, index, level))
		await _step(20)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < seconds * 1000 and _over < rooms:
		await _step(0)
	var joined := _clients.filter(func(client: Object) -> bool: return client.call(&"is_joined"))
	_waits.sort()
	print(
		(
			JSON
			. stringify(
				{
					"rooms": rooms,
					"game": _game,
					"level": level,
					"joined": joined.size(),
					"finished": _over,
					"lost": _lost,
					"refused": _refused,
					"actions": _waits.size(),
					"median_ms": _at(0.5),
					"p95_ms": _at(0.95),
					"p99_ms": _at(0.99),
					"max_ms": _at(1.0),
				}
			)
		)
	)
	for client in _clients:
		client.call(&"leave")
	await _step(1000)
	quit()


func _open(url: String, index: int, level: String) -> Object:
	var opener := func() -> Transport:
		var transport := WebSocketClient.open("ws://127.0.0.1:1")
		var socket := WebSocketHost.new_socket()
		socket.handshake_headers = [
			"X-Forwarded-For: 198.51.%d.%d" % [index / 250, index % 250 + 1]
		]
		transport.set(&"_socket", socket)
		transport.set(&"_done", socket.connect_to_url(url) != OK)
		transport.set(&"_limit", 15000)
		return transport
	var client := RoomClient.create([opener], "", "Carga")
	client.login = {
		"user": OS.get_environment("CARD_SAGA_USER"),
		"password": OS.get_environment("CARD_SAGA_PASSWORD")
	}
	client.create_request = {"game": _game, "players": 4, "level": level, "turn_seconds": 45}
	client.joined.connect(client.start, CONNECT_ONE_SHOT)
	client.refused.connect(
		func(reason: StringName) -> void:
			_refused[String(reason)] = _refused.get(String(reason), 0) + 1
	)
	client.status_changed.connect(
		func() -> void: _lost += 1 if client.status == RoomClient.Status.LOST else 0
	)
	client.view_received.connect(_on_view.bind(client))
	return client


func _on_view(view: Dictionary, _seq: int, client: RoomClient) -> void:
	if _sent.has(client):
		_waits.append(Time.get_ticks_msec() - _sent[client])
		_sent.erase(client)
	if view["over"]:
		_over += 1
		return
	if view.get("round_over", false):
		if client.my_seat() in (view["waiting"] as PackedInt32Array):
			client.submit({"type": "next"})
		return
	var legal: Array = view["legal"]
	if not legal.is_empty():
		_sent[client] = Time.get_ticks_msec()
		client.submit(legal[0 if _game == "one" else -1] as Dictionary)


func _step(milliseconds: int) -> void:
	var end := Time.get_ticks_msec() + milliseconds
	while true:
		for client in _clients:
			client.call(&"poll", Time.get_ticks_msec())
		await process_frame
		OS.delay_msec(4)
		if Time.get_ticks_msec() >= end:
			return


func _at(part: float) -> int:
	return -1 if _waits.is_empty() else _waits[int((_waits.size() - 1) * part)]
