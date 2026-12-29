class_name TestWebSocket
extends GdUnitTestSuite

const PORT := 48770


func test_two_clients_finish_a_match_over_real_sockets() -> void:
	var table := RoomTable.create(3)
	var server := WebSocketHost.new()
	assert_int(server.listen(PORT)).is_equal(OK)
	table.gate.add_transport(server)
	table.enter("Ana")
	var closed := func() -> Transport: return WebSocketClient.open("ws://127.0.0.1:1")
	var open := func() -> Transport: return WebSocketClient.open("ws://127.0.0.1:%d" % server.port)
	var client := RoomClient.create([closed, open], "ABCD", "Nico")
	table.clients.append(client)
	await _until(table, client.is_joined, 8000)
	assert_bool(client.is_joined()).is_true()
	client.set_ready(true)
	await _until(table, table.room.can_start, 2000)
	table.clients[0].start()
	table.room.tick(Room.START_GRACE_MS)
	await _until(table, func() -> bool: return not client.view.is_empty(), 2000)
	var played := 0
	for step in 4000:
		if table.room.phase == Room.OVER:
			break
		for person in table.clients:
			var legal: Array = person.view["legal"]
			if not legal.is_empty() and person.seq != played:
				played = person.seq
				person.submit(legal[0] as Dictionary)
		table.now += 400
		table.tick()
		OS.delay_msec(1)
	await _until(table, func() -> bool: return client.view["over"], 2000)
	assert_bool(client.view["over"]).is_true()
	table.room.close(&"creator_left")
	await _until(table, func() -> bool: return client.status == RoomClient.Status.ENDED, 3000)
	assert_int(client.status).is_equal(RoomClient.Status.ENDED)
	assert_str(client.room["phase"]).is_equal("over")
	server.stop()


func test_an_address_without_a_table_is_unreachable() -> void:
	var reasons: Array[StringName] = []
	var open := func() -> Transport: return WebSocketClient.open("ws://127.0.0.1:1")
	var client := RoomClient.create([open], "ABCD", "Nico")
	client.refused.connect(reasons.append)
	for step in 600:
		if not reasons.is_empty():
			break
		client.poll(Time.get_ticks_msec())
		await get_tree().process_frame
		OS.delay_msec(5)
	assert_array(reasons).is_equal([&"unreachable"])


func test_a_table_is_found_on_the_network() -> void:
	var seeker := LanDiscovery.new()
	seeker.port = PORT + 50
	assert_int(seeker.listen()).is_equal(OK)
	var caller := LanDiscovery.new()
	caller.port = seeker.port
	caller.announce(
		{"id": "abc", "port": 47770, "name": "Ana", "game": "brisca", "taken": 1, "seats": 3}
	)
	for step in 200:
		caller.poll(step * 20)
		seeker.poll(step * 20)
		if not seeker.found.is_empty():
			break
		OS.delay_msec(5)
	if LanDiscovery.addresses().is_empty():
		return
	assert_dict(seeker.found).contains_keys(["abc"])
	assert_str(seeker.found["abc"]["name"]).is_equal("Ana")
	caller.stop()
	seeker.poll(99999999)
	assert_dict(seeker.found).is_empty()
	seeker.stop()


func test_strange_announcements_are_ignored() -> void:
	var seeker := LanDiscovery.new()
	for text: String in ["", "[]", "{}", '{"app":"card-saga","id":5}', "x".repeat(900)]:
		seeker.call(&"_note", text.to_utf8_buffer(), "192.168.1.2", 0)
	assert_dict(seeker.found).is_empty()


func test_the_link_comes_back_the_same_and_bad_ones_are_rejected() -> void:
	var link := JoinLink.create(["192.168.43.1", "10.0.0.2"], 47771, "4K7P")
	var back := JoinLink.parse(str(link))
	assert_array(back.hosts).is_equal(link.hosts)
	assert_int(back.port).is_equal(47771)
	assert_str(back.code).is_equal("4K7P")
	for text: String in [
		"",
		"https://a.b",
		"cardsaga://join?",
		"cardsaga://join?h=evil.com&p=1&c=4K7P",
		"cardsaga://join?h=1.2.3.4&p=99999&c=4K7P",
		"cardsaga://join?h=1.2.3.4&p=80&c=4"
	]:
		assert_object(JoinLink.parse(text)).is_null()


func _until(table: RoomTable, done: Callable, limit_ms: int) -> void:
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < limit_ms:
		table.now += 10
		table.tick()
		OS.delay_msec(3)
		await get_tree().process_frame
