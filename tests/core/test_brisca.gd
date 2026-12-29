class_name TestBrisca
extends GdUnitTestSuite

const MATCHES := 500

var _module := BriscaModule.new()


func test_random_matches_keep_every_card_and_end() -> void:
	for players: int in _module.seat_options():
		for seed_value in range(1, MATCHES + 1):
			var rng := Rng.new(seed_value)
			var state := _create(players, seed_value)
			var moves := 0
			while not state.is_over():
				var legal := _module.legal_actions(state, (state as BriscaState).turn)
				state = _module.apply_action(state, legal[rng.below(legal.size())])
				moves += 1
			var seen := {}
			for trick in (state as BriscaState).tricks:
				for card: int in trick["cards"]:
					seen[card] = true
			var total := 39 if players == 3 else 40
			if moves != total or seen.size() != total:
				fail("%d players, seed %d" % [players, seed_value])
				return


func test_illegal_and_malformed_actions_are_refused() -> void:
	var state := _create(4, 7)
	var turn := (state as BriscaState).turn
	var good := _module.legal_actions(state, turn)[0]
	assert_bool(_module.is_legal(state, good)).is_true()
	var bad: Array[Dictionary] = [
		{},
		{"type": &"play"},
		{"type": &"play", "seat": turn, "card": "7"},
		{"type": &"play", "seat": turn, "card": 999},
		{"type": &"play", "seat": turn, "card": good["card"], "golpe": 1},
		{"type": &"pass", "seat": turn, "card": good["card"]},
		{"type": &"play", "seat": (turn + 1) % 4, "card": good["card"]},
	]
	for action in bad:
		assert_bool(_module.is_legal(state, action)).is_false()


func test_an_action_does_not_change_the_previous_state() -> void:
	var state := _create(4, 3)
	var before := var_to_str(state.to_data())
	_module.apply_action(state, _module.legal_actions(state, (state as BriscaState).turn)[0])
	assert_str(var_to_str(state.to_data())).is_equal(before)


func test_a_view_never_carries_hidden_cards() -> void:
	for seed_value in 40:
		var state := _create(3 + seed_value % 2, seed_value)
		var rng := Rng.new(seed_value)
		while not state.is_over():
			var brisca := state as BriscaState
			var hidden := {}
			for other in brisca.players:
				if other != 0:
					for card in brisca.hands[other]:
						hidden[card] = true
			hidden.erase(brisca.trump)
			for card in _cards_in(_module.view_for(state, 0)):
				if hidden.has(card):
					fail("seed %d shows card %d" % [seed_value, card])
					return
			var legal := _module.legal_actions(state, brisca.turn)
			state = _module.apply_action(state, legal[rng.below(legal.size())])


func test_a_view_does_not_change_when_only_hidden_cards_change() -> void:
	var first := _create(4, 11) as BriscaState
	var second := first.copy()
	var a := (first.turn + 1) % 4
	var b := (first.turn + 2) % 4
	second.hands[a] = first.hands[b]
	second.hands[b] = first.hands[a]
	assert_str(var_to_str(_module.view_for(second, first.turn))).is_equal(
		var_to_str(_module.view_for(first, first.turn))
	)


func test_saving_and_loading_gives_the_same_match() -> void:
	var state := _create(4, 21)
	for move in 23:
		state = _module.apply_action(
			state, _module.legal_actions(state, (state as BriscaState).turn)[0]
		)
		var bytes := var_to_bytes(state.to_data())
		var loaded := _module.load_state(bytes_to_var(bytes) as Dictionary)
		assert_str(var_to_str(loaded.to_data())).is_equal(var_to_str(state.to_data()))


func test_bots_only_pick_legal_actions() -> void:
	for level in GameModule.LEVELS:
		var bot := _module.create_bot(level)
		for seed_value in 3:
			var state := _create(3 + seed_value % 2, seed_value + 50)
			while not state.is_over():
				var turn := (state as BriscaState).turn
				var action := bot.choose(
					_module.view_for(state, turn), _module.legal_actions(state, turn), 5, 15
				)
				if not _module.is_legal(state, action):
					fail("%s, seed %d" % [level, seed_value])
					return
				state = _module.apply_action(state, action)


func _create(players: int, seed_value: int) -> GameState:
	return _module.create_match(MatchConfig.create(&"brisca", players), seed_value)


func _cards_in(view: Dictionary) -> PackedInt32Array:
	var cards := PackedInt32Array()
	cards.append_array(view["hand"] as PackedInt32Array)
	cards.append_array(view["current"] as PackedInt32Array)
	cards.append(view["trump"] as int)
	for trick: Dictionary in view["tricks"]:
		cards.append_array(trick["cards"] as PackedInt32Array)
	for canto: Dictionary in view["cantos"]:
		cards.append(canto["card"] as int)
	for action: Dictionary in view["legal"]:
		cards.append(action["card"] as int)
	return cards
