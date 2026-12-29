class_name TestMatchHost
extends GdUnitTestSuite

var _views: Dictionary[int, Dictionary] = {}
var _rejections: Array[StringName] = []
var _results: Array[Dictionary] = []


func before_test() -> void:
	_views.clear()
	_rejections.clear()
	_results.clear()


func test_a_table_of_bots_finishes() -> void:
	var host := _host([_bot(&"easy"), _bot(&"medium"), _bot(&"easy")], 4)
	_run(host)
	assert_int(_results.size()).is_equal(1)
	assert_int((_results[0]["points"] as PackedInt32Array).size()).is_equal(3)


func test_a_person_and_bots_finish() -> void:
	var host := _host([Seat.person("Nico"), _bot(&"easy"), _bot(&"easy")], 5)
	var action_id := 0
	for step in 5000:
		if host.is_over():
			break
		var legal := host.legal_actions(0)
		if not legal.is_empty():
			action_id += 1
			host.submit(0, action_id, legal[0])
		host.advance(step)
	assert_bool(host.is_over()).is_true()
	assert_array(_rejections).is_empty()


func test_wrong_moves_are_rejected_and_change_nothing() -> void:
	var host := _host([Seat.person("A"), Seat.person("B"), Seat.person("C")], 6)
	var turn: int = _views[0]["turn"]
	var other := (turn + 1) % 3
	var seq := host.seq
	var legal := host.legal_actions(turn)
	host.submit(other, 1, legal[0])
	host.submit(turn, 1, {"type": &"play", "card": 999})
	host.submit(7, 1, legal[0])
	assert_array(_rejections).is_equal([&"not_your_turn", &"illegal", &"not_seated"])
	assert_int(host.seq).is_equal(seq)


func test_the_seat_inside_the_action_is_ignored() -> void:
	var host := _host([Seat.person("A"), Seat.person("B"), Seat.person("C")], 6)
	var turn: int = _views[0]["turn"]
	var stolen := host.legal_actions(turn)[0].duplicate()
	stolen["seat"] = turn
	host.submit((turn + 1) % 3, 1, stolen)
	assert_array(_rejections).is_equal([&"not_your_turn"])


func test_a_repeated_action_is_applied_once() -> void:
	var host := _host([Seat.person("A"), Seat.person("B"), Seat.person("C")], 6)
	var turn: int = _views[0]["turn"]
	var action := host.legal_actions(turn)[0]
	host.submit(turn, 1, action)
	var seq := host.seq
	host.submit(turn, 1, action)
	assert_int(host.seq).is_equal(seq)
	assert_array(_rejections).is_empty()


func test_a_bot_covers_a_seat_until_the_person_returns() -> void:
	var host := _host([Seat.person("A"), Seat.person("B"), Seat.person("C")], 6)
	var turn: int = _views[0]["turn"]
	host.replace_with_bot(turn, &"easy")
	for step in 200:
		host.advance(step)
		OS.delay_usec(100)
	assert_int(_views[0]["turn"] as int).is_not_equal(turn)
	host.restore_player(turn)
	assert_bool(host.seats[turn].is_bot).is_false()
	assert_str(host.seats[turn].player_name).is_equal(["A", "B", "C"][turn])


func test_a_saved_match_continues_the_same() -> void:
	var host := _host([_bot(&"easy"), _bot(&"easy"), _bot(&"easy")], 8)
	for step in 15:
		host.advance(step)
	host.stop()
	var data: Dictionary = bytes_to_var(var_to_bytes(host.snapshot()))
	var copy := MatchHost.restore(data)
	copy.bot_delay_ms = 0
	assert_str(var_to_str(copy.view_of(0))).is_equal(var_to_str(host.view_of(0)))
	_run(host)
	copy.match_over.connect(_results.append)
	_run(copy)
	assert_int(_results.size()).is_equal(2)


func test_an_unknown_version_is_not_loaded() -> void:
	assert_object(MatchHost.restore({"version": 99})).is_null()


func test_a_new_round_waits_for_every_person() -> void:
	var host := _round_over([Seat.person("A"), Seat.person("B"), _bot(&"easy")])
	assert_array(Array(_views[0]["waiting"] as PackedInt32Array)).is_equal([0, 1])
	host.submit(0, 9001, {"type": &"play"})
	host.submit(0, 9002, {"type": MatchHost.NEXT})
	host.submit(0, 9003, {"type": MatchHost.NEXT})
	host.advance(0)
	assert_array(_rejections).is_equal([&"illegal", &"illegal"])
	assert_array(Array(_views[1]["waiting"] as PackedInt32Array)).is_equal([1])
	var copy := MatchHost.restore(bytes_to_var(var_to_bytes(host.snapshot())) as Dictionary)
	assert_array(Array(copy.acting_seats())).is_equal([1])
	host.submit(1, 9001, {"type": MatchHost.NEXT})
	host.advance(0)
	assert_int(_views[0]["round"] as int).is_equal(2)
	assert_bool(_views[0]["round_over"] as bool).is_false()


func test_somebody_who_left_does_not_block_the_new_round() -> void:
	var host := _round_over([Seat.person("A"), Seat.person("B")])
	host.submit(0, 9001, {"type": MatchHost.NEXT})
	host.replace_with_bot(1, &"easy")
	host.advance(0)
	assert_int(_views[0]["round"] as int).is_equal(2)


func test_a_play_waits_while_someone_can_blow() -> void:
	var host := _blowable()
	var turn: int = _views[0]["turn"]
	var seq := host.seq
	host.advance(0)
	var play: Dictionary = _play_of(host, turn)
	host.submit(turn, 9001, play)
	assert_int(host.seq).is_equal(seq)
	host.advance(EscobaModule.SOPLADA_MS - 1)
	assert_int(host.seq).is_equal(seq)
	host.advance(EscobaModule.SOPLADA_MS)
	host.advance(EscobaModule.SOPLADA_MS)
	assert_int(host.seq).is_equal(seq + 1)
	assert_array(_rejections).is_empty()


func test_easy_bots_give_the_person_more_time_to_blow() -> void:
	var easy := EscobaModule.SOPLADA_MS * EscobaModule.EASY_PACE
	assert_int(_window_with(&"easy")).is_equal(roundi(easy))
	assert_int(_window_with(&"medium")).is_equal(EscobaModule.SOPLADA_MS)


func test_a_blow_beats_the_play_that_waits() -> void:
	var host := _blowable()
	var turn: int = _views[0]["turn"]
	host.advance(0)
	host.submit(turn, 9001, _play_of(host, turn))
	var blower := -1
	for seat in host.seats.size():
		for action in host.legal_actions(seat):
			if seat != turn and action["type"] == &"soplar" and blower < 0:
				blower = seat
				host.submit(seat, 9001, action)
	assert_int(blower).is_greater_equal(0)
	assert_array(_rejections).is_equal([&"stale"])
	assert_int(_views[0]["turn"] as int).is_equal(turn)
	assert_str(String(_views[0]["moves"][-1]["type"] as StringName)).is_equal("soplar")


func _window_with(level: StringName) -> int:
	for seed_value in 200:
		var host := _host([Seat.person("A"), _bot(level)], seed_value, &"escoba", 1.0)
		for action in EscobaModule.new().legal_actions(host.get(&"_state") as GameState, 1):
			if action["type"] != &"play" or not (action["capture"] as PackedInt32Array).is_empty():
				continue
			host.call(&"_apply", 1, action)
			if not host.legal_actions(0).filter(_is_blow).is_empty():
				return host.get(&"_window_ms")
			break
	fail("No card could be blown")
	return 0


func _is_blow(action: Dictionary) -> bool:
	return action["type"] == &"soplar"


func _play_of(host: MatchHost, seat: int) -> Dictionary:
	for action in host.legal_actions(seat):
		if action["type"] == &"play":
			return action
	return {}


func _round_over(seats: Array[Seat]) -> MatchHost:
	var host := _host(seats, 5, &"escoba")
	for step in 3000:
		if _views[0]["round_over"]:
			return host
		for seat in seats.size():
			var legal := host.legal_actions(seat)
			if not seats[seat].is_bot and not legal.is_empty():
				host.submit(seat, step + 1, legal[0])
		host.advance(step)
		OS.delay_usec(50)
	fail("The round never ended")
	return host


func _blowable() -> MatchHost:
	for seed_value in 200:
		var people: Array[Seat] = [Seat.person("A"), Seat.person("B"), Seat.person("C")]
		var host := _host(people, seed_value, &"escoba", 1.0)
		if host.get(&"_window_ms") > 0:
			continue
		var turn: int = _views[0]["turn"]
		for action in host.legal_actions(turn):
			if action["type"] != &"play" or not (action["capture"] as PackedInt32Array).is_empty():
				continue
			host.submit(turn, 1, action)
			var third := (turn + 2) % 3
			if not host.legal_actions(third).is_empty():
				return host
			break
	fail("No card could be blown")
	return null


func _bot(level: StringName) -> Seat:
	return Seat.bot("Bot", level)


func _host(
	seats: Array[Seat], seed_value: int, game: StringName = &"brisca", scale: float = 0.0
) -> MatchHost:
	var host := MatchHost.new()
	host.bot_delay_ms = 0
	host.reaction_scale = scale
	host.view_ready.connect(
		func(seat: int, _seq: int, view: Dictionary) -> void: _views[seat] = view
	)
	host.rejected.connect(
		func(_seat: int, _id: int, reason: StringName) -> void: _rejections.append(reason)
	)
	host.match_over.connect(_results.append)
	host.start(MatchConfig.create(game, seats.size()), seats, seed_value)
	return host


func _run(host: MatchHost) -> void:
	for step in 20000:
		if host.is_over():
			return
		host.advance(step)
		OS.delay_usec(50)
