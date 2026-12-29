class_name TestCarioca
extends GdUnitTestSuite

const TURNS := 500

var _module := CariocaModule.new()


func test_the_cards_are_always_there_with_random_moves() -> void:
	var expected := _sorted(FrenchDeck.with_jokers())
	assert_int(expected.size()).is_equal(108)
	for players in _module.seat_options():
		for seed_value in 5:
			var rng := Rng.new(seed_value)
			var state := _start(players, seed_value)
			for turn in TURNS:
				if state.is_over():
					break
				if state.is_round_over():
					state = _module.next_round(state) as CariocaState
				var options := _module.legal_actions(state, state.turn)
				var action := options[rng.below(options.size())]
				assert_bool(_module.is_legal(state, action)).is_true()
				state = _module.apply_action(state, action) as CariocaState
				assert_bool(_sorted(_every_card(state)) == expected).is_true()


func test_broken_actions_are_refused() -> void:
	var state := _with_contract()
	var turn := state.turn
	var good := {"kind": 0, "cards": _trio(1)}
	var broken: Array[Dictionary] = [
		{},
		{"seat": 9, "type": &"discard", "card": state.hands[turn][0]},
		{"seat": turn, "type": 4},
		{"seat": turn, "type": &"draw", "source": &"deck"},
		{"seat": turn, "type": &"discard", "card": "x"},
		{"seat": turn, "type": &"discard", "card": 127},
		{"seat": turn, "type": &"lay_down"},
		{"seat": turn, "type": &"lay_down", "melds": 3},
		{"seat": turn, "type": &"lay_down", "melds": [good]},
		{"seat": turn, "type": &"lay_down", "melds": [good, good]},
		{"seat": turn, "type": &"lay_down", "melds": [good, 7]},
		{"seat": turn, "type": &"lay_down", "melds": [good, {"kind": 5, "cards": _trio(2)}]},
		{"seat": turn, "type": &"lay_down", "melds": [good, {"kind": 1, "cards": _trio(2)}]},
		{"seat": turn, "type": &"lay_down", "melds": [good, {"kind": 0, "cards": [1, 2, 3]}]},
		{"seat": turn, "type": &"add", "card": state.hands[turn][0], "meld": 0, "end": 1},
	]
	for action in broken:
		assert_bool(_module.is_legal(state, action)).is_false()
	var plans := [good, {"kind": 0, "cards": _trio(2)}]
	var lay := {"seat": turn, "type": &"lay_down", "melds": plans}
	assert_bool(_module.is_legal(state, lay)).is_true()
	state.turns[turn] = 0
	assert_bool(_module.is_legal(state, lay)).is_false()


func test_adding_waits_for_the_next_turn_and_checks_the_set() -> void:
	var state := _with_contract()
	var seat := state.turn
	var fourth := CardCode.make(3, 1)
	var plans := [{"kind": 0, "cards": _trio(1)}, {"kind": 0, "cards": _trio(2)}]
	var lay := {"seat": seat, "type": &"lay_down", "melds": plans}
	state = _module.apply_action(state, lay) as CariocaState
	var add := {"seat": seat, "type": &"add", "card": fourth, "meld": 0, "end": 1}
	assert_bool(_module.is_legal(state, add)).is_false()
	state.laid_now = false
	assert_bool(_module.is_legal(state, add)).is_true()
	for change: Dictionary in [
		{"meld": 1}, {"meld": 2}, {"meld": -1}, {"meld": "0"}, {"end": 0}, {"end": 4}, {"card": 0}
	]:
		assert_bool(_module.is_legal(state, change.merged(add))).is_false()


func test_a_view_hides_hands_deck_and_drawn_cards() -> void:
	var state := _start(3, 3)
	var turn := state.turn
	var draw := {"seat": turn, "type": &"draw", "source": &"deck"}
	state = _module.apply_action(state, draw) as CariocaState
	var secret := state.hands[turn][-1]
	var view := _module.view_for(state, (turn + 1) % 3)
	for field: String in ["hands", "stock", "rng"]:
		assert_bool(view.has(field)).is_false()
	assert_int(view["moves"][-1]["card"]).is_equal(CariocaState.NOBODY)
	assert_bool((view["hand"] as PackedInt32Array).has(secret)).is_false()
	assert_array(view["reveal"]).is_empty()


func test_a_saved_match_is_the_same() -> void:
	var bot := CariocaMediumBot.new()
	var state := _start(3, 7)
	for turn in 300:
		if state.is_round_over():
			state = _module.next_round(state) as CariocaState
		var data: Dictionary = bytes_to_var(var_to_bytes(state.to_data()))
		var copy := _module.load_state(data)
		for seat in 3:
			var same := (
				var_to_str(_module.view_for(copy, seat))
				== var_to_str(_module.view_for(state, seat))
			)
			assert_bool(same).is_true()
		var legal := _module.legal_actions(state, state.turn)
		var action := bot.choose(_module.view_for(state, state.turn), legal, turn, 0)
		state = _module.apply_action(state, action) as CariocaState


func test_every_bot_finishes_the_ten_rounds() -> void:
	for level in GameModule.LEVELS:
		var bot := _module.create_bot(level)
		var state := _start(3, 2)
		var turn := 0
		while not state.is_over():
			turn += 1
			if state.is_round_over():
				state = _module.next_round(state) as CariocaState
			var legal := _module.legal_actions(state, state.turn)
			var action := bot.choose(_module.view_for(state, state.turn), legal, turn, 0)
			assert_bool(_module.is_legal(state, action)).is_true()
			state = _module.apply_action(state, action) as CariocaState
		assert_int(state.results.size()).is_equal(10)


func test_threads_and_one_run_pick_the_same_move() -> void:
	var rng := Rng.new(5)
	var state := _start(3, 5)
	for turn in 60:
		var view := _module.view_for(state, state.turn)
		var legal := _module.legal_actions(state, state.turn)
		var seed_value := rng.below(9999)
		var whole := CariocaHardBot.new().job(view, legal, seed_value)
		var first := CariocaHardBot.new().job(view, legal, seed_value)
		var parts: Array[SearchJob] = [first, first.fork(), first.fork()]
		var action := (whole as CariocaBrain).pick()
		if whole.actions.size() > 1:
			for index in 3:
				parts[index].run(index, 3)
			assert_dict(SearchJob.best_action(parts)).is_equal(action)
		state = _module.apply_action(state, action) as CariocaState
		if state.is_round_over():
			state = _module.next_round(state) as CariocaState


func test_the_lowest_total_wins() -> void:
	var state := _start(3, 1)
	state.results = [{"out": 1, "points": PackedInt32Array([40, 0, 12])}]
	var score := _module.score(state)
	assert_array(Array(score["winners"] as PackedInt32Array)).is_equal([1])
	assert_int(Standing.place(score, 1)).is_equal(1)
	assert_int(Standing.place(score, 2)).is_equal(2)
	assert_int(Standing.place(score, 0)).is_equal(3)


func _with_contract() -> CariocaState:
	var state := _start(3, 4)
	var seat := state.turn
	var hand := _trio(1) + _trio(2)
	hand.append(CardCode.make(3, 1))
	for rank in range(6, 12):
		hand.append(CardCode.make(rank % 4, rank, 1))
	state.hands[seat] = hand
	state.drawn = true
	state.turns[seat] = 1
	return state


func _trio(rank: int) -> PackedInt32Array:
	return [CardCode.make(0, rank), CardCode.make(1, rank), CardCode.make(2, rank)]


func _start(players: int, seed_value: int) -> CariocaState:
	var config := MatchConfig.create(&"carioca", players)
	return _module.create_match(config, seed_value) as CariocaState


func _every_card(state: CariocaState) -> PackedInt32Array:
	var all := state.stock + state.discards
	for hand in state.hands:
		all += hand
	for meld in state.melds:
		all += meld["cards"] as PackedInt32Array
	return all


func _sorted(cards: PackedInt32Array) -> PackedInt32Array:
	var sorted := cards.duplicate()
	sorted.sort()
	return sorted
