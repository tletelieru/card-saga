class_name TestTeleReference
extends GdUnitTestSuite

const SOURCES: Array[StringName] = [&"deck", &"discard", &"trump", &"mirror"]

var _data: Dictionary
var _module := TeleModule.new()


func before() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/tele.json"))


func test_the_solver_matches_the_web() -> void:
	var problems: Array[Array] = []
	var solver := TeleSolver.new()
	for row: Array in _data["hands"]:
		var trump := int(row[0])
		var hand := PackedInt32Array(row[1] as Array)
		var same: bool = (
			solver.distance(hand, trump) == int(row[2])
			and solver.points(hand, trump) == int(row[3])
			and solver.partition(hand, trump, false)["points"] == int(row[3])
			and solver.covers(hand, trump) == PackedInt32Array(row[4] as Array)
		)
		if not same:
			problems.append(row)
	assert_int((_data["hands"] as Array).size()).is_equal(1000)
	assert_array(problems).is_empty()


func test_every_state_matches_the_web_engine() -> void:
	var problems: Array[String] = []
	for match_data: Dictionary in _data["engine"]:
		var problem := _replay(match_data)
		if not problem.is_empty():
			problems.append(problem)
	assert_int((_data["engine"] as Array).size()).is_equal(30)
	assert_array(problems).is_empty()


func test_the_easy_bot_plays_like_the_web() -> void:
	assert_array(_differences("easy", TeleEasyBot.new().pick)).is_empty()


func test_the_medium_bot_plays_like_the_web() -> void:
	assert_array(_differences("medium", _search.bind(TeleMediumBot.new()))).is_empty()


func test_the_hard_bot_plays_like_the_web() -> void:
	assert_array(_differences("hard", _search.bind(TeleHardBot.new()))).is_empty()


func _replay(match_data: Dictionary) -> String:
	var state := _start(match_data) as TeleState
	var rounds: Array = match_data["rounds"]
	var hashes: Array[String] = []
	for index: float in (match_data["moves"] as Array) + [-1.0]:
		var options := _module.legal_actions(state, state.turn)
		hashes.append(_digest(_state_data(state, options)))
		if state.status != TeleRules.PLAYING or index < 0:
			if _digest(hashes) != rounds[state.round_index]:
				return "%s round %d" % [_label(match_data), state.round_index + 1]
			if index < 0:
				var points: PackedInt32Array = _module.score(state)["points"]
				var same := points == PackedInt32Array(match_data["totals"] as Array)
				same = same and state.winner == int(match_data["winner"])
				return "" if same else "%s score" % _label(match_data)
			state = _module.next_round(state)
			options = _module.legal_actions(state, state.turn)
			hashes = [_digest(_state_data(state, options))]
		state = _module.apply_action(state, options[int(index)])
	return "%s never ended" % _label(match_data)


func _state_data(state: TeleState, options: Array[Dictionary]) -> Array:
	return [
		state.dealer,
		state.status,
		state.turn,
		state.hands,
		state.stock,
		state.discards,
		state.trump,
		int(state.trump_on_table),
		state.mirror,
		state.mirror_offer,
		state.draws,
		_module.score(state)["points"],
		options.map(_action_data),
	]


func _action_data(action: Dictionary) -> Array:
	match action["type"]:
		&"draw":
			return [0, SOURCES.find(action["source"])]
		&"go_out":
			return [1, action["cover"]]
	return [2, action["card"]]


func _digest(data: Array) -> String:
	return JSON.stringify(data).md5_text().left(8)


func _search(view: Dictionary, legal: Array[Dictionary], rng: Rng, bot: Bot) -> Dictionary:
	var search := bot.job(view, legal, 0)
	if search.actions.size() == 1 and search.actions[0]["type"] == &"go_out":
		return search.actions[0]
	search.totals.resize(search.actions.size())
	search.begin_round(rng)
	var gains := PackedFloat64Array()
	for option in search.actions.size():
		gains.append(search.evaluate(option, true))
	search.add(gains)
	return SearchJob.best_action([search])


func _differences(name: String, choose: Callable) -> Array[String]:
	var problems: Array[String] = []
	for match_data: Dictionary in _data[name]:
		var state := _start(match_data) as TeleState
		var rng := Rng.new(int(match_data["seed"]))
		var moves: Array = match_data["moves"]
		for index in moves.size():
			if state.is_round_over():
				state = _module.next_round(state) as TeleState
			var view := _module.view_for(state, state.turn)
			var options := _module.legal_actions(state, state.turn)
			var action: Dictionary = choose.call(view, options, rng)
			if options.find(action) != int(moves[index]):
				problems.append(
					"%s round %d move %d" % [_label(match_data), state.round_index + 1, index]
				)
				break
			state = _module.apply_action(state, action) as TeleState
	assert_int((_data[name] as Array).size()).is_greater(0)
	return problems


func _start(match_data: Dictionary) -> GameState:
	var config := MatchConfig.create(&"tele", int(match_data["players"]))
	return _module.create_match(config, int(match_data["seed"]))


func _label(match_data: Dictionary) -> String:
	return "%d players, seed %d" % [int(match_data["players"]), int(match_data["seed"])]
