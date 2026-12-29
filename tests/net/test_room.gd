class_name TestRoom
extends GdUnitTestSuite


func test_people_enter_get_ready_and_finish_a_match() -> void:
	var table := RoomTable.create(4)
	var first := table.enter("Ana")
	var second := table.enter("Nico")
	assert_bool(first.is_creator()).is_true()
	assert_bool(second.is_creator()).is_false()
	assert_int(second.my_seat()).is_equal(1)
	first.start()
	table.run(200)
	assert_str(table.room.phase).is_equal("lobby")
	second.set_ready(true)
	table.run(200)
	second.start()
	table.run(200)
	assert_str(table.room.phase).is_equal("lobby")
	first.start()
	table.run(200)
	assert_str(table.room.phase).is_equal("playing")
	table.play_out()
	assert_str(table.room.phase).is_equal("over")
	for client in table.clients:
		assert_bool(client.view["over"]).is_true()
	assert_array(table.log).is_empty()


func test_escoba_goes_through_its_rounds() -> void:
	var table := RoomTable.create(4, "ABCD", &"escoba")
	table.enter("Ana")
	table.enter("Nico").set_ready(true)
	table.run(200)
	table.clients[0].start()
	table.run(200)
	table.play_out(9000)
	assert_str(table.room.phase).is_equal("over")
	assert_int(table.clients[1].view["round"] as int).is_greater(1)
	for line in table.log:
		assert_str(line).contains("rejected")
	for client in table.clients:
		assert_int(var_to_bytes(client.view).size()).is_less(16000)


func test_two_people_blow_at_once_and_one_wins() -> void:
	for seed_value in 60:
		var table := RoomTable.create(3, "ABCD", &"escoba")
		for person: String in ["Ana", "Nico", "Roc"]:
			table.enter(person).set_ready(true)
		table.run(200)
		table.clients[0].start()
		table.run(200)
		var turn: int = table.clients[0].view["turn"]
		for action: Dictionary in table.clients[turn].view["legal"]:
			if action["type"] == &"play" and (action["capture"] as PackedInt32Array).is_empty():
				table.clients[turn].submit(action)
				break
		table.run(200)
		var rivals: Array[int] = [(turn + 1) % 3, (turn + 2) % 3]
		var claims: Array[Dictionary] = []
		for seat in rivals:
			for action: Dictionary in table.clients[seat].view["legal"]:
				if action["type"] == &"soplar":
					claims.append(action)
					break
		if claims.size() < 2:
			continue
		var before := table.room.host.seq
		for index in 2:
			table.clients[rivals[index]].submit(claims[index])
		table.run(200)
		assert_int(table.room.host.seq).is_equal(before + 1)
		assert_int(table.log.size()).is_equal(1)
		assert_str(table.log[0]).contains("stale")
		return
	fail("Nothing could be blown")


func test_two_people_catch_at_once_and_one_wins() -> void:
	var table := RoomTable.create(3, "ABCD", &"one")
	for person: String in ["Ana", "Nico", "Roc"]:
		table.enter(person).set_ready(true)
	table.run(200)
	table.clients[0].start()
	table.run(200)
	var state := table.room.host.get(&"_state") as OneState
	var card := CardCode.make(OneDeck.Hue.RED, 3)
	state.turn = 1
	state.choosing = false
	state.pending = 0
	state.hue = OneDeck.Hue.RED
	state.hands[1] = PackedInt32Array([card, CardCode.make(OneDeck.Hue.BLUE, 5)])
	table.room.host.publish()
	table.run(200)
	table.clients[1].submit({"type": &"play", "card": card})
	table.run(200)
	assert_int(table.clients[0].view["exposed"]).is_equal(1)
	var before := table.room.host.seq
	table.clients[0].submit({"type": &"catch"})
	table.clients[2].submit({"type": &"catch"})
	table.run(200)
	assert_int(table.room.host.seq).is_equal(before + 1)
	assert_int(table.log.size()).is_equal(1)
	assert_int((table.clients[1].view["hand"] as PackedInt32Array).size()).is_equal(2)


func test_house_rules_reach_everyone_and_are_cleaned() -> void:
	var table := RoomTable.create(3, "ABCD", &"one")
	var first := table.enter("Ana")
	var second := table.enter("Nico")
	assert_int(second.room["options"][OneRules.TARGET]).is_equal(500)
	var chosen := {OneRules.TARGET: 200, OneRules.STACKING: false, OneRules.DRAW_TO_PLAY: true}
	first.configure(3, &"easy", 45, chosen)
	table.run(200)
	assert_dict(second.room["options"]).is_equal(chosen)
	first.configure(3, &"easy", 45, {OneRules.TARGET: 1, "other": 9})
	table.run(200)
	assert_dict(table.room.options).is_equal(OneModule.new().clean_options({}))
	first.configure(3, &"easy", 45, chosen)
	first.set_ready(true)
	second.set_ready(true)
	table.run(200)
	first.start()
	table.run(200)
	assert_dict(second.view["rules"]).is_equal(chosen)


func test_each_person_only_gets_their_own_view() -> void:
	var table := _playing(3, ["Ana", "Nico", "Roc"])
	for index in 3:
		assert_int(table.clients[index].view["seat"]).is_equal(index)
		var state: Dictionary = table.room.snapshot()["state"]
		assert_bool(table.clients[index].view["hand"] == state["hands"][index]).is_true()


func test_a_wrong_code_a_full_table_and_an_old_app_are_refused() -> void:
	var table := RoomTable.create(3)
	table.enter("Ana")
	table.enter("Bad", "ZZZZ")
	table.enter("Nico")
	table.enter("Roc")
	table.enter("Late")
	assert_array(table.log).is_equal(["Bad refused not_found", "Late refused full"])
	var link := PeerLink.create(LoopbackTransport.create_host(), 9)
	var fields := {
		"protocol": 99, "app_version": "", "name": "X", "room_code": "ABCD", "resume_token": ""
	}
	table.gate.call(&"_greet", link, fields)
	assert_object(link.room).is_null()


func test_only_the_creator_changes_the_table() -> void:
	var table := RoomTable.create(3)
	var first := table.enter("Ana")
	var second := table.enter("Nico")
	second.configure(4, &"hard", 90)
	table.run(200)
	assert_int(table.room.players).is_equal(3)
	first.configure(4, &"hard", 90)
	table.run(200)
	assert_int(second.room["players"]).is_equal(4)
	assert_str(second.room["level"]).is_equal("hard")
	first.configure(40, &"god", 1)
	table.run(200)
	assert_int(table.room.players).is_equal(4)
	assert_str(table.room.level).is_equal("hard")
	assert_int(table.room.turn_seconds).is_equal(90)


func test_nobody_plays_for_another_seat_or_with_an_old_view() -> void:
	var table := _playing(3, ["Ana", "Nico", "Roc"])
	var turn: int = table.clients[0].view["turn"]
	var legal: Dictionary = table.clients[turn].view["legal"][0]
	var before := table.room.host.seq
	table.clients[(turn + 1) % 3].submit(legal)
	table.clients[turn].seq -= 1
	table.clients[turn].submit(legal)
	table.run(200)
	assert_int(table.room.host.seq).is_equal(before)
	assert_int(table.log.size()).is_equal(2)
	table.clients[turn].seq += 1
	table.clients[turn].submit(legal)
	table.clients[turn].submit(legal)
	table.run(200)
	assert_int(table.room.host.seq).is_equal(before + 1)


func test_a_dropped_person_returns_to_their_seat() -> void:
	var table := _playing(3, ["Ana", "Nico"])
	table.cut(1)
	assert_int(table.clients[1].status).is_equal(RoomClient.Status.LOST)
	table.run(200)
	assert_bool(table.clients[1].is_joined()).is_true()
	assert_int(table.clients[1].my_seat()).is_equal(1)
	table.play_out()
	assert_str(table.room.phase).is_equal("over")


func test_a_bot_covers_after_the_wait_and_the_person_takes_back() -> void:
	var table := _playing(3, ["Ana", "Nico"])
	var client := table.clients[1]
	var token := client.token
	table.clients.remove_at(1)
	table.cut(1)
	table.run(Room.COVER_AFTER_MS - 1000)
	assert_bool(table.room.host.seats[1].is_bot).is_false()
	table.run(2000)
	assert_bool(table.room.host.seats[1].is_bot).is_true()
	assert_bool(table.clients[0].seat(1)["bot"]).is_true()
	var again := table.enter("Nico", "ABCD", token)
	assert_int(again.my_seat()).is_equal(1)
	assert_bool(table.room.host.seats[1].is_bot).is_false()
	assert_bool(again.view.is_empty()).is_false()


func test_the_creator_can_put_the_bot_earlier() -> void:
	var table := _playing(3, ["Ana", "Nico"])
	table.clients[0].cover(1)
	table.run(100)
	assert_bool(table.room.host.seats[1].is_bot).is_false()
	table.clients.remove_at(1)
	table.cut(1)
	table.clients[0].cover(1)
	table.run(100)
	assert_bool(table.room.host.seats[1].is_bot).is_true()


func test_the_clock_waits_for_a_dropped_person() -> void:
	var table := _playing(3, ["Ana", "Nico", "Roc"])
	table.run(Room.START_GRACE_MS)
	var turn: int = table.clients[0].view["turn"]
	var watcher := table.clients[(turn + 1) % 3]
	var gone := table.clients[turn]
	table.clients.erase(gone)
	table.cut(turn)
	table.run(200)
	var left := watcher.left_ms
	table.run(5000)
	assert_int(watcher.left_ms).is_equal(left)


func test_a_bot_plays_when_the_time_runs_out() -> void:
	var table := _playing(3, ["Ana", "Nico", "Roc"])
	var before := table.room.host.seq
	table.run(Room.START_GRACE_MS + 44000)
	assert_int(table.room.host.seq).is_equal(before)
	for step in 20:
		table.run(200)
		OS.delay_msec(5)
	assert_int(table.room.host.seq).is_equal(before + 1)
	assert_bool(table.room.host.seats[table.clients[0].view["turn"] as int].is_bot).is_false()


func test_a_guest_who_leaves_is_covered_and_the_creator_closes_it() -> void:
	var table := _playing(3, ["Ana", "Nico", "Roc"])
	table.clients[1].leave()
	table.run(200)
	assert_bool(table.room.host.seats[1].is_bot).is_true()
	table.clients[0].leave()
	table.run(200)
	assert_array(table.log).is_equal(["Roc closed creator_left"])


func test_the_same_people_play_again() -> void:
	var table := _playing(3, ["Ana", "Nico"])
	table.play_out()
	table.clients[0].start()
	table.run(200)
	assert_str(table.room.phase).is_equal("over")
	table.clients[1].set_ready(true)
	table.run(200)
	table.clients[0].start()
	table.run(200)
	assert_str(table.room.phase).is_equal("playing")
	assert_int(table.clients[1].round_number).is_equal(2)
	assert_bool(table.clients[1].view["over"]).is_false()


func test_a_saved_table_continues_with_the_same_people() -> void:
	var table := _playing(3, ["Ana", "Nico"])
	table.run(8000)
	var data: Dictionary = bytes_to_var(var_to_bytes(table.room.snapshot()))
	var hand: PackedInt32Array = table.clients[1].view["hand"]
	table.room.host.stop()
	var next := RoomTable.create(3)
	next.room = Room.continue_match(MatchHost.restore(data))
	next.room.code = "ABCD"
	next.gate = RoomGate.for_room(next.room)
	next.gate.add_transport(next.host_transport)
	next.enter("Ana", "ABCD", next.room.creator_token())
	var second := next.enter("Nico")
	assert_int(second.my_seat()).is_equal(1)
	second.set_ready(true)
	next.run(100)
	next.clients[0].start()
	next.run(100)
	assert_bool(second.view["hand"] == hand).is_true()
	next.play_out()
	assert_str(next.room.phase).is_equal("over")


func test_too_many_messages_or_garbage_cut_the_line() -> void:
	var table := RoomTable.create(3)
	table.enter("Ana")
	table.enter("Nico")
	table.transports[1].send(Transport.HOST, "garbage".to_utf8_buffer())
	table.clients.remove_at(1)
	table.run(100)
	assert_bool(table.room.describe()["seats"][1]["online"]).is_false()
	var third := table.enter("Roc")
	for step in 60:
		third.set_ready(step % 2 == 0)
	table.clients.remove_at(1)
	table.run(100)
	assert_int(table.room.online_people()).is_equal(1)


func test_a_long_freeze_does_not_drop_anyone() -> void:
	var table := _playing(3, ["Ana", "Nico"])
	table.now += 120000
	table.run(200)
	assert_int(table.room.online_people()).is_equal(2)


func _playing(players: int, names: Array[String]) -> RoomTable:
	var table := RoomTable.create(players)
	for name in names:
		table.enter(name)
	for client in table.clients:
		client.set_ready(true)
	table.run(100)
	table.clients[0].start()
	table.run(200)
	return table
