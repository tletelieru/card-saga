class_name RoomGate
extends RefCounted

const MAX_STEP_MS := 500
const SILENCE_MS := 10000
const MESSAGES_PER_SECOND := 20.0
const TRIES_PER_MINUTE := 10
const MINUTE_MS := 60000

var find_room: Callable
var _links: Dictionary[Transport, Dictionary] = {}
var _tries: Dictionary[String, Array] = {}
var _now := 0
var _last := -1


static func for_room(room: Room) -> RoomGate:
	var gate := RoomGate.new()
	gate.find_room = func(fields: Dictionary) -> Variant:
		return room if fields["room_code"] == room.code else &"not_found"
	return gate


func add_transport(transport: Transport) -> void:
	_links[transport] = {}
	transport.peer_connected.connect(_on_connected.bind(transport))
	transport.message_received.connect(_on_message.bind(transport))
	transport.peer_disconnected.connect(_on_disconnected.bind(transport))


func poll(now_ms: int) -> int:
	var delta := 0 if _last < 0 else clampi(now_ms - _last, 0, MAX_STEP_MS)
	_last = now_ms
	_now += delta
	for transport: Transport in _links:
		transport.poll()
		for peer: int in _links[transport].keys():
			var link: PeerLink = _links[transport][peer]
			link.silent_ms += delta
			link.budget = minf(
				link.budget + MESSAGES_PER_SECOND * delta / 1000.0, MESSAGES_PER_SECOND
			)
			if link.silent_ms > SILENCE_MS:
				_cut(link)
	return delta


func _on_connected(peer: int, transport: Transport) -> void:
	var link := PeerLink.create(transport, peer)
	link.budget = MESSAGES_PER_SECOND
	_links[transport][peer] = link


func _on_disconnected(peer: int, _reason: StringName, transport: Transport) -> void:
	if not _links[transport].has(peer):
		return
	var link: PeerLink = _links[transport][peer]
	_links[transport].erase(peer)
	if link.room != null:
		link.room.drop(link)
		link.room = null


func _on_message(peer: int, data: PackedByteArray, transport: Transport) -> void:
	if not _links[transport].has(peer):
		return
	var link: PeerLink = _links[transport][peer]
	link.silent_ms = 0
	link.budget -= 1.0
	var message := Codec.decode(data)
	if link.budget < 0.0 or message.is_empty():
		_cut(link)
		return
	var fields: Dictionary = message["fields"]
	match message["kind"]:
		Message.PING:
			link.send(Message.PONG, fields)
		Message.HELLO:
			if link.room == null:
				_greet(link, fields)
		_:
			if link.room != null:
				link.room.receive(link, message["kind"] as StringName, fields)


func _greet(link: PeerLink, fields: Dictionary) -> void:
	if fields["protocol"] != ProtocolVersion.CURRENT:
		_refuse(link, &"version")
		return
	if _too_many_tries(link.address()):
		_refuse(link, &"rate_limited")
		return
	var found: Variant = find_room.call(fields)
	if not found is Room:
		_note_try(link.address())
		_refuse(link, found as StringName)
		return
	var reason := (found as Room).join(
		link, fields["name"] as String, fields["resume_token"] as String
	)
	if reason != &"":
		_refuse(link, reason)


func _refuse(link: PeerLink, reason: StringName) -> void:
	link.send(Message.REFUSED, {"reason": String(reason)})
	link.close()


func _cut(link: PeerLink) -> void:
	link.close()
	_on_disconnected(link.peer, &"cut", link.transport)


func _too_many_tries(address: String) -> bool:
	if address.is_empty() or not _tries.has(address):
		return false
	_tries[address] = _tries[address].filter(func(at: int) -> bool: return _now - at < MINUTE_MS)
	return _tries[address].size() >= TRIES_PER_MINUTE


func _note_try(address: String) -> void:
	if not address.is_empty():
		_tries.get_or_add(address, []).append(_now)
