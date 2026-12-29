class_name TestTele
extends GdUnitTestSuite

const TURNS := 400

var _module := TeleModule.new()


func test_the_cards_are_always_there_with_random_moves() -> void:
	var expected := _sorted(FrenchDeck.double_deck())
	for players in _module.seat_options():
		for seed_value in 4:
			var rng := Rng.new(seed_value)
			var state := _start(players, seed_value)
			for turn in TURNS:
				if state.is_over():
					break
				if state.is_round_over():
					state = _module.next_round(state) as TeleState
				var options := _module.legal_actions(state, state.turn)
				state = _module.apply_action(state, options[rng.below(options.size())]) as TeleState
				assert_bool(_sorted(_every_card(state)) == expected).is_true()


func test_broken_actions_are_refused() -> void:
	var state := _start(4, 3)
	var turn := state.turn
	var mine := state.hands[turn][0]
	var broken: Array[Dictionary] = [
		{},
		{"seat": 9, "type": &"draw", "source": &"deck"},
		{"seat": "0", "type": &"draw", "source": &"deck"},
		{"seat": turn, "type": 4},
		{"seat": turn, "type": &"draw"},
		{"seat": turn, "type": &"draw", "source": 3},
		{"seat": turn, "type": &"draw", "source": &"mirror"},
		{"seat": turn, "type": &"draw", "source": &"discard"},
		{"seat": turn, "type": &"discard", "card": mine},
		{"seat": turn, "type": &"go_out", "cover": mine},
		{"seat": (turn + 1) % 4, "type": &"draw", "source": &"deck"},
	]
	for action in broken:
		assert_bool(_module.is_legal(state, action)).is_false()
	state = _module.apply_action(state, _draw(turn, &"deck")) as TeleState
	for action: Dictionary in [
		_draw(turn, &"deck"),
		{"seat": turn, "type": &"discard", "card": "x"},
		{"seat": turn, "type": &"discard", "card": state.hands[(turn + 1) % 4][0]},
		{"seat": turn, "type": &"go_out", "cover": mine},
	]:
		assert_bool(_module.is_legal(state, action)).is_false()
	assert_bool(_module.is_legal(state, _discard(turn, mine))).is_true()


func test_a_view_hides_hands_deck_and_drawn_cards() -> void:
	var state := _start(3, 3)
	var turn := state.turn
	state = _module.apply_action(state, _draw(turn, &"deck")) as TeleState
	var secret := state.hands[turn][-1]
	var view := _module.view_for(state, (turn + 1) % 3)
	for field: String in ["hands", "stock", "rng"]:
		assert_bool(view.has(field)).is_false()
	assert_int(view["moves"][-1]["card"]).is_equal(TeleState.NOBODY)
	assert_int(view["trump"]).is_not_equal(secret)
	assert_bool((view["hand"] as PackedInt32Array).has(secret)).is_false()
	assert_array(view["reveal"]).is_empty()


func test_only_the_first_draw_can_take_the_trump() -> void:
	var state := _start(3, 5)
	assert_bool(_module.is_legal(state, _draw(state.turn, &"trump"))).is_true()
	state = _module.apply_action(state, _draw(state.turn, &"deck")) as TeleState
	state = (
		_module.apply_action(state, _discard(state.turn, state.hands[state.turn][0])) as TeleState
	)
	assert_bool(_module.is_legal(state, _draw(state.turn, &"trump"))).is_false()


func test_the_mirror_is_offered_only_to_the_next_seat() -> void:
	var state := _start(3, 5)
	var mirror := TeleRules.mirror_of(state.trump)
	var seat := state.turn
	state.hands[seat] = PackedInt32Array([mirror]) + state.hands[seat].slice(1)
	state = _module.apply_action(state, _draw(seat, &"deck")) as TeleState
	state = _module.apply_action(state, _discard(seat, mirror)) as TeleState
	assert_int(state.mirror).is_equal(mirror)
	assert_bool(state.discards.has(mirror)).is_false()
	assert_bool(_module.is_legal(state, _draw(state.turn, &"mirror"))).is_true()
	state = _module.apply_action(state, _draw(state.turn, &"deck")) as TeleState
	state = (
		_module.apply_action(state, _discard(state.turn, state.hands[state.turn][0])) as TeleState
	)
	assert_bool(_module.is_legal(state, _draw(state.turn, &"mirror"))).is_false()


func test_a_saved_match_is_the_same() -> void:
	var bot := TeleMediumBot.new()
	var state := _start(3, 7)
	for turn in 160:
		if state.is_over():
			break
		if state.is_round_over():
			state = _module.next_round(state) as TeleState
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
		state = _module.apply_action(state, action) as TeleState


func test_every_bot_finishes_with_legal_moves() -> void:
	for level in GameModule.LEVELS:
		var bot := _module.create_bot(level)
		var state := _start(3, 2)
		while not state.is_over():
			if state.is_round_over():
				state = _module.next_round(state) as TeleState
			var legal := _module.legal_actions(state, state.turn)
			var action := bot.choose(_module.view_for(state, state.turn), legal, state.draws, 0)
			assert_bool(_module.is_legal(state, action)).is_true()
			state = _module.apply_action(state, action) as TeleState


func test_the_sets_shown_are_valid_and_use_every_card() -> void:
	var solver := TeleSolver.new()
	var trump := CardCode.make(FrenchDeck.Suit.SPADES, 3)
	var wild := CardCode.make(FrenchDeck.Suit.CLUBS, 4)
	var hand := PackedInt32Array([wild])
	for rank: int in [12, 13, 1, 2, 4]:
		hand.append(CardCode.make(FrenchDeck.Suit.HEARTS, rank))
	for suit in 3:
		hand.append(CardCode.make(suit, 9))
		hand.append(CardCode.make(suit, 7))
	assert_int(solver.distance(hand, trump)).is_equal(0)
	var split := solver.partition(hand, trump, true)
	assert_int(split["points"]).is_equal(2)
	assert_int((split["loose"] as PackedInt32Array).size()).is_equal(0)
	var expected := PackedInt32Array()
	for rank: int in [12, 13, 1, 2]:
		expected.append(CardCode.make(FrenchDeck.Suit.HEARTS, rank))
	expected.append(wild)
	expected.append(CardCode.make(FrenchDeck.Suit.HEARTS, 4))
	assert_array(split["melds"]).contains([expected])


func test_the_rules_work_on_many_threads_at_once() -> void:
	var finals: Array[String] = []
	finals.resize(16)
	var group := WorkerThreadPool.add_group_task(_play_into.bind(finals), finals.size(), 8)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for index in finals.size():
		assert_str(finals[index]).is_equal(finals[index % 2])


func _play_into(index: int, finals: Array[String]) -> void:
	var rng := Rng.new(index % 2)
	var state := _start(4, index % 2)
	for turn in 200:
		if state.is_over():
			break
		if state.is_round_over():
			state = _module.next_round(state) as TeleState
		var options := _module.legal_actions(state, state.turn)
		state = _module.apply_action(state, options[rng.below(options.size())]) as TeleState
	finals[index] = var_to_str(state.to_data())


func _draw(seat: int, source: StringName) -> Dictionary:
	return {"seat": seat, "type": &"draw", "source": source}


func _discard(seat: int, card: int) -> Dictionary:
	return {"seat": seat, "type": &"discard", "card": card}


func _start(players: int, seed_value: int) -> TeleState:
	return _module.create_match(MatchConfig.create(&"tele", players), seed_value) as TeleState


func _every_card(state: TeleState) -> PackedInt32Array:
	var all := state.stock + state.discards
	for hand in state.hands:
		all += hand
	if state.trump_on_table:
		all.append(state.trump)
	for card: int in [state.mirror, state.cover]:
		if card != TeleState.NOBODY:
			all.append(card)
	return all


func _sorted(cards: PackedInt32Array) -> PackedInt32Array:
	var sorted := cards.duplicate()
	sorted.sort()
	return sorted
