class_name TestLocal
extends GdUnitTestSuite

const PHONE := Vector2i(390, 844)

var _before: Dictionary
var _host: SubViewport
var _guest: RoomClient


func before() -> void:
	_before = (Settings.get(&"_values") as Dictionary).duplicate()
	SavedMatch.path = "user://test_local_match.save"
	HistoryStore.path = "user://test_local_history.json"
	RecentTable.path = "user://test_local_rooms.cfg"
	var values: Dictionary = Settings.get(&"_values")
	values.merge(
		{&"reduced_motion": true, &"music": false, &"effects": false, &"player_name": "Nico"}, true
	)
	Settings.call(&"_apply")


func after() -> void:
	SavedMatch.clear()
	RecentTable.clear()
	if FileAccess.file_exists(HistoryStore.path):
		DirAccess.remove_absolute(HistoryStore.path)
	SavedMatch.path = "user://match.save"
	HistoryStore.path = "user://history.json"
	RecentTable.path = "user://rooms.cfg"
	Settings.set(&"_values", _before)
	Settings.call(&"_apply")


func after_test() -> void:
	Session.quit()
	SavedMatch.clear()
	if is_instance_valid(_host):
		_host.queue_free()
	_guest = null
	await _wait(func() -> bool: return (Lobby.get(&"_closing") as Array).is_empty(), 4000)


func test_a_table_shows_who_enters_and_waits_for_them() -> void:
	await _create_with_guest()
	var screen := await _show(&"lobby")
	var deal: OxButton = screen.get(&"_go")
	assert_bool(deal.disabled).is_true()
	_guest.set_ready(true)
	await _wait(func() -> bool: return not deal.disabled, 2000)
	assert_bool(deal.disabled).is_false()
	assert_str(str(JoinLink.parse((screen.get(&"_qr") as OxQrCode).text).code)).is_equal(
		Lobby.client.code
	)


func test_the_table_screen_plays_a_whole_match_with_a_guest() -> void:
	await _create_with_guest()
	var table := await _start_match()
	table.set(&"trick_hold", 0.0)
	var start := _zones(table)
	await _play_until(func() -> bool: return Session.view()["over"])
	assert_bool(Session.view()["over"]).is_true()
	assert_bool(_guest.view["over"]).is_true()
	assert_array(_zones(table)).is_equal(start)
	assert_bool(SavedMatch.read().is_empty()).is_true()
	assert_str(HistoryStore.read()[0]["mode"] as String).is_equal("local")


func test_a_lost_guest_shows_the_wait_and_the_bot_button_works() -> void:
	await _create_with_guest()
	var table := await _start_match()
	var banner: OxAwayBanner = table.get(&"_away")
	assert_bool(banner.visible).is_false()
	(_guest.get(&"_transport") as Transport).close(Transport.HOST)
	_guest = null
	await _wait(func() -> bool: return banner.visible, 3000)
	assert_bool(banner.visible).is_true()
	banner.call(&"_on_cover")
	await _wait(func() -> bool: return Session.is_bot(1), 2000)
	assert_bool(Session.is_bot(1)).is_true()
	await _wait(func() -> bool: return not banner.visible, 1000)
	assert_bool(banner.visible).is_false()


func test_a_closed_table_is_saved_and_continues_with_the_same_people() -> void:
	await _create_with_guest()
	await _start_match()
	var hand: PackedInt32Array = _guest.view["hand"]
	Session.quit()
	await _wait(func() -> bool: return _guest.status == RoomClient.Status.ENDED, 3000)
	assert_int(_guest.status).is_equal(RoomClient.Status.ENDED)
	var saved := SavedMatch.read()
	assert_str(saved["details"]["mode"] as String).is_equal("local")
	assert_int(Lobby.resume_table(saved)).is_equal(OK)
	await _wait(func() -> bool: return Lobby.client.is_joined(), 2000)
	await _enter()
	assert_int(_guest.my_seat()).is_equal(1)
	_guest.set_ready(true)
	await _until_ready()
	Lobby.client.start()
	await _wait(func() -> bool: return not _guest.view.is_empty(), 2000)
	assert_bool(_guest.view["hand"] == hand).is_true()


func test_a_guest_screen_says_when_the_table_closes() -> void:
	var table := RoomTable.create(3)
	var server := WebSocketHost.new()
	assert_int(server.listen(48870)).is_equal(OK)
	table.gate.add_transport(server)
	table.enter("Ana")
	Lobby.join(["127.0.0.1"], server.port, "ABCD")
	await _wait_with(table, func() -> bool: return Lobby.is_active() and Lobby.client.is_joined())
	assert_bool(Lobby.client.is_joined()).is_true()
	assert_bool(RecentTable.read().is_empty()).is_false()
	Lobby.client.set_ready(true)
	await _wait_with(table, table.room.can_start)
	table.clients[0].start()
	await _wait_with(table, Session.is_active)
	for frame in 2:
		await get_tree().process_frame
	get_tree().unload_current_scene()
	assert_int(Session.my_seat).is_equal(1)
	var screen := await _show(&"brisca_table")
	assert_int((screen.get(&"hand") as OxHand).cards().size()).is_greater(0)
	table.clients[0].leave()
	await _wait_with(table, func() -> bool: return not Lobby.is_active())
	assert_str(Lobby.end_reason).is_equal("creator_left")
	assert_bool(RecentTable.read().is_empty()).is_true()
	var dialogs := screen.find_children("*", "OxDialog", true, false)
	assert_int(dialogs.size()).is_equal(1)
	server.stop()


func _create_with_guest() -> void:
	assert_int(Lobby.create_table(&"brisca", 3, &"easy", 45)).is_equal(OK)
	await _wait(func() -> bool: return Lobby.client.is_joined(), 2000)
	(Lobby.get(&"_room") as Room).id = "test"
	await _enter()


func _enter() -> void:
	var url := "ws://127.0.0.1:%d" % (Lobby.get(&"_port") as int)
	_guest = RoomClient.create([WebSocketClient.open.bind(url)], Lobby.client.code, "Ana")
	await _wait(_guest.is_joined, 4000)
	assert_bool(_guest.is_joined()).is_true()


func _start_match() -> OxTableScreen:
	_guest.set_ready(true)
	await _until_ready()
	Lobby.client.start()
	await _wait(func() -> bool: return Session.is_active() and not _guest.view.is_empty(), 2000)
	for frame in 2:
		await get_tree().process_frame
	get_tree().unload_current_scene()
	(Lobby.get(&"_room") as Room).tick(Room.START_GRACE_MS)
	(Lobby.get(&"_room") as Room).host.bot_delay_ms = 0
	Session.fresh = false
	return await _show(&"brisca_table") as OxTableScreen


func _until_ready() -> void:
	await _wait((Lobby.get(&"_room") as Room).can_start, 2000)


func _play_until(done: Callable) -> void:
	var played := [0, 0]
	await _wait(
		func() -> bool:
			if done.call():
				return true
			for index in 2:
				var client: RoomClient = [Lobby.client, _guest][index]
				var legal: Array = client.view["legal"]
				if not legal.is_empty() and client.seq != played[index]:
					played[index] = client.seq
					client.submit(legal[0] as Dictionary)
			return false,
		20000
	)
	await _wait(func() -> bool: return _guest.view["over"], 1000)


func _show(screen: StringName) -> Control:
	_host = SubViewport.new()
	_host.size = PHONE
	add_child(_host)
	var node: Control = (load(Router.SCREENS[screen]) as PackedScene).instantiate()
	_host.add_child(node)
	for frame in 3:
		await get_tree().process_frame
	return node


func _wait(done: Callable, limit_ms: int) -> void:
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < limit_ms:
		if _guest != null:
			_guest.poll(Time.get_ticks_msec())
		await get_tree().process_frame


func _wait_with(table: RoomTable, done: Callable) -> void:
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < 4000:
		table.now = Time.get_ticks_msec()
		table.tick()
		await get_tree().process_frame


func _zones(table: OxTableScreen) -> Array[Rect2]:
	var zones: Array[Rect2] = []
	for zone: StringName in [&"header", &"_opponents", &"area", &"actions", &"_status", &"hand"]:
		zones.append((table.get(zone) as Control).get_global_rect())
	return zones
