@abstract class_name Transport
extends RefCounted

@warning_ignore_start("unused_signal")
signal peer_connected(peer: int)
signal message_received(peer: int, data: PackedByteArray)
signal peer_disconnected(peer: int, reason: StringName)
@warning_ignore_restore("unused_signal")

const HOST := 1

@abstract func send(peer: int, data: PackedByteArray) -> Error

@abstract func close(peer: int) -> void

@abstract func poll() -> void


func address_of(_peer: int) -> String:
	return ""
