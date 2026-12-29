class_name TestCariocaReference
extends GdUnitTestSuite

const SOURCES: Array[StringName] = [&"deck", &"discard"]

var _data: Dictionary
var _module := CariocaModule.new()


func before() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/carioca.json"))


func test_the_distance_matches_the_web() -> void:
	var problems: Array[int] = []
	for index in (_data["hands"] as Array).size():
		var row: Array = _data["hands"][index]
		var contract := CariocaContracts.of(int(row[0]))
		var hand := PackedInt32Array(row[1] as Array)
		var live := PackedByteArray(row[3] as Array)
		var plain := CariocaDistance.create(contract).of(hand)
		var weighed := CariocaDistance.create(contract, live).of(hand)
		if plain != int(row[2]) * CariocaDistance.UNIT or weighed != int(row[4]):
			problems.append(index)
	assert_int((_data["hands"] as Array).size()).is_equal(1500)
	assert_array(problems).is_empty()


func test_the_sets_found_match_the_web() -> void:
	var problems: Array[int] = []
	for index in (_data["hands"] as Array).size():
		var row: Array = _data["hands"][index]
		var hand := PackedInt32Array(row[1] as Array)
		var found := CariocaFinder.find(hand, CariocaContracts.of(int(row[0])))
		if JSON.stringify(found.map(_plans_data)) != _whole(row[5] as Array):
			problems.append(index)
	assert_array(problems).is_empty()


func test_every_state_matches_the_web_engine() -> void:
	var problems: Array[String] = []
	for match_data: Dictionary in _data["engine"]:
		var problem := _replay(match_data)
		if not problem.is_empty():
			problems.append(problem)
	assert_int((_data["engine"] as Array).size()).is_equal(20)
	assert_array(problems).is_empty()


func test_the_easy_bot_plays_like_the_web() -> void:
	assert_array(_differences("easy", CariocaBrain.EASY)).is_empty()


func test_the_medium_bot_plays_like_the_web() -> void:
	assert_array(_differences("medium", CariocaBrain.MEDIUM)).is_empty()


func test_the_hard_bot_plays_like_the_web() -> void:
	assert_array(_differences("hard", CariocaBrain.HARD)).is_empty()


func _replay(match_data: Dictionary) -> String:
	var state := _start(match_data) as CariocaState
	var rounds: Array = match_data["rounds"]
	var hashes: Array[String] = []
	for index: float in (match_data["moves"] as Array) + [-1.0]:
		var options := _module.legal_actions(state, state.turn)
		hashes.append(_digest(_state_data(state, options)))
		if state.status != CariocaRules.PLAYING or index < 0:
			if _digest(hashes) != rounds[state.round_index]:
				return "%s round %d" % [_label(match_data), state.round_index + 1]
			if index < 0:
				var score := _module.score(state)
				var same: bool = score["points"] == PackedInt32Array(match_data["totals"] as Array)
				var won := PackedInt32Array(match_data["winners"] as Array)
				same = same and score["winners"] == won
				return "" if same else "%s score" % _label(match_data)
			state = _module.next_round(state)
			options = _module.legal_actions(state, state.turn)
			hashes = [_digest(_state_data(state, options))]
		state = _module.apply_action(state, options[int(index)])
	return "%s never ended" % _label(match_data)


func _state_data(state: CariocaState, options: Array[Dictionary]) -> Array:
	return [
		state.dealer,
		state.status,
		state.turn,
		int(state.drawn),
		state.hands,
		state.stock,
		state.discards,
		state.melds.map(_meld_data),
		state.laid,
		_module.score(state)["points"],
		options.map(_action_data),
	]


func _meld_data(meld: Dictionary) -> Array:
	return [meld["kind"], meld["cards"], meld["start"], meld["seat"]]


func _action_data(action: Dictionary) -> Array:
	match action["type"]:
		&"draw":
			return [0, SOURCES.find(action["source"])]
		&"lay_down":
			return [1, _plans_data(action["melds"] as Array)]
		&"add":
			return [2, action["card"], action["meld"], action["end"]]
	return [3, action["card"]]


func _plans_data(plans: Array) -> Array:
	return plans.map(func(plan: Dictionary) -> Array: return [plan["kind"], plan["cards"]])


func _whole(data: Array) -> String:
	return JSON.stringify(data).replace(".0", "")


func _digest(data: Array) -> String:
	return JSON.stringify(data).md5_text().left(8)


func _differences(name: String, profile: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for match_data: Dictionary in _data[name]:
		var state := _start(match_data) as CariocaState
		var rng := Rng.new(int(match_data["seed"]))
		var moves: Array = match_data["moves"]
		for index in moves.size():
			if state.is_round_over():
				state = _module.next_round(state) as CariocaState
			var view := _module.view_for(state, state.turn)
			var options := _module.legal_actions(state, state.turn)
			var action := CariocaBrain.create(profile, view, options, rng).pick()
			if options.find(action) != int(moves[index]):
				problems.append(
					(
						"%s round %d move %d: %s, not %s"
						% [
							_label(match_data),
							state.round_index + 1,
							index,
							action,
							options[int(moves[index])]
						]
					)
				)
				break
			state = _module.apply_action(state, action) as CariocaState
	assert_int((_data[name] as Array).size()).is_greater(0)
	return problems


func _start(match_data: Dictionary) -> GameState:
	var config := MatchConfig.create(&"carioca", int(match_data["players"]))
	return _module.create_match(config, int(match_data["seed"]))


func _label(match_data: Dictionary) -> String:
	return "%d players, seed %d" % [int(match_data["players"]), int(match_data["seed"])]
