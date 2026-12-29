class_name TestOneReference
extends GdUnitTestSuite

const TYPES: Array[StringName] = [
	OneModule.PLAY,
	OneModule.DRAW,
	OneModule.PASS,
	OneModule.CALL,
	OneModule.CATCH,
	OneModule.CHOOSE
]

var _data: Dictionary
var _module := OneModule.new()


func before() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/one.json"))


func test_every_state_matches_the_web_engine() -> void:
	var problems: Array[String] = []
	for match_data: Dictionary in _data["engine"]:
		var problem := _replay(match_data)
		if not problem.is_empty():
			problems.append(problem)
	assert_int((_data["engine"] as Array).size()).is_equal(40)
	assert_array(problems).is_empty()


func test_the_easy_bot_plays_like_the_web() -> void:
	assert_array(_differences("easy", OneEasyBot.new().pick)).is_empty()


func test_the_medium_bot_plays_like_the_web() -> void:
	assert_array(_differences("medium", OneMediumBot.new().pick)).is_empty()


func test_the_hard_bot_plays_like_the_web() -> void:
	assert_array(_differences("hard", OneHardBot.new().pick)).is_empty()


func _replay(match_data: Dictionary) -> String:
	var rules := {
		OneRules.TARGET: int(match_data["target"]),
		OneRules.STACKING: match_data["rules"][0] == 1.0,
		OneRules.DRAW_TO_PLAY: match_data["rules"][1] == 1.0,
	}
	var state := _start(match_data, rules)
	var hashes: Array[String] = []
	for move: Array in match_data["moves"]:
		var seat := state.turn if move.is_empty() else int(move[0])
		var options := _module.legal_actions(state, seat)
		hashes.append(_digest([seat] + _state_data(state, options)))
		if not move.is_empty():
			state = _module.apply_action(state, options[int(move[1])]) as OneState
			continue
		if _digest(hashes) != match_data["rounds"][state.round_index]:
			return "%s round %d" % [_label(match_data), state.round_index + 1]
		hashes.clear()
		state = _module.next_round(state) as OneState
	hashes.append(_digest([state.turn] + _state_data(state, [])))
	var score := _module.score(state)
	var same: bool = _digest(hashes) == match_data["rounds"][-1] and state.is_over()
	same = same and score["points"] == PackedInt32Array(match_data["totals"] as Array)
	same = same and score["winners"] == PackedInt32Array(match_data["winners"] as Array)
	return "" if same else "%s end" % _label(match_data)


func _state_data(state: OneState, options: Array[Dictionary]) -> Array:
	return [
		state.dealer,
		state.status,
		state.turn,
		state.direction,
		state.hands,
		state.deck,
		state.discards,
		state.hue,
		int(state.choosing),
		state.pending,
		state.called,
		state.exposed,
		state.passes,
		_module.score(state)["points"],
		options.map(_action_data),
	]


func _action_data(action: Dictionary) -> Array:
	return [TYPES.find(action["type"]), action.get("card", -1), action.get("color", -1)]


func _digest(data: Array) -> String:
	return JSON.stringify(data).md5_text().left(8)


func _differences(name: String, pick: Callable) -> Array[String]:
	var problems: Array[String] = []
	assert_int((_data[name] as Array).size()).is_equal(20)
	for match_data: Dictionary in _data[name]:
		var state := _start(match_data, {})
		var rng := Rng.new(int(match_data["seed"]))
		var moves: Array = match_data["moves"]
		for index in moves.size():
			if state.is_round_over():
				state = _module.next_round(state) as OneState
			var view := _module.view_for(state, state.turn)
			var options := _module.legal_actions(state, state.turn)
			var action: Dictionary = pick.call(view, options, rng)
			if options.find(action) != int(moves[index]):
				problems.append("%s move %d: %s" % [_label(match_data), index, action])
				break
			state = _module.apply_action(state, action) as OneState
		if problems.is_empty() and not state.is_over():
			problems.append("%s never ended" % _label(match_data))
	return problems


func _start(match_data: Dictionary, rules: Dictionary) -> OneState:
	var config := MatchConfig.create(&"one", int(match_data["players"]), rules)
	return _module.create_match(config, int(match_data["seed"])) as OneState


func _label(match_data: Dictionary) -> String:
	return "%d players, seed %d" % [match_data["players"], match_data["seed"]]
