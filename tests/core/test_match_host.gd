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


func _bot(level: StringName) -> Seat:
	return Seat.bot("Bot", level)


func _host(seats: Array[Seat], seed_value: int) -> MatchHost:
	var host := MatchHost.new()
	host.bot_delay_ms = 0
	host.view_ready.connect(
		func(seat: int, _seq: int, view: Dictionary) -> void: _views[seat] = view
	)
	host.rejected.connect(
		func(_seat: int, _id: int, reason: StringName) -> void: _rejections.append(reason)
	)
	host.match_over.connect(_results.append)
	host.start(MatchConfig.create(&"brisca", seats.size()), seats, seed_value)
	return host


func _run(host: MatchHost) -> void:
	for step in 20000:
		if host.is_over():
			return
		host.advance(step)
		OS.delay_usec(50)
