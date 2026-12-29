class_name TestOnline
extends GdUnitTestSuite

const PHONE := Vector2i(390, 844)
const PORT := 49070

var _before: Dictionary
var _host: SubViewport
var _table: OnlineTable
var _server: WebSocketHost
var _address := ""


func before() -> void:
	_before = (Settings.get(&"_values") as Dictionary).duplicate()
	HistoryStore.path = "user://test_online_history.json"
	RecentTable.path = "user://test_online_rooms.cfg"
	ServerLogin.path = "user://test_online_server.cfg"
	var values: Dictionary = Settings.get(&"_values")
	values.merge(
		{&"reduced_motion": true, &"music": false, &"effects": false, &"player_name": "Nico"}, true
	)
	Settings.call(&"_apply")


func after() -> void:
	RecentTable.clear()
	if FileAccess.file_exists(HistoryStore.path):
		DirAccess.remove_absolute(HistoryStore.path)
	HistoryStore.path = "user://history.json"
	RecentTable.path = "user://rooms.cfg"
	ServerLogin.path = "user://server.cfg"
	ServerLogin.reload()
	Settings.set(&"_values", _before)
	Settings.call(&"_apply")


func before_test() -> void:
	_table = OnlineTable.create()
	_server = WebSocketHost.new()
	assert_int(_server.listen(PORT)).is_equal(OK)
	_table.gate.add_transport(_server)
	_address = "http://127.0.0.1:%d" % _server.port
	ServerLogin.use(_address, "familia", "clave-larga", true)


func after_test() -> void:
	Lobby.scanned = null
	Session.quit()
	Router.mode = &"bots"
	await _wait(func() -> bool: return (Lobby.get(&"_leaving") as Array).is_empty())
	if is_instance_valid(_host):
		_host.queue_free()
	_table = null
	_server.stop()
	ServerLogin.forget()
	ServerLogin.reload()


func test_the_access_screen_checks_before_saving() -> void:
	ServerLogin.forget()
	ServerLogin.reload()
	assert_bool(ServerLogin.is_ready()).is_false()
	var screen := await _show(&"access")
	screen.call(&"_set_address", _address)
	screen.set(&"_user", "familia")
	screen.set(&"_password", "equivocada")
	(screen.get(&"_enter") as OxButton).disabled = false
	screen.call(&"_on_enter")
	await _wait(func() -> bool: return screen.get(&"_probe") == null)
	assert_bool(ServerLogin.is_ready()).is_false()
	assert_int(screen.find_children("*", "OxDialog", true, false).size()).is_greater(0)
	screen.set(&"_password", "clave-larga")
	screen.call(&"_on_enter")
	await _wait(func() -> bool: return screen.get(&"_probe") == null)
	assert_bool(ServerLogin.is_ready()).is_true()
	ServerLogin.reload()
	assert_str(ServerLogin.fields()["password"] as String).is_equal("clave-larga")
	assert_str(String(Router.current())).is_equal("online")


func test_a_room_is_created_shared_and_played_to_the_end() -> void:
	Router.mode = &"online"
	var setup := await _show(&"setup")
	setup.set(&"_players", 0)
	setup.set(&"_level", 0)
	setup.call(&"_start")
	await _wait(func() -> bool: return Lobby.is_active() and Lobby.client.is_joined())
	assert_bool(Lobby.is_online()).is_true()
	assert_bool(Lobby.is_host()).is_false()
	_host.queue_free()
	var lobby := await _show(&"lobby")
	var link := JoinLink.parse((lobby.get(&"_qr") as OxQrCode).text)
	assert_str(link.server).is_equal(_address)
	assert_str((lobby.get(&"_address") as OxLabel).text).is_equal(tr("SHARE_HINT"))
	assert_str(tr("SHARE_HINT")).is_not_equal("SHARE_HINT")
	assert_str(link.code).is_equal(Lobby.client.code)
	_table.now = Time.get_ticks_msec()
	var ana := _table.enter("Ana", link.code)
	ana.set_ready(true)
	await _wait(_table.room().can_start)
	Lobby.client.start()
	await _wait(func() -> bool: return Session.is_active() and not ana.view.is_empty())
	_table.room().host.bot_delay_ms = 0
	_table.room().tick(Room.START_GRACE_MS)
	_host.queue_free()
	Session.fresh = false
	var table := await _show(&"brisca_table") as OxTableScreen
	assert_str(table.call(&"_exit_text") as String).is_equal("EXIT_BODY_GUEST")
	var played := [0, 0]
	await _wait(
		func() -> bool:
			for index in 2:
				var client: RoomClient = [Lobby.client, ana][index]
				var legal: Array = client.view["legal"]
				if not legal.is_empty() and client.seq != played[index]:
					played[index] = client.seq
					client.submit(legal[0] as Dictionary)
			return Session.view()["over"],
		20000
	)
	assert_bool(Session.view()["over"]).is_true()
	assert_str(HistoryStore.read()[0]["mode"] as String).is_equal("online")


func test_a_seat_waits_while_the_server_is_away() -> void:
	Lobby.create_online(&"brisca", 3, &"easy", 45)
	await _wait(func() -> bool: return Lobby.client.is_joined())
	var recent := RecentTable.read()
	assert_str(recent["server"] as String).is_equal(_address)
	var code := Lobby.client.code
	var old := Lobby.client
	Lobby.call(&"_disconnect", old)
	Lobby.client = null
	(old.get(&"_transport") as Transport).close(Transport.HOST)
	_server.stop()
	Lobby.rejoin(recent)
	await _wait(func() -> bool: return not Lobby.is_active(), 14000)
	assert_str(String(Lobby.end_reason)).is_equal("unreachable")
	assert_bool(RecentTable.read().is_empty()).is_false()
	assert_int(_server.listen(PORT)).is_equal(OK)
	Lobby.rejoin(RecentTable.read())
	await _wait(func() -> bool: return Lobby.client.is_joined())
	assert_str(Lobby.client.code).is_equal(code)
	assert_int(_table.room().people()).is_equal(1)


func test_a_link_to_another_server_asks_for_its_own_login() -> void:
	Lobby.scanned = JoinLink.parse("https://otra.example.com/j/4K7P")
	assert_object(Lobby.scanned).is_not_null()
	Router.enter()
	assert_str(String(Router.current())).is_equal("access")
	Lobby.scanned = JoinLink.online(_address, "4K7P")
	Router.enter()
	assert_str(String(Router.current())).is_equal("online")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().unload_current_scene()


func test_addresses_are_cleaned() -> void:
	var cases: Dictionary[String, String] = {
		"juego.example.com": "https://juego.example.com",
		" https://Juego.example.com/j/ABCD ": "https://juego.example.com",
		"http://192.168.1.5:8080": "http://192.168.1.5:8080",
		"http://localhost:5196/x": "http://localhost:5196",
		"http://juego.example.com": "",
		"http://10.a.b.com": "",
		"juego": "",
		"https://a b.com": "",
		"https://user@evil.com": "",
		"": "",
	}
	for raw in cases:
		assert_str(ServerAddress.clean(raw)).is_equal(cases[raw])
	assert_str(ServerAddress.socket_url("https://a.b")).is_equal("wss://a.b/ws")
	for text: String in ["https://a.b/x/4K7P", "https://a.b/j/4K", "cardsaga://join?s=&c=4K7P"]:
		assert_object(JoinLink.parse(text)).is_null()
	assert_str(JoinLink.parse("cardsaga://join?s=a.b&c=4K7P").server).is_equal("https://a.b")


func _show(screen: StringName) -> Control:
	_host = SubViewport.new()
	_host.size = PHONE
	add_child(_host)
	var node: Control = (load(Router.SCREENS[screen]) as PackedScene).instantiate()
	_host.add_child(node)
	for frame in 3:
		await get_tree().process_frame
	return node


func _wait(done: Callable, limit_ms: int = 5000) -> void:
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < limit_ms:
		_table.now = Time.get_ticks_msec()
		_table.tick()
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().current_scene != null:
		get_tree().unload_current_scene()
