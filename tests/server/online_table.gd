class_name OnlineTable
extends RefCounted

const LOGIN: Dictionary = {"user": "familia", "password": "clave-larga"}
const REQUEST: Dictionary = {"game": "brisca", "players": 3, "level": "easy", "turn_seconds": 45}

var registry: RoomRegistry
var gate: RoomGate
var inside: LoopbackTransport
var clients: Array[RoomClient] = []
var now := 0
var log: Array[String] = []


static func create(folder: String = "") -> OnlineTable:
	var table := OnlineTable.new()
	table.start(folder)
	return table


func start(folder: String = "") -> void:
	registry = RoomRegistry.create(
		ServerAccess.create(LOGIN["user"] as String, LOGIN["password"] as String), folder
	)
	registry.load_saved()
	gate = RoomGate.new()
	gate.find_room = registry.find
	gate.check_login = registry.login
	inside = LoopbackTransport.create_host()
	gate.add_transport(inside)


func enter(
	name: String,
	code: String,
	request: Dictionary = {},
	login: Dictionary = LOGIN,
	opener: Callable = Callable()
) -> RoomClient:
	var open := opener if opener.is_valid() else func() -> Transport: return inside.create_client()
	var client := RoomClient.create([open], code, name)
	client.login = login
	client.create_request = request
	client.refused.connect(
		func(reason: StringName) -> void: log.append("%s refused %s" % [name, reason])
	)
	client.closed.connect(
		func(reason: StringName) -> void: log.append("%s closed %s" % [name, reason])
	)
	clients.append(client)
	run(200)
	return client


func room() -> Room:
	return registry.rooms.values()[0]


func run(milliseconds: int, step: int = 50) -> void:
	var elapsed := 0
	while elapsed < milliseconds:
		elapsed += step
		now += step
		tick()


func tick() -> void:
	registry.tick(gate.poll(now))
	for client in clients:
		client.poll(now)


func play(limit: int, done: Callable) -> void:
	for step in limit:
		if done.call():
			return
		for client in clients:
			var legal: Array = client.view.get("legal", [])
			if client.is_joined() and not legal.is_empty():
				client.submit(legal[-1] as Dictionary)
		run(200)
		OS.delay_usec(200)
