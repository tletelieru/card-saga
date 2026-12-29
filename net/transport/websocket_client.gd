class_name WebSocketClient
extends Transport

const CONNECT_MS := 4000

var _socket := WebSocketHost.new_socket()
var _open := false
var _done := false
var _since := 0


static func open(url: String) -> WebSocketClient:
	var client := WebSocketClient.new()
	client._since = Time.get_ticks_msec()
	client._done = client._socket.connect_to_url(url) != OK
	return client


func has_failed() -> bool:
	return _done and not _open


func send(_peer: int, data: PackedByteArray) -> Error:
	return _socket.send(data) if _open and not _done else ERR_UNAVAILABLE


func close(_peer: int) -> void:
	_socket.close()


func poll() -> void:
	if _done:
		return
	_socket.poll()
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING:
		if Time.get_ticks_msec() - _since > CONNECT_MS:
			_done = true
			_socket.close()
		return
	if state == WebSocketPeer.STATE_OPEN and not _open:
		_open = true
		peer_connected.emit(HOST)
	while _socket.get_available_packet_count() > 0:
		message_received.emit(HOST, _socket.get_packet())
	if state == WebSocketPeer.STATE_CLOSED:
		_done = true
		if _open:
			peer_disconnected.emit(HOST, &"closed")
