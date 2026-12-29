class_name PeerLink
extends RefCounted

var transport: Transport
var peer: int
var room: Room
var silent_ms := 0
var waiting_ms := 0
var budget := 0.0


static func create(over: Transport, peer_id: int) -> PeerLink:
	var link := PeerLink.new()
	link.transport = over
	link.peer = peer_id
	return link


func send(kind: StringName, fields: Dictionary = {}) -> void:
	transport.send(peer, Codec.encode(kind, fields))


func close() -> void:
	transport.close(peer)


func address() -> String:
	return transport.address_of(peer)
