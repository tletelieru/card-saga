class_name TestBriscaReference
extends GdUnitTestSuite

const GOLPE := 512

var _data: Dictionary
var _module := BriscaModule.new()


func before() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/brisca.json"))


func test_every_state_matches_the_web_engine() -> void:
	var problems: Array[String] = []
	for match_data: Dictionary in _data["engine"]:
		var state := _start(match_data)
		var states: Array = match_data["states"]
		var moves: Array = match_data["moves"]
		for index in states.size():
			if fingerprint(state) != states[index]:
				problems.append("%s move %d" % [_label(match_data), index])
				break
			if index < moves.size():
				state = _module.apply_action(state, _action(state, int(moves[index])))
	assert_int((_data["engine"] as Array).size()).is_equal(400)
	assert_array(problems).is_empty()


func test_the_easy_bot_plays_like_the_web() -> void:
	var bot := BriscaEasyBot.new()
	var choose := func(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
		return bot.pick(view, legal, rng)
	assert_array(_differences("easy", choose)).is_empty()


func test_the_medium_bot_searches_like_the_web() -> void:
	assert_array(_differences("medium", _serial_search.bind(4, false, 0))).is_empty()


func test_the_hard_bot_searches_like_the_web() -> void:
	assert_array(_differences("hard", _serial_search.bind(48, true, 9))).is_empty()


func fingerprint(state: GameState) -> String:
	var brisca := state as BriscaState
	var total := _module.score(state)
	var data := [
		brisca.dealer,
		brisca.trump,
		brisca.turn,
		brisca.hands,
		brisca.current,
		_rows(brisca.tricks, ["leader", "cards", "winner"]),
		_rows(brisca.cantos, ["seat", "suit", "points", "trick", "card"]),
		int(brisca.over),
		_module.legal_actions(state, brisca.turn).map(_code),
		total["points"],
		total["tricks"],
		total["monos"],
		_rows(total["breakdown"] as Array, ["aces", "threes", "cantos", "last"]),
		int(total["tiebreak"] as bool),
		total["winners"],
	]
	return JSON.stringify(data).md5_text().left(8)


func _rows(items: Array, keys: Array[String]) -> Array:
	var rows := []
	for item: Dictionary in items:
		var row := []
		for key in keys:
			row.append(item[key])
		rows.append(row)
	return rows


func _serial_search(
	view: Dictionary, legal: Array[Dictionary], rng: Rng, deals: int, counting: bool, exact: int
) -> Dictionary:
	var search := BriscaSearch.create(view, legal, 0, deals, counting, exact)
	if search.actions.size() == 1:
		return search.actions[0]
	search.totals.resize(search.actions.size())
	for deal in deals:
		search.begin_round(rng)
		var gains := PackedFloat64Array()
		for option in search.actions.size():
			gains.append(search.evaluate(option, true))
		search.add(gains)
	return SearchJob.best_action([search])


func _differences(name: String, choose: Callable) -> Array[String]:
	var problems: Array[String] = []
	for match_data: Dictionary in _data[name]:
		var state := _start(match_data)
		var rng := Rng.new(int(match_data["seed"]))
		for expected: float in match_data["moves"]:
			var seat := (state as BriscaState).turn
			var action: Dictionary = choose.call(
				_module.view_for(state, seat), _module.legal_actions(state, seat), rng
			)
			if _code(action) != int(expected):
				problems.append(_label(match_data))
				break
			state = _module.apply_action(state, action)
	assert_int((_data[name] as Array).size()).is_greater(0)
	return problems


func _start(match_data: Dictionary) -> GameState:
	var config := MatchConfig.create(&"brisca", int(match_data["players"]))
	return _module.create_match(config, int(match_data["seed"]))


func _label(match_data: Dictionary) -> String:
	return "%d players, seed %d" % [int(match_data["players"]), int(match_data["seed"])]


func _code(action: Dictionary) -> int:
	return int(action["card"]) + (GOLPE if action["golpe"] else 0)


func _action(state: GameState, code: int) -> Dictionary:
	return {
		"type": &"play",
		"seat": (state as BriscaState).turn,
		"card": code & ~GOLPE,
		"golpe": code >= GOLPE,
	}
