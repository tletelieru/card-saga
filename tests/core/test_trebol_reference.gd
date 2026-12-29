class_name TestTrebolReference
extends GdUnitTestSuite

var _data: Dictionary
var _module := TrebolModule.new()


func before() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/trebol.json"))


func test_every_state_matches_the_web_engine() -> void:
	var problems: Array[String] = []
	for match_data: Dictionary in _data["engine"]:
		var problem := _replay(match_data)
		if not problem.is_empty():
			problems.append(problem)
	assert_int((_data["engine"] as Array).size()).is_equal(200)
	assert_array(problems).is_empty()


func test_the_easy_bot_plays_like_the_web() -> void:
	assert_array(_differences("easy", TrebolEasyBot.new().pick)).is_empty()


func test_the_other_bots_search_like_the_web() -> void:
	assert_array(_differences("hard", _serial_search)).is_empty()


func _replay(match_data: Dictionary) -> String:
	var state := _start(match_data) as TrebolState
	var rounds: Array = match_data["rounds"]
	var hashes: Array[String] = []
	for index: float in (match_data["moves"] as Array) + [-1.0]:
		var options := _module.legal_actions(state, state.turn)
		hashes.append(_digest(_state_data(state, options)))
		if state.status != TrebolRules.PLAYING:
			if _digest(hashes) != rounds[state.round_index]:
				return "%s round %d" % [_label(match_data), state.round_index + 1]
			if state.is_over():
				var score := _module.score(state)
				var expected := [match_data["totals"], match_data["winners"]]
				var same := str([score["points"], score["winners"]]) == str(_whole(expected))
				return "" if same else "%s score" % _label(match_data)
			state = _module.next_round(state)
			options = _module.legal_actions(state, state.turn)
			hashes = [_digest(_state_data(state, options))]
		state = _module.apply_action(state, options[int(index)])
	return "%s never ended" % _label(match_data)


func _whole(lists: Array) -> Array:
	return lists.map(func(list: Array) -> PackedInt32Array: return PackedInt32Array(list))


func _state_data(state: TrebolState, options: Array[Dictionary]) -> Array:
	var last := []
	if not state.tricks.is_empty():
		var trick := state.tricks[-1]
		last = [trick["leader"], trick["cards"], trick["winner"]]
	return [
		state.dealer,
		state.status,
		state.turn,
		state.hands,
		state.current,
		last,
		state.board.ends(),
		state.moves.slice(-1).map(func(move: Dictionary) -> Array: return [move.seat, move.card]),
		TrebolScoring.round_points(state),
		options.map(func(action: Dictionary) -> int: return action.get("card", TrebolState.PASS)),
	]


func _digest(data: Array) -> String:
	return JSON.stringify(data).md5_text().left(8)


func _serial_search(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	view["people"] = PackedInt32Array([0])
	var search := TrebolSearch.create(view, legal, 0, TrebolHardBot.target_of(view))
	if search.actions.size() == 1:
		return search.actions[0]
	search.totals.resize(search.actions.size())
	for deal in TrebolSearch.DEALS:
		search.begin_round(rng)
		var gains := PackedFloat64Array()
		for option in search.actions.size():
			gains.append(search.evaluate(option, true))
		search.add(gains)
	return SearchJob.best_action([search])


func _differences(name: String, choose: Callable) -> Array[String]:
	var problems: Array[String] = []
	for match_data: Dictionary in _data[name]:
		var state := _start(match_data) as TrebolState
		var rng := Rng.new(int(match_data["seed"]))
		var moves: Array = match_data["moves"]
		for index in moves.size():
			if state.is_round_over():
				state = _module.next_round(state)
			var options := _module.legal_actions(state, state.turn)
			var action: Dictionary = choose.call(_module.view_for(state, state.turn), options, rng)
			if options.find(action) != int(moves[index]):
				problems.append(
					"%s round %d move %d" % [_label(match_data), state.round_index + 1, index]
				)
				break
			state = _module.apply_action(state, action)
	assert_int((_data[name] as Array).size()).is_greater(0)
	return problems


func _start(match_data: Dictionary) -> GameState:
	var config := MatchConfig.create(&"trebol", int(match_data["players"]))
	return _module.create_match(config, int(match_data["seed"]))


func _label(match_data: Dictionary) -> String:
	return "%d players, seed %d" % [int(match_data["players"]), int(match_data["seed"])]
