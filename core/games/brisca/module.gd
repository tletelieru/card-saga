class_name BriscaModule
extends GameModule


func id() -> StringName:
	return &"brisca"


func seat_options() -> PackedInt32Array:
	return [3, 4]


func create_match(config: MatchConfig, seed_value: int) -> GameState:
	var rng := Rng.new(seed_value)
	var state := BriscaState.new()
	var players := config.players
	state.players = players
	state.dealer = rng.below(players)
	state.leader = (state.dealer + 1) % players
	state.turn = state.leader
	var deck := rng.shuffle(BriscaRules.deck(players))
	for seat in players:
		state.hands.append(PackedInt32Array())
	var dealt := 0
	for packet in BriscaRules.packets(players):
		for offset in players:
			for count in packet:
				var card := BriscaRules.to_card(deck[dealt])
				state.hands[(state.leader + offset) % players].append(card)
				dealt += 1
	state.trump = BriscaRules.to_card(deck[-1])
	return state


func load_state(data: Dictionary) -> GameState:
	return BriscaState.from_data(data)


func acting_seats(state: GameState) -> PackedInt32Array:
	var brisca := state as BriscaState
	return [] if brisca.over else [brisca.turn]


func legal_actions(state: GameState, seat: int) -> Array[Dictionary]:
	var brisca := state as BriscaState
	var actions: Array[Dictionary] = []
	if brisca.over or brisca.turn != seat:
		return actions
	var hand := BriscaRules.to_indexes(brisca.hands[seat])
	var current := BriscaRules.to_indexes(brisca.current)
	for index in BriscaRules.playable(hand, current, CardCode.suit(brisca.trump)):
		var card := BriscaRules.to_card(index)
		actions.append({"type": &"play", "seat": seat, "card": card, "golpe": false})
		if BriscaRules.can_golpe(hand, index):
			actions.append({"type": &"play", "seat": seat, "card": card, "golpe": true})
	return actions


func is_legal(state: GameState, action: Dictionary) -> bool:
	var seat: Variant = action.get("seat")
	var card: Variant = action.get("card")
	var golpe: Variant = action.get("golpe", false)
	if action.get("type") != &"play" or not (seat is int and card is int and golpe is bool):
		return false
	for option in legal_actions(state, seat as int):
		if option["card"] == card and option["golpe"] == golpe:
			return true
	return false


func apply_action(state: GameState, action: Dictionary) -> GameState:
	assert(is_legal(state, action))
	var next := (state as BriscaState).copy()
	var seat: int = action["seat"]
	var card: int = action["card"]
	var trump := CardCode.suit(next.trump)
	if action.get("golpe", false):
		(
			next
			. cantos
			. append(
				{
					"seat": seat,
					"suit": CardCode.suit(card),
					"points": BriscaRules.canto(BriscaRules.to_index(card), trump),
					"trick": next.tricks.size(),
					"card": card,
				}
			)
		)
	var hand := next.hands[seat].duplicate()
	hand.remove_at(hand.find(card))
	next.hands[seat] = hand
	next.current = next.current.duplicate()
	next.current.append(card)
	if next.current.size() < next.players:
		next.turn = (seat + 1) % next.players
		return next
	var best := BriscaRules.best_of(BriscaRules.to_indexes(next.current), trump)
	var winner := (next.leader + best) % next.players
	next.tricks.append({"leader": next.leader, "cards": next.current, "winner": winner})
	next.current = PackedInt32Array()
	next.turn = winner
	next.leader = winner
	next.over = next.hands.all(func(held: PackedInt32Array) -> bool: return held.is_empty())
	return next


func view_for(state: GameState, seat: int) -> Dictionary:
	var brisca := state as BriscaState
	var counts := PackedInt32Array()
	for hand in brisca.hands:
		counts.append(hand.size())
	return {
		"game": id(),
		"seat": seat,
		"players": brisca.players,
		"dealer": brisca.dealer,
		"turn": brisca.turn,
		"leader": brisca.leader,
		"over": brisca.over,
		"hand": brisca.hands[seat],
		"hand_counts": counts,
		"trump": brisca.trump,
		"current": brisca.current,
		"tricks": brisca.tricks.duplicate(true),
		"cantos": brisca.cantos.duplicate(true),
		"score": score(state),
		"legal": legal_actions(state, seat),
	}


func score(state: GameState) -> Dictionary:
	var brisca := state as BriscaState
	return BriscaScoring.tally(brisca.tricks, brisca.players, brisca.cantos, brisca.over)


func progress(view: Dictionary) -> Dictionary:
	var done := (view["tricks"] as Array).size()
	var left := (view["hand"] as PackedInt32Array).size()
	return {"trick": mini(done + 1, done + left)}


func create_bot(level: StringName) -> Bot:
	match level:
		&"easy":
			return BriscaEasyBot.new()
		&"medium":
			return BriscaMediumBot.new()
	return BriscaHardBot.new()
