class_name TestTrebol
extends GdUnitTestSuite

var _module := TrebolModule.new()


func test_the_cards_are_always_there_and_every_match_ends() -> void:
	for players in _module.seat_options():
		var expected := _sorted(FrenchDeck.cards_at(TrebolRules.deck(players)))
		for seed_value in 10:
			var rng := Rng.new(seed_value)
			var state := _start(players, seed_value)
			while not state.is_over():
				if state.is_round_over():
					state = _module.next_round(state) as TrebolState
				assert_bool(_sorted(_every_card(state)) == expected).is_true()
				var options := _module.legal_actions(state, state.turn)
				state = (
					_module.apply_action(state, options[rng.below(options.size())]) as TrebolState
				)
			assert_int(state.results.size()).is_equal(6)


func test_broken_actions_are_refused() -> void:
	var state := _start(4, 3)
	var turn := state.turn
	var other := state.hands[(turn + 1) % 4][0]
	var broken: Array[Dictionary] = [
		{},
		{"seat": 9, "type": &"play"},
		{"seat": "0", "type": &"play"},
		{"seat": turn, "type": 4},
		{"seat": turn, "type": &"play"},
		{"seat": turn, "type": &"play", "card": "x"},
		{"seat": turn, "type": &"play", "card": other},
		{"seat": turn, "type": &"pass"},
		{"seat": (turn + 1) % 4, "type": &"play", "card": other},
	]
	for action in broken:
		assert_bool(_module.is_legal(state, action)).is_false()


func test_a_view_hides_the_other_hands() -> void:
	var state := _start(3, 3)
	var view := _module.view_for(state, 1)
	assert_bool(view.has("hands")).is_false()
	assert_bool(view.has("rng")).is_false()
	assert_bool(view["hand"] == state.hands[1]).is_true()


func test_a_saved_match_is_the_same_in_every_round() -> void:
	var state := _start(3, 7)
	while not state.is_over():
		if state.is_round_over():
			state = _module.next_round(state) as TrebolState
		var data: Dictionary = bytes_to_var(var_to_bytes(state.to_data()))
		var copy := _module.load_state(data)
		for seat in 3:
			var same := (
				var_to_str(_module.view_for(copy, seat))
				== var_to_str(_module.view_for(state, seat))
			)
			assert_bool(same).is_true()
		var action := _module.legal_actions(state, state.turn)[-1]
		state = _module.apply_action(state, action) as TrebolState


func test_every_bot_finishes_with_legal_moves() -> void:
	for level in GameModule.LEVELS:
		var bot := _module.create_bot(level)
		var state := _start(4, 2)
		while not state.is_over():
			if state.is_round_over():
				state = _module.next_round(state) as TrebolState
			var legal := _module.legal_actions(state, state.turn)
			var view := _module.view_for(state, state.turn)
			view["people"] = PackedInt32Array([0])
			var action := bot.choose(view, legal, state.turn, 1)
			assert_bool(_module.is_legal(state, action)).is_true()
			state = _module.apply_action(state, action) as TrebolState


func test_hard_bots_team_up_against_the_person_ahead() -> void:
	var view := {"seat": 2, "score": {"points": PackedInt32Array([10, 40, 90, 60])}}
	assert_int(TrebolHardBot.target_of(view)).is_equal(TrebolSearch.NOBODY)
	view["people"] = PackedInt32Array([0, 1])
	assert_int(TrebolHardBot.target_of(view)).is_equal(1)
	view["people"] = PackedInt32Array([2])
	assert_int(TrebolHardBot.target_of(view)).is_equal(TrebolSearch.NOBODY)


func test_the_ace_of_diamonds_follows_the_three_with_three_players() -> void:
	var board := TrebolDomino.create(3)
	for rank: int in [7, 6, 5, 4, 3]:
		board.place(FrenchDeck.index_of(CardCode.make(FrenchDeck.Suit.DIAMONDS, rank)))
	assert_bool(board.fits(FrenchDeck.index_of(17))).is_true()
	board.players = 4
	assert_bool(board.fits(FrenchDeck.index_of(17))).is_false()
	assert_bool(board.fits(FrenchDeck.index_of(18))).is_true()


func _start(players: int, seed_value: int) -> TrebolState:
	return _module.create_match(MatchConfig.create(&"trebol", players), seed_value) as TrebolState


func _every_card(state: TrebolState) -> PackedInt32Array:
	var all := state.current.duplicate()
	for hand in state.hands:
		all += hand
	for trick in state.tricks:
		all += trick["cards"] as PackedInt32Array
	for move in state.moves:
		if move["card"] != TrebolState.PASS:
			all.append(move["card"] as int)
	return all


func _sorted(cards: PackedInt32Array) -> PackedInt32Array:
	var sorted := cards.duplicate()
	sorted.sort()
	return sorted
