class_name ServerProbe
extends RefCounted

signal answered(reason: StringName)

const LIMIT_MS := 8000

var _transport: WebSocketClient
var _login: Dictionary
var _app_version: String
var _since := 0
var _done := false


static func ask(url: String, login: Dictionary, app_version: String) -> ServerProbe:
	var probe := ServerProbe.new()
	probe._login = login
	probe._app_version = app_version
	probe._since = Time.get_ticks_msec()
	probe._transport = WebSocketClient.open(url, LIMIT_MS)
	probe._transport.peer_connected.connect(probe._on_connected)
	probe._transport.message_received.connect(probe._on_message)
	probe._transport.peer_disconnected.connect(
		func(_peer: int, _reason: StringName) -> void: probe._finish(&"unreachable")
	)
	return probe


func poll() -> void:
	if _done:
		return
	_transport.poll()
	if _transport.has_failed() or Time.get_ticks_msec() - _since > LIMIT_MS:
		_finish(&"unreachable")


func cancel() -> void:
	if not _done:
		_done = true
		_transport.close(Transport.HOST)


func _on_connected(_peer: int) -> void:
	(
		_transport
		. send(
			Transport.HOST,
			(
				Codec
				. encode(
					Message.LOGIN,
					{
						"protocol": ProtocolVersion.CURRENT,
						"app_version": _app_version,
						"user": _login["user"],
						"password": _login["password"],
					}
				)
			)
		)
	)


func _on_message(_peer: int, data: PackedByteArray) -> void:
	var message := Codec.decode(data)
	match message.get("kind", &""):
		Message.GRANTED:
			_finish(&"")
		Message.REFUSED:
			_finish(StringName(message["fields"]["reason"] as String))


func _finish(reason: StringName) -> void:
	if _done:
		return
	_done = true
	_transport.close(Transport.HOST)
	answered.emit(reason)
