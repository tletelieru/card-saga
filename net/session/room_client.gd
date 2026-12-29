class_name RoomClient
extends RefCounted

signal joined
signal room_changed
signal view_received(view: Dictionary, seq: int)
signal rejected(reason: StringName)
signal status_changed
signal refused(reason: StringName)
signal closed(reason: StringName)

enum Status { CONNECTING, JOINED, LOST, ENDED }

const PING_MS := 3000
const SILENCE_MS := 10000
const MAX_STEP_MS := 500
const LINGER_MS := 800

var status := Status.CONNECTING
var room: Dictionary = {}
var view: Dictionary = {}
var seq := 0
var round_number := 0
var left_ms := -1
var player_id := 0
var token := ""
var player_name := ""
var code := ""
var app_version := ""
var login: Dictionary = {}
var create_request: Dictionary = {}
var reconnect := Reconnect.new()
var _openers: Array[Callable] = []
var _next_opener := 0
var _transport: Transport
var _silent := 0
var _to_ping := 0
var _last := -1
var _linger := LINGER_MS


static func create(
	openers: Array[Callable], room_code: String, name: String, resume_token: String = ""
) -> RoomClient:
	var client := RoomClient.new()
	client._openers = openers
	client.code = room_code
	client.player_name = name
	client.token = resume_token
	client._open()
	return client


func poll(now_ms: int) -> void:
	var delta := 0 if _last < 0 else clampi(now_ms - _last, 0, MAX_STEP_MS)
	_last = now_ms
	if status == Status.ENDED:
		_drain(delta)
		return
	if left_ms > 0 and is_joined() and not is_clock_held():
		left_ms = maxi(left_ms - delta, 0)
	if status == Status.LOST and _transport == null:
		if reconnect.is_hopeless():
			_end(&"lost")
		elif reconnect.tick(delta):
			_open()
			status_changed.emit()
		return
	var transport := _transport
	transport.poll()
	if status == Status.ENDED or _transport == null:
		return
	if _transport is WebSocketClient and (_transport as WebSocketClient).has_failed():
		_on_failed()
		return
	_silent += delta
	_to_ping -= delta
	if _silent > SILENCE_MS:
		_lose()
	elif _to_ping <= 0:
		_to_ping = PING_MS
		_send(Message.PING, {"t": now_ms})


func is_joined() -> bool:
	return status == Status.JOINED


func my_seat() -> int:
	var seats: Array = room.get("seats", [])
	for seat in seats.size():
		if seats[seat]["player"] == player_id:
			return seat
	return -1


func is_creator() -> bool:
	return room.get("creator", 0) == player_id


func seat(index: int) -> Dictionary:
	return room["seats"][index]


func is_clock_held() -> bool:
	if view.is_empty() or not view.has("turn") or view.get("round_over", false):
		return false
	var acting := seat(view["turn"] as int)
	return not acting["online"] and not acting["bot"]


func set_ready(value: bool) -> void:
	_send(Message.READY, {"value": value})


func configure(
	players: int, level: StringName, turn_seconds: int, options: Dictionary = room["options"]
) -> void:
	_send(
		Message.CONFIGURE,
		{
			"players": players,
			"level": String(level),
			"options": options,
			"turn_seconds": turn_seconds,
		}
	)


func start() -> void:
	_send(Message.START)


func cover(index: int) -> void:
	_send(Message.COVER, {"seat": index})


func submit(action: Dictionary) -> void:
	if is_joined():
		_send(Message.ACTION, {"action_id": seq + 1, "seq": seq, "action": action})
	else:
		rejected.emit(&"offline")


func leave() -> void:
	if status == Status.ENDED:
		return
	_send(Message.LEAVE)
	status = Status.ENDED
	if _transport != null:
		_transport.poll()


func is_drained() -> bool:
	return status == Status.ENDED and _transport == null


func retry_now() -> void:
	reconnect.hurry()


func _drain(delta: int) -> void:
	if _transport == null:
		return
	_linger -= delta
	_transport.poll()
	if _linger <= 0:
		_transport.close(Transport.HOST)
		_transport.poll()
		_transport = null


func _open() -> void:
	_silent = 0
	_to_ping = PING_MS
	_transport = _openers[_next_opener].call()
	_transport.peer_connected.connect(_on_connected)
	_transport.message_received.connect(_on_message)
	_transport.peer_disconnected.connect(_on_disconnected)


func _send(kind: StringName, fields: Dictionary = {}) -> void:
	if _transport != null:
		_transport.send(Transport.HOST, Codec.encode(kind, fields))


func _on_connected(_peer: int) -> void:
	_send(
		Message.HELLO,
		{
			"protocol": ProtocolVersion.CURRENT,
			"app_version": app_version,
			"name": player_name,
			"room_code": code,
			"resume_token": token,
			"user": login.get("user", ""),
			"password": login.get("password", ""),
			"create": create_request,
		}
	)


func _on_message(_peer: int, data: PackedByteArray) -> void:
	_silent = 0
	var message := Codec.decode(data)
	if message.is_empty() or status == Status.ENDED:
		return
	var fields: Dictionary = message["fields"]
	match message["kind"]:
		Message.WELCOME:
			player_id = fields["player_id"]
			token = fields["resume_token"]
			room = fields["room"]
			code = room["code"]
			create_request = {}
			status = Status.JOINED
			joined.emit()
			status_changed.emit()
			room_changed.emit()
		Message.ROOM:
			room = fields["room"]
			room_changed.emit()
		Message.VIEW:
			view = fields["view"]
			seq = fields["seq"]
			round_number = fields["round"]
			left_ms = fields["left_ms"]
			view_received.emit(view, seq)
		Message.REJECTED:
			rejected.emit(StringName(fields["reason"] as String))
		Message.REFUSED:
			_end(StringName(fields["reason"] as String), true)
		Message.CLOSED:
			_end(StringName(fields["reason"] as String))


func _on_disconnected(_peer: int, _reason: StringName) -> void:
	_lose()


func _on_failed() -> void:
	_next_opener = (_next_opener + 1) % _openers.size()
	if status == Status.CONNECTING:
		if _next_opener == 0:
			_end(&"unreachable", true)
		else:
			_open()
		return
	_lose()


func _lose() -> void:
	if status == Status.ENDED:
		return
	if status == Status.CONNECTING:
		_end(&"unreachable", true)
		return
	if status == Status.JOINED:
		status = Status.LOST
		reconnect.begin()
	else:
		reconnect.missed()
	if _transport != null:
		_transport.close(Transport.HOST)
	_transport = null
	status_changed.emit()


func _end(reason: StringName, before_joining: bool = false) -> void:
	var was_in := status == Status.LOST
	status = Status.ENDED
	status_changed.emit()
	if before_joining and not was_in:
		refused.emit(reason)
	else:
		closed.emit(reason)
