class_name TestEscobaReference
extends GdUnitTestSuite

const KINDS: Array[StringName] = [
	&"play", &"real_hand", &"real_table", &"soplar", &"deal", &"leftover"
]

var _data: Dictionary
var _module := EscobaModule.new()


func before() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/escoba.json"))


func test_every_state_matches_the_web_engine() -> void:
	var problems: Array[String] = []
	for match_data: Dictionary in _data["engine"]:
		var problem := _replay(match_data)
		if not problem.is_empty():
			problems.append(problem)
	assert_int((_data["engine"] as Array).size()).is_equal(180)
	assert_array(problems).is_empty()


func test_the_easy_bot_plays_like_the_web() -> void:
	assert_array(_differences("easy", EscobaEasyBot.new().pick)).is_empty()


func test_the_medium_bot_plays_like_the_web() -> void:
	assert_array(_differences("medium", EscobaMediumBot.new().pick)).is_empty()


func test_the_hard_bot_searches_like_the_web() -> void:
	assert_array(_differences("hard", _serial_search)).is_empty()


func _replay(match_data: Dictionary) -> String:
	var state := _start(match_data) as EscobaState
	var rounds: Array = match_data["rounds"]
	var hashes: Array[String] = []
	var done := 0
	for index: float in (match_data["moves"] as Array) + [-1.0]:
		var options := _every_option(state)
		hashes.append(_digest(_state_data(state, options)))
		while state.status != EscobaRules.PLAYING:
			if _digest([hashes, _end_data(state)]) != rounds[done]:
				return "%s round %d" % [_label(match_data), done + 1]
			done += 1
			if state.is_over():
				return ""
			state = _module.next_round(state)
			options = _every_option(state)
			hashes = [_digest(_state_data(state, options))]
		state = _module.apply_action(state, options[int(index)])
	return "%s never ended" % _label(match_data)


func _every_option(state: EscobaState) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for seat in state.players:
		options.append_array(_module.legal_actions(state, seat))
	return options


func _state_data(state: EscobaState, options: Array[Dictionary]) -> Array:
	var piles := state.piles.map(
		func(pile: Dictionary) -> Array:
			return [pile["cards"], pile["escobas"], pile["real_hand"], pile["real_table"]]
	)
	var soplada := (
		[] if state.soplada.is_empty() else [state.soplada["seat"], state.soplada["card"]]
	)
	return [
		state.dealer,
		state.status,
		state.turn,
		state.deck.size(),
		state.hands,
		state.table,
		piles,
		int(state.real_table_open),
		state.fresh,
		state.last_capturer,
		soplada,
		_move_data(state.moves[-1]),
		options.map(_action_data),
	]


func _end_data(state: EscobaState) -> Array:
	var results := state.results.map(
		func(result: Dictionary) -> Array:
			var rows := []
			for parts: Dictionary in result["breakdown"]:
				rows.append(EscobaScoring.PARTS.map(func(part: String) -> int: return parts[part]))
			return [result["points"], rows]
	)
	var totals := EscobaScoring.totals(state.results, state.players)
	return [results, totals, EscobaScoring.leaders(totals)]


func _action_data(action: Dictionary) -> Array:
	var data := [KINDS.find(action["type"] as StringName), action["seat"]]
	for field: String in ["card", "capture", "cards"]:
		if action.has(field):
			data.append(action[field])
	return data


func _move_data(move: Dictionary) -> Array:
	var data := [KINDS.find(move["type"] as StringName)]
	for field: String in ["deal", "seat", "from", "card", "captured", "cards"]:
		if move.has(field):
			data.append(move[field])
	if move.has("escoba"):
		data.append(int(move["escoba"] as bool))
	return data


func _digest(data: Array) -> String:
	return JSON.stringify(data).md5_text().left(8)


func _serial_search(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	var search := EscobaSearch.create(view, legal, 0)
	if search.actions.size() == 1:
		return search.actions[0]
	search.totals.resize(search.actions.size())
	for deal in EscobaSearch.DEALS:
		search.begin_round(rng)
		var gains := PackedFloat64Array()
		for option in search.actions.size():
			gains.append(search.evaluate(option, true))
		search.add(gains)
	return SearchJob.best_action([search])


func _differences(name: String, choose: Callable) -> Array[String]:
	var problems: Array[String] = []
	for match_data: Dictionary in _data[name]:
		var state := _start(match_data) as EscobaState
		var rng := Rng.new(int(match_data["seed"]))
		var moves: Array = match_data["moves"]
		for index in moves.size():
			if state.is_round_over():
				state = _module.next_round(state)
			var options := _module.turn_actions(state, state.turn)
			var action: Dictionary = choose.call(_module.view_for(state, state.turn), options, rng)
			if options.find(action) != int(moves[index]):
				problems.append("%s move %d" % [_label(match_data), index])
				break
			state = _module.apply_action(state, action)
	assert_int((_data[name] as Array).size()).is_greater(0)
	return problems


func _start(match_data: Dictionary) -> GameState:
	var config := MatchConfig.create(&"escoba", int(match_data["players"]))
	return _module.create_match(config, int(match_data["seed"]))


func _label(match_data: Dictionary) -> String:
	return "%d players, seed %d" % [int(match_data["players"]), int(match_data["seed"])]
