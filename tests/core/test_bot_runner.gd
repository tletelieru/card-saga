class_name TestBotRunner
extends GdUnitTestSuite

var _module := BriscaModule.new()


func test_threads_and_slices_pick_the_same_move() -> void:
	var problems: Array[String] = []
	for seed_value in 4:
		var state := _advance(
			_module.create_match(MatchConfig.create(&"brisca", 4), seed_value), 12
		)
		var turn := (state as BriscaState).turn
		var picks: Array[String] = []
		for threads: bool in [true, false]:
			var runner := BotRunner.new()
			runner.use_threads = threads
			runner.start(
				BriscaHardBot.new(),
				_module.view_for(state, turn),
				_module.legal_actions(state, turn),
				seed_value,
				60000
			)
			while not runner.poll():
				OS.delay_usec(200)
			picks.append(str(runner.take()))
		var alone := BriscaHardBot.new().choose(
			_module.view_for(state, turn), _module.legal_actions(state, turn), seed_value, 0
		)
		if picks[0] != picks[1] or picks[0] != str(alone):
			problems.append("seed %d: %s / %s / %s" % [seed_value, picks[0], picks[1], alone])
	assert_array(problems).is_empty()


func test_cancel_stops_a_search_without_an_answer() -> void:
	var state := _module.create_match(MatchConfig.create(&"brisca", 4), 9)
	var turn := (state as BriscaState).turn
	var runner := BotRunner.new()
	runner.start(
		BriscaHardBot.new(),
		_module.view_for(state, turn),
		_module.legal_actions(state, turn),
		1,
		60000
	)
	runner.cancel()
	assert_bool(runner.poll()).is_false()
	assert_dict(runner.take()).is_empty()


func test_a_short_budget_still_answers() -> void:
	var state := _advance(_module.create_match(MatchConfig.create(&"brisca", 4), 2), 30)
	var turn := (state as BriscaState).turn
	var action := BriscaHardBot.new().choose(
		_module.view_for(state, turn), _module.legal_actions(state, turn), 1, 1
	)
	assert_bool(_module.is_legal(state, action)).is_true()


func _advance(state: GameState, moves: int) -> GameState:
	for move in moves:
		state = _module.apply_action(
			state, _module.legal_actions(state, (state as BriscaState).turn)[0]
		)
	return state
