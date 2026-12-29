class_name RoomTable
extends RefCounted

var room: Room
var gate: RoomGate
var host_transport: Transport
var clients: Array[RoomClient] = []
var now := 0
var log: Array[String] = []
var transports: Array[Transport] = []


static func create(
	players: int = 3, code: String = "ABCD", game: StringName = &"brisca"
) -> RoomTable:
	var table := RoomTable.new()
	table.room = Room.create(game, players, &"easy")
	table.room.code = code
	table.gate = RoomGate.for_room(table.room)
	table.host_transport = LoopbackTransport.create_host()
	table.gate.add_transport(table.host_transport)
	return table


func enter(name: String, code: String = "ABCD", token: String = "") -> RoomClient:
	var index := clients.size()
	transports.append(null)
	var opener := func() -> Transport:
		transports[index] = (host_transport as LoopbackTransport).create_client()
		return transports[index]
	var client := RoomClient.create([opener], code, name, token)
	client.refused.connect(
		func(reason: StringName) -> void: log.append("%s refused %s" % [name, reason])
	)
	client.closed.connect(
		func(reason: StringName) -> void: log.append("%s closed %s" % [name, reason])
	)
	client.rejected.connect(
		func(reason: StringName) -> void: log.append("%s rejected %s" % [name, reason])
	)
	clients.append(client)
	run(100)
	return client


func run(milliseconds: int, step: int = 50) -> void:
	var elapsed := 0
	while elapsed < milliseconds:
		elapsed += step
		now += step
		tick()


func tick() -> void:
	var delta := gate.poll(now)
	room.tick(delta)
	for client in clients:
		client.poll(now)


func cut(index: int) -> void:
	host_transport.peer_disconnected.emit(
		(transports[index] as LoopbackTransport).get(&"_own_id") as int, &"cut"
	)
	transports[index].peer_disconnected.emit(Transport.HOST, &"cut")


func play_out(limit: int = 4000) -> void:
	for step in limit:
		if room.phase == Room.OVER:
			run(100)
			return
		for client in clients:
			if client.view.get("round_over", false):
				client.submit({"type": MatchHost.NEXT})
				continue
			var legal: Array = client.view.get("legal", [])
			if client.is_joined() and not legal.is_empty():
				client.submit(legal[-1] as Dictionary)
		run(200)
		OS.delay_usec(200)
