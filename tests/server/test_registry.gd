class_name TestRegistry
extends GdUnitTestSuite

const FOLDER := "user://test_rooms"
const PORT := 48970


func after_test() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for name in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(name))
		DirAccess.remove_absolute(FOLDER)


func test_people_create_and_join_a_room_with_its_code() -> void:
	var table := OnlineTable.create()
	var ana := table.enter("Ana", "", OnlineTable.REQUEST)
	assert_bool(ana.is_joined()).is_true()
	assert_str(ana.code).has_length(RoomCode.LENGTH)
	var nico := table.enter("Nico", ana.code)
	assert_bool(nico.is_joined()).is_true()
	assert_int(table.registry.rooms.size()).is_equal(1)
	nico.set_ready(true)
	table.run(200)
	ana.start()
	table.play(4000, func() -> bool: return table.room().phase == Room.OVER)
	assert_bool(ana.view["over"]).is_true()
	assert_bool(nico.view["over"]).is_true()


func test_nobody_enters_without_the_right_login() -> void:
	var table := OnlineTable.create()
	var code := table.enter("Ana", "", OnlineTable.REQUEST).code
	for login: Dictionary in [
		{},
		{"user": "familia", "password": "otra"},
		{"user": "otra", "password": "clave-larga"},
		{"user": "", "password": ""}
	]:
		assert_bool(table.enter("Eva", code, {}, login).is_joined()).is_false()
		assert_bool(table.enter("Eva", "", OnlineTable.REQUEST, login).is_joined()).is_false()
	assert_array(table.log).contains_exactly(_repeat("Eva refused bad_login", 8))
	assert_int(table.registry.rooms.size()).is_equal(1)
	assert_object(ServerAccess.create("familia", "corta")).is_null()
	assert_object(ServerAccess.create("", "clave-larga")).is_null()


func test_bad_requests_do_not_create_rooms() -> void:
	var table := OnlineTable.create()
	for change: Dictionary in [
		{"game": "poker"},
		{"players": 9},
		{"players": "3"},
		{"level": "impossible"},
		{"turn_seconds": 1},
		{"game": 5}
	]:
		var request := OnlineTable.REQUEST.duplicate()
		request.merge(change, true)
		table.enter("Eva", "", request)
	assert_int(table.registry.rooms.size()).is_equal(0)
	assert_array(table.log).contains_exactly(_repeat("Eva refused version", 6))


func test_an_old_version_is_told_to_update() -> void:
	var fields := {"protocol": 1, "app_version": "0", "name": "Eva"}
	assert_bool(Message.is_valid(Message.HELLO, fields)).is_true()
	fields["protocol"] = ProtocolVersion.CURRENT
	assert_bool(Message.is_valid(Message.HELLO, fields)).is_false()
	fields["protocol"] = "1"
	assert_bool(Message.is_valid(Message.HELLO, fields)).is_false()


func test_the_room_stays_when_its_creator_leaves() -> void:
	var table := OnlineTable.create()
	var ana := table.enter("Ana", "", OnlineTable.REQUEST)
	var nico := table.enter("Nico", ana.code)
	assert_bool(nico.is_creator()).is_false()
	ana.leave()
	table.run(200)
	assert_bool(nico.is_creator()).is_true()
	assert_int(table.registry.rooms.size()).is_equal(1)
	nico.leave()
	table.run(200)
	assert_int(table.registry.rooms.size()).is_equal(0)


func test_an_empty_room_waits_ten_minutes() -> void:
	var table := OnlineTable.create()
	var ana := table.enter("Ana", "", OnlineTable.REQUEST)
	ana.start()
	table.run(200)
	table.clients.clear()
	table.run(RoomGate.SILENCE_MS + RoomRegistry.EMPTY_AFTER_MS - 30000, 500)
	assert_int(table.registry.rooms.size()).is_equal(1)
	assert_bool(table.room().phase == Room.PLAYING).is_true()
	table.run(60000, 500)
	assert_int(table.registry.rooms.size()).is_equal(0)


func test_a_restart_keeps_the_match_the_seats_and_the_turn() -> void:
	var table := OnlineTable.create(FOLDER)
	var ana := table.enter("Ana", "", OnlineTable.REQUEST)
	var nico := table.enter("Nico", ana.code)
	nico.set_ready(true)
	table.run(200)
	ana.start()
	table.play(400, func() -> bool: return (ana.view.get("tricks", []) as Array).size() == 3)
	table.run(RoomRegistry.SAVE_EVERY_MS)
	table.registry.save()
	var before := table.room().to_data()
	table.start(FOLDER)
	assert_int(table.registry.rooms.size()).is_equal(1)
	assert_dict(table.room().to_data()).is_equal(before)
	for client in table.clients:
		client.call(&"_lose")
	table.run(1000)
	assert_bool(ana.is_joined()).is_true()
	assert_bool(nico.is_joined()).is_true()
	assert_bool(ana.is_creator()).is_true()
	assert_int(table.room().people()).is_equal(2)
	table.play(4000, func() -> bool: return table.room().phase == Room.OVER)
	assert_bool(nico.view["over"]).is_true()
	assert_array(table.log).is_empty()


func test_a_damaged_room_is_set_aside() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	SafeFile.write_text(FOLDER.path_join("ABCD.room"), "nothing")
	SafeFile.write_bytes(FOLDER.path_join("EFGH.room"), var_to_bytes({"version": 99}))
	var table := OnlineTable.create(FOLDER)
	assert_int(table.registry.rooms.size()).is_equal(0)
	assert_bool(FileAccess.file_exists(FOLDER.path_join("ABCD.room.bad"))).is_true()
	assert_bool(FileAccess.file_exists(FOLDER.path_join("EFGH.room.bad"))).is_true()


func test_limits_use_the_address_given_by_the_proxy() -> void:
	var table := OnlineTable.create()
	var server := WebSocketHost.new()
	server.behind_proxy = true
	assert_int(server.listen(PORT)).is_equal(OK)
	table.gate.add_transport(server)
	var url := "ws://127.0.0.1:%d/ws/" % server.port
	var first := func() -> Transport: return WebSocketClient.open(url + "9.9.9.9")
	var second := func() -> Transport: return WebSocketClient.open(url + "2001%3Adb8%3A%3A1")
	for index in RoomRegistry.ROOMS_PER_ADDRESS:
		var client := table.enter("Ana", "", OnlineTable.REQUEST, OnlineTable.LOGIN, first)
		await _until(table, client.is_joined)
	table.enter("Eva", "", OnlineTable.REQUEST, OnlineTable.LOGIN, first)
	await _until(table, func() -> bool: return not table.log.is_empty())
	assert_array(table.log).contains_exactly(["Eva refused too_many_rooms"])
	var other := table.enter("Nico", "", OnlineTable.REQUEST, OnlineTable.LOGIN, second)
	await _until(table, other.is_joined)
	assert_bool(other.is_joined()).is_true()
	assert_array((table.registry.get(&"_owners") as Dictionary).values()).contains(["2001:db8::1"])
	table.log.clear()
	for index in RoomGate.TRIES_PER_MINUTE + 1:
		table.enter("Eva", "ZZZZ", {}, {"user": "familia", "password": "mal"}, first)
		await _until(table, func() -> bool: return table.log.size() > index)
	assert_str(table.log[-1]).is_equal("Eva refused rate_limited")
	assert_str(table.log[-2]).is_equal("Eva refused bad_login")
	server.stop()


func test_the_probe_says_if_the_login_works() -> void:
	var table := OnlineTable.create()
	var server := WebSocketHost.new()
	assert_int(server.listen(PORT + 20)).is_equal(OK)
	table.gate.add_transport(server)
	var url := "ws://127.0.0.1:%d" % server.port
	assert_str(await _ask(table, url, OnlineTable.LOGIN)).is_equal("")
	assert_str(await _ask(table, url, {"user": "familia", "password": "x"})).is_equal("bad_login")
	assert_str(await _ask(table, "ws://127.0.0.1:1", OnlineTable.LOGIN)).is_equal("unreachable")
	server.stop()


func test_a_silent_visitor_is_cut() -> void:
	var table := OnlineTable.create()
	var visitor := table.inside.create_client()
	var gone: Array[int] = []
	visitor.peer_disconnected.connect(
		func(peer: int, _reason: StringName) -> void: gone.append(peer)
	)
	for second in 14:
		visitor.send(Transport.HOST, Codec.encode(Message.PING, {"t": second}))
		table.run(1000)
		visitor.poll()
	assert_array(gone).is_not_empty()


func test_health_answers_only_its_path() -> void:
	var health := HealthEndpoint.new()
	health.describe = func() -> Dictionary: return {"status": "ok"}
	assert_int(health.listen(PORT + 40)).is_equal(OK)
	assert_str(await _fetch(health, "/health")).contains("200 OK").contains('{"status":"ok"}')
	assert_str(await _fetch(health, "/other")).contains("404")
	health.stop()


func _ask(table: OnlineTable, url: String, login: Dictionary) -> String:
	var reasons: Array[StringName] = []
	var probe := ServerProbe.ask(url, login, "test")
	probe.answered.connect(reasons.append)
	await _until(
		table,
		func() -> bool:
			probe.poll()
			return not reasons.is_empty()
	)
	return "nothing" if reasons.is_empty() else String(reasons[0])


func _fetch(health: HealthEndpoint, path: String) -> String:
	var stream := StreamPeerTCP.new()
	stream.connect_to_host("127.0.0.1", PORT + 40)
	var sent := false
	var answer := ""
	for step in 500:
		health.poll(Time.get_ticks_msec())
		stream.poll()
		if stream.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			if not sent:
				sent = true
				stream.put_data(("GET %s HTTP/1.1\r\nHost: a\r\n\r\n" % path).to_utf8_buffer())
			if stream.get_available_bytes() > 0:
				answer += stream.get_string(stream.get_available_bytes())
				return answer
		OS.delay_msec(2)
		await get_tree().process_frame
	return answer


func _until(table: OnlineTable, done: Callable) -> void:
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < 10000:
		table.now += 10
		table.tick()
		OS.delay_msec(2)
		await get_tree().process_frame


func _repeat(text: String, times: int) -> Array[String]:
	var found: Array[String] = []
	found.resize(times)
	found.fill(text)
	return found
