class_name TestEscoba
extends GdUnitTestSuite

var _module := EscobaModule.new()


func test_the_forty_cards_are_always_there() -> void:
	for players in _module.seat_options():
		for seed_value in 10:
			var rng := Rng.new(seed_value)
			var state := _module.create_match(MatchConfig.create(&"escoba", players), seed_value)
			while not state.is_over():
				_check_cards(state as EscobaState)
				if state.is_round_over():
					state = _module.next_round(state)
					continue
				var options: Array[Dictionary] = []
				for seat in players:
					options.append_array(_module.legal_actions(state, seat))
				state = _module.apply_action(state, options[rng.below(options.size())])


func test_broken_actions_are_refused() -> void:
	var state := _module.create_match(MatchConfig.create(&"escoba", 2), 3) as EscobaState
	var card := state.hands[state.turn][0]
	var broken: Array[Dictionary] = [
		{},
		{"seat": 9, "type": &"play"},
		{"seat": "0", "type": &"play"},
		{"seat": state.turn, "type": 4},
		{"seat": state.turn, "type": &"play"},
		{"seat": state.turn, "type": &"play", "card": "x", "capture": []},
		{"seat": state.turn, "type": &"play", "card": card, "capture": "all"},
		{"seat": state.turn, "type": &"play", "card": card, "capture": state.table},
		{"seat": state.turn, "type": &"soplar", "cards": state.table},
		{"seat": 1 - state.turn, "type": &"play", "card": card, "capture": PackedInt32Array()},
	]
	for action in broken:
		assert_bool(_module.is_legal(state, action)).is_false()


func test_a_view_hides_the_other_hands_and_the_deck() -> void:
	var state := _module.create_match(MatchConfig.create(&"escoba", 3), 3) as EscobaState
	var view := _module.view_for(state, 0)
	assert_bool(view.has("deck")).is_false()
	assert_bool(view.has("rng")).is_false()
	assert_bool(view.has("hands")).is_false()
	assert_bool(view["hand"] == state.hands[0]).is_true()


func test_a_blow_takes_what_the_other_left() -> void:
	var state := _dropped()
	var card: int = state.soplada["card"]
	var next := _module.apply_action(state, _module.reactions(state, 1)[0]) as EscobaState
	assert_bool((next.piles[1]["cards"] as PackedInt32Array).has(card)).is_true()
	assert_array(next.piles[1]["escobas"] as Array).is_empty()
	assert_int(next.turn).is_equal(state.turn)
	assert_dict(next.soplada).is_empty()
	assert_array(_module.reactions(state, state.soplada["seat"] as int)).is_empty()


func test_partners_share_the_place() -> void:
	var score := {
		"points": PackedInt32Array([9, 15, 9, 15]),
		"teams": _module.teams(4),
		"winners": PackedInt32Array([1, 3])
	}
	assert_int(Standing.place(score, 0)).is_equal(2)
	assert_int(Standing.place(score, 3)).is_equal(1)
	assert_bool(Standing.is_tied(score)).is_false()
	var tied := {"points": PackedInt32Array([5, 5, 2]), "winners": PackedInt32Array([0, 1])}
	assert_bool(Standing.is_tied(tied)).is_true()
	assert_int(Standing.place(tied, 2)).is_equal(3)


func _dropped() -> EscobaState:
	var state := _module.create_match(MatchConfig.create(&"escoba", 2), 1) as EscobaState
	state.turn = 0
	state.dealer = 1
	state.real_table_open = false
	var five := CardCode.make(SpanishDeck.Suit.OROS, 5)
	state.hands = [
		PackedInt32Array([five, CardCode.make(SpanishDeck.Suit.OROS, 1)]),
		PackedInt32Array([CardCode.make(SpanishDeck.Suit.OROS, 2)])
	]
	state.table = PackedInt32Array([CardCode.make(SpanishDeck.Suit.COPAS, 12)])
	return (
		_module.apply_action(
			state, {"seat": 0, "type": &"play", "card": five, "capture": PackedInt32Array()}
		)
		as EscobaState
	)


func _sorted(cards: PackedInt32Array) -> PackedInt32Array:
	var sorted := cards.duplicate()
	sorted.sort()
	return sorted


func _check_cards(state: EscobaState) -> void:
	var all := state.deck + state.table
	for hand in state.hands:
		all += hand
	for pile in state.piles:
		all += pile["cards"] as PackedInt32Array
	assert_bool(_sorted(all) == _sorted(SpanishDeck.create())).is_true()
