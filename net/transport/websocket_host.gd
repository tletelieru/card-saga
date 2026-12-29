class_name WebSocketHost
extends Transport

const FIRST_PORT := 47770
const PORTS := 10
const MAX_PEERS := 16
const HANDSHAKE_MS := 5000
const LINGER_MS := 500

var port := 0
var behind_proxy := false
var inbound := Codec.LIMIT * 2
var outbound := Codec.LIMIT * 4
var _server := TCPServer.new()
var _sockets: Dictionary[int, WebSocketPeer] = {}
var _pending: Dictionary[int, int] = {}
var _closing: Dictionary[int, int] = {}
var _addresses: Dictionary[int, String] = {}
var _next_id := HOST + 1
var _limit := MAX_PEERS


static func new_socket() -> WebSocketPeer:
	var socket := WebSocketPeer.new()
	socket.inbound_buffer_size = Codec.LIMIT * 2
	socket.outbound_buffer_size = Codec.LIMIT * 4
	return socket


func listen(first_port: int = FIRST_PORT, tries: int = PORTS, max_peers: int = MAX_PEERS) -> Error:
	_limit = max_peers
	var error := ERR_CANT_CREATE
	for offset in tries:
		error = _server.listen(first_port + offset)
		if error == OK:
			port = _server.get_local_port()
			return OK
	return error


func stop() -> void:
	for peer: int in _sockets.keys():
		_sockets[peer].close()
		_sockets[peer].poll()
	_sockets.clear()
	_pending.clear()
	_closing.clear()
	_server.stop()


func address_of(peer: int) -> String:
	return _addresses.get(peer, "")


func send(peer: int, data: PackedByteArray) -> Error:
	if not _sockets.has(peer) or _pending.has(peer):
		return ERR_UNAVAILABLE
	return _sockets[peer].send(data)


func close(peer: int) -> void:
	if _sockets.has(peer) and not _closing.has(peer):
		_closing[peer] = Time.get_ticks_msec() + LINGER_MS


func has_peers() -> bool:
	return not _sockets.is_empty()


func poll() -> void:
	_accept()
	for peer: int in _sockets.keys():
		_poll_peer(peer)


func _accept() -> void:
	while _server.is_connection_available():
		var stream := _server.take_connection()
		if _sockets.size() >= _limit:
			stream.disconnect_from_host()
			continue
		var socket := WebSocketPeer.new()
		socket.inbound_buffer_size = inbound
		socket.outbound_buffer_size = outbound
		if socket.accept_stream(stream) != OK:
			continue
		stream.set_no_delay(true)
		_sockets[_next_id] = socket
		_pending[_next_id] = Time.get_ticks_msec()
		_addresses[_next_id] = stream.get_connected_host()
		_next_id += 1


func _poll_peer(peer: int) -> void:
	var socket := _sockets[peer]
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING:
		if Time.get_ticks_msec() - _pending[peer] > HANDSHAKE_MS:
			_forget(peer)
		return
	if _pending.has(peer) and state == WebSocketPeer.STATE_OPEN:
		_pending.erase(peer)
		if behind_proxy:
			_addresses[peer] = socket.get_requested_url().get_file().uri_decode()
		peer_connected.emit(peer)
	if _closing.has(peer) and Time.get_ticks_msec() >= _closing[peer]:
		socket.close()
	while socket.get_available_packet_count() > 0:
		var data := socket.get_packet()
		if state == WebSocketPeer.STATE_OPEN and not _closing.has(peer):
			message_received.emit(peer, data)
	if state == WebSocketPeer.STATE_CLOSED:
		var was_open := not _pending.has(peer)
		_forget(peer)
		if was_open:
			peer_disconnected.emit(peer, &"closed")


func _forget(peer: int) -> void:
	_sockets.erase(peer)
	_pending.erase(peer)
	_closing.erase(peer)
	_addresses.erase(peer)
