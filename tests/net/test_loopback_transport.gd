class_name TestLoopbackTransport
extends GdUnitTestSuite

var _log: Array[String] = []


func before_test() -> void:
	_log.clear()


func test_messages_arrive_in_order_and_only_to_their_peer() -> void:
	var host := LoopbackTransport.create_host()
	var first := host.create_client()
	var second := host.create_client()
	_listen("host", host)
	_listen("first", first)
	_listen("second", second)
	for transport: LoopbackTransport in [host, first, second]:
		transport.poll()
	_log.clear()
	host.send(2, "a".to_utf8_buffer())
	host.send(2, "b".to_utf8_buffer())
	second.send(Transport.HOST, "c".to_utf8_buffer())
	for transport: LoopbackTransport in [first, second, host]:
		transport.poll()
	assert_array(_log).is_equal(["first 1 a", "first 1 b", "host 3 c"])


func test_a_closed_peer_is_told_and_cannot_be_reached() -> void:
	var host := LoopbackTransport.create_host()
	var client := host.create_client()
	_listen("client", client)
	client.poll()
	host.close(2)
	client.poll()
	assert_array(_log).contains(["client left 1 closed"])
	assert_int(host.send(2, PackedByteArray())).is_equal(ERR_UNAVAILABLE)
	assert_int(client.send(Transport.HOST, PackedByteArray())).is_equal(ERR_UNAVAILABLE)


func _listen(name: String, transport: LoopbackTransport) -> void:
	transport.message_received.connect(
		func(peer: int, data: PackedByteArray) -> void:
			_log.append("%s %d %s" % [name, peer, data.get_string_from_utf8()])
	)
	transport.peer_disconnected.connect(
		func(peer: int, reason: StringName) -> void:
			_log.append("%s left %d %s" % [name, peer, reason])
	)
