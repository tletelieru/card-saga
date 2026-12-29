extends SceneTree

const LADDER: Array[Array] = [[&"easy", &"random"], [&"medium", &"easy"], [&"hard", &"medium"]]


func _initialize() -> void:
	var options := {"game": "brisca", "matches": "60", "players": "", "seed": "1"}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		options[parts[0]] = parts[1]
	var module := GameRegistry.module(StringName(options["game"] as String))
	var counts := module.seat_options()
	if options["players"] != "":
		counts = [int(options["players"] as String)]
	var pairs := LADDER
	if options.has("hero"):
		pairs = [[StringName(options["hero"] as String), StringName(options["field"] as String)]]
	print("| Bot | Against | Players | Matches | Wins | Even odds | Margin | ms/move |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for players in counts:
		for pair in pairs:
			_compare(module, pair[0] as StringName, pair[1] as StringName, players, options)
	quit()


func _compare(
	module: GameModule, hero: StringName, field: StringName, players: int, options: Dictionary
) -> void:
	var matches := int(options["matches"] as String)
	var first_seed := int(options["seed"] as String)
	var results: Array[PackedFloat64Array] = []
	results.resize(matches)
	var group := WorkerThreadPool.add_group_task(
		_play.bind(module, hero, field, players, first_seed, results), matches, _threads()
	)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var wins := 0.0
	var margin := 0.0
	var usec := 0.0
	var moves := 0.0
	for result in results:
		wins += result[0]
		margin += result[1]
		usec += result[2]
		moves += result[3]
	var rate := wins / matches
	var error := 1.96 * sqrt(rate * (1.0 - rate) / matches)
	print(
		(
			"| %s | %s | %d | %d | %.1f%% ±%.1f | %.1f%% | %.1f | %.1f |"
			% [
				hero,
				field,
				players,
				matches,
				rate * 100.0,
				error * 100.0,
				100.0 / players,
				margin / matches,
				usec / moves / 1000.0
			]
		)
	)


func _play(
	index: int,
	module: GameModule,
	hero: StringName,
	field: StringName,
	players: int,
	first_seed: int,
	results: Array[PackedFloat64Array]
) -> void:
	var hero_seat := index % players
	var seed_value := first_seed + index / players
	var state := module.create_match(MatchConfig.create(module.id(), players), seed_value)
	var bots: Array[Bot] = [_bot(module, hero), _bot(module, field)]
	var rng := Rng.new(hash([seed_value, index]))
	var usec := 0
	var moves := 0
	while not state.is_over():
		var seat := module.acting_seats(state)[0]
		var bot := bots[0 if seat == hero_seat else 1]
		var legal := module.legal_actions(state, seat)
		var action := legal[rng.below(legal.size())]
		if bot != null:
			var started := Time.get_ticks_usec()
			action = bot.choose(module.view_for(state, seat), legal, rng.below(Rng.MASK), 0)
			if seat == hero_seat:
				usec += Time.get_ticks_usec() - started
				moves += 1
		state = module.apply_action(state, action)
	var total := module.score(state)
	var points: PackedInt32Array = total["points"]
	var winners: PackedInt32Array = total["winners"]
	var rivals := 0.0
	for seat in players:
		if seat != hero_seat:
			rivals += points[seat]
	var won := 1.0 / winners.size() if winners.has(hero_seat) else 0.0
	results[index] = [won, points[hero_seat] - rivals / (players - 1), usec, maxi(moves, 1)]


func _bot(module: GameModule, level: StringName) -> Bot:
	if level == &"random":
		return null
	if level == &"hard9":
		var bot := BriscaHardBot.new()
		bot.exact_cards = 9
		return bot
	return module.create_bot(level)


func _threads() -> int:
	return maxi(OS.get_processor_count() / 2, 1)
