class_name LoopbackTransport
extends Transport

var _peers: Dictionary[int, WeakRef] = {}
var _inbox: Array[Callable] = []
var _own_id := HOST
var _next_id := HOST + 1


static func create_host() -> LoopbackTransport:
	return LoopbackTransport.new()


func create_client() -> LoopbackTransport:
	var client := LoopbackTransport.new()
	client._own_id = _next_id
	_next_id += 1
	client._peers[HOST] = weakref(self)
	_peers[client._own_id] = weakref(client)
	_inbox.append(peer_connected.emit.bind(client._own_id))
	client._inbox.append(client.peer_connected.emit.bind(HOST))
	return client


func send(peer: int, data: PackedByteArray) -> Error:
	var other := _find(peer)
	if other == null:
		return ERR_UNAVAILABLE
	other._inbox.append(other.message_received.emit.bind(_own_id, data.duplicate()))
	return OK


func close(peer: int) -> void:
	var other := _find(peer)
	_peers.erase(peer)
	if other == null:
		return
	other._peers.erase(_own_id)
	other._inbox.append(other.peer_disconnected.emit.bind(_own_id, &"closed"))


func poll() -> void:
	var pending := _inbox.duplicate()
	_inbox.clear()
	for deliver: Callable in pending:
		deliver.call()


func _find(peer: int) -> LoopbackTransport:
	if not _peers.has(peer):
		return null
	return _peers[peer].get_ref() as LoopbackTransport
