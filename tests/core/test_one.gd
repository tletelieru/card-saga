class_name TestOne
extends GdUnitTestSuite

const TURNS := 400

var _module := OneModule.new()


func test_the_cards_are_always_there_with_random_moves() -> void:
	var expected := _sorted(OneDeck.create())
	assert_int(expected.size()).is_equal(OneDeck.SIZE)
	for players in _module.seat_options():
		for seed_value in 4:
			var rng := Rng.new(seed_value)
			var rules := {
				OneRules.STACKING: seed_value % 2 == 0, OneRules.DRAW_TO_PLAY: seed_value > 1
			}
			var state := _start(players, seed_value, rules)
			for turn in TURNS:
				if state.is_over():
					break
				if state.is_round_over():
					state = _module.next_round(state) as OneState
				var seat := state.turn
				if state.exposed >= 0 and rng.below(2) == 0:
					seat = rng.below(players)
				var options := _module.legal_actions(state, seat)
				var action := options[rng.below(options.size())]
				assert_bool(_module.is_legal(state, action)).is_true()
				state = _module.apply_action(state, action) as OneState
				assert_bool(_sorted(_every_card(state)) == expected).is_true()


func test_broken_actions_are_refused() -> void:
	var state := _ready_to_play()
	var red := CardCode.make(OneDeck.Hue.RED, 3)
	var blue := CardCode.make(OneDeck.Hue.BLUE, 5)
	var wild := CardCode.make(OneDeck.WILD_SUIT, OneDeck.WILD)
	var broken: Array[Dictionary] = [
		{},
		{"seat": 9, "type": &"draw"},
		{"seat": "0", "type": &"draw"},
		{"seat": 0, "type": 4},
		{"seat": 1, "type": &"draw"},
		{"seat": 0, "type": &"pass"},
		{"seat": 0, "type": &"catch"},
		{"seat": 0, "type": &"one"},
		{"seat": 0, "type": &"choose", "color": 1},
		{"seat": 0, "type": &"play"},
		{"seat": 0, "type": &"play", "card": "x"},
		{"seat": 0, "type": &"play", "card": 9999},
		{"seat": 0, "type": &"play", "card": blue},
		{"seat": 0, "type": &"play", "card": red, "color": 2},
		{"seat": 0, "type": &"play", "card": wild},
		{"seat": 0, "type": &"play", "card": wild, "color": 4},
		{"seat": 0, "type": &"play", "card": wild, "color": "1"},
	]
	for action in broken:
		assert_bool(_module.is_legal(state, action)).is_false()
	assert_bool(_module.is_legal(state, {"seat": 0, "type": &"play", "card": red})).is_true()
	(
		assert_bool(_module.is_legal(state, {"seat": 0, "type": &"play", "card": wild, "color": 3}))
		. is_true()
	)


func test_forgetting_to_call_can_be_caught_once() -> void:
	var state := _ready_to_play()
	var red := CardCode.make(OneDeck.Hue.RED, 3)
	state.hands[0] = PackedInt32Array([red, CardCode.make(OneDeck.Hue.BLUE, 5)])
	var play := {"seat": 0, "type": &"play", "card": red}
	var silent := _module.apply_action(state, play) as OneState
	assert_int(_module.reaction_window_ms(silent)).is_equal(OneModule.WINDOW_MS)
	assert_bool(_module.is_legal(silent, {"seat": 0, "type": &"catch"})).is_false()
	assert_bool(_module.is_legal(silent, {"seat": 2, "type": &"catch"})).is_true()
	var caught := _module.apply_action(silent, {"seat": 2, "type": &"catch"}) as OneState
	assert_int(caught.hands[0].size()).is_equal(2)
	assert_bool(_module.is_legal(caught, {"seat": 1, "type": &"catch"})).is_false()
	var late := _module.apply_action(silent, {"seat": 0, "type": &"one"}) as OneState
	assert_bool(_module.is_legal(late, {"seat": 1, "type": &"catch"})).is_false()
	var called := _module.apply_action(state, {"seat": 0, "type": &"one"}) as OneState
	called = _module.apply_action(called, play) as OneState
	assert_int(called.exposed).is_equal(OneState.NOBODY)
	assert_int(_module.reaction_window_ms(called)).is_equal(OneModule.WINDOW_MS)


func test_stacking_only_exists_with_the_house_rule() -> void:
	for stacks: bool in [true, false]:
		var state := _ready_to_play({OneRules.STACKING: stacks})
		var two := CardCode.make(OneDeck.Hue.RED, OneDeck.DRAW_TWO)
		var answer := CardCode.make(OneDeck.Hue.BLUE, OneDeck.DRAW_TWO)
		state.hands[0].append(two)
		state.hands[1].append(answer)
		state = (_module.apply_action(state, {"seat": 0, "type": &"play", "card": two}) as OneState)
		assert_int(state.pending).is_equal(2)
		var reply := {"seat": 1, "type": &"play", "card": answer}
		assert_bool(_module.is_legal(state, reply)).is_equal(stacks)
		var before := state.hands[1].size()
		var drew := _module.apply_action(state, {"seat": 1, "type": &"draw"}) as OneState
		assert_int(drew.hands[1].size()).is_equal(before + 2)
		assert_int(drew.turn).is_equal(1)


func test_strange_options_become_the_usual_ones() -> void:
	var usual := {OneRules.TARGET: 500, OneRules.STACKING: true, OneRules.DRAW_TO_PLAY: false}
	assert_dict(_module.clean_options({})).is_equal(usual)
	var strange := {OneRules.TARGET: 7, OneRules.STACKING: "no", "extra": [1], 4: 5}
	assert_dict(_module.clean_options(strange)).is_equal(usual)
	var chosen := {OneRules.TARGET: 200, OneRules.STACKING: false, OneRules.DRAW_TO_PLAY: true}
	assert_dict(_module.clean_options(chosen)).is_equal(chosen)


func test_a_view_hides_hands_and_deck() -> void:
	var state := _start(3, 3)
	var view := _module.view_for(state, 1)
	for field: String in ["hands", "deck", "rng"]:
		assert_bool(view.has(field)).is_false()
	assert_bool(view["hand"] == state.hands[1]).is_true()
	assert_array(view["reveal"]).is_empty()


func test_a_saved_match_is_the_same() -> void:
	var bot := OneMediumBot.new()
	var state := _start(4, 7)
	for turn in 300:
		if state.is_over():
			break
		if state.is_round_over():
			state = _module.next_round(state) as OneState
		var data: Dictionary = bytes_to_var(var_to_bytes(state.to_data()))
		var copy := _module.load_state(data)
		for seat in 4:
			(
				assert_bool(
					(
						var_to_str(_module.view_for(copy, seat))
						== var_to_str(_module.view_for(state, seat))
					)
				)
				. is_true()
			)
		var legal := _module.legal_actions(state, state.turn)
		var action := bot.choose(_module.view_for(state, state.turn), legal, turn, 0)
		assert_bool(_module.is_legal(state, action)).is_true()
		state = _module.apply_action(state, action) as OneState


func _start(players: int, seed_value: int, rules: Dictionary = {}) -> OneState:
	return _module.create_match(MatchConfig.create(&"one", players, rules), seed_value) as OneState


func _ready_to_play(rules: Dictionary = {}) -> OneState:
	var state := _start(3, 1, rules)
	state.turn = 0
	state.direction = 1
	state.choosing = false
	state.pending = 0
	state.hue = OneDeck.Hue.RED
	state.discards = PackedInt32Array([CardCode.make(OneDeck.Hue.RED, 9)])
	state.hands[0] = PackedInt32Array(
		[
			CardCode.make(OneDeck.Hue.RED, 3),
			CardCode.make(OneDeck.Hue.BLUE, 5),
			CardCode.make(OneDeck.WILD_SUIT, OneDeck.WILD),
		]
	)
	return state


func _every_card(state: OneState) -> PackedInt32Array:
	var cards := state.deck + state.discards
	for hand in state.hands:
		cards.append_array(hand)
	return cards


func _sorted(cards: PackedInt32Array) -> PackedInt32Array:
	var sorted := cards.duplicate()
	sorted.sort()
	return sorted
