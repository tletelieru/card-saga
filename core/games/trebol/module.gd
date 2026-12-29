class_name TrebolModule
extends GameModule


func id() -> StringName:
	return &"trebol"


func seat_options() -> PackedInt32Array:
	return [3, 4]


func create_match(config: MatchConfig, seed_value: int) -> GameState:
	var rng := Rng.new(seed_value)
	var state := TrebolState.new()
	state.players = config.players
	state.dealer = rng.below(config.players)
	_deal(state, rng)
	return state


func next_round(state: GameState) -> GameState:
	assert(state.is_round_over())
	var next := (state as TrebolState).copy()
	next.dealer = (next.dealer + 1) % next.players
	next.round_index += 1
	_deal(next, Rng.new(next.rng))
	return next


func load_state(data: Dictionary) -> GameState:
	return TrebolState.from_data(data)


func acting_seats(state: GameState) -> PackedInt32Array:
	var trebol := state as TrebolState
	return [trebol.turn] if trebol.status == TrebolRules.PLAYING else []


func legal_actions(state: GameState, seat: int) -> Array[Dictionary]:
	var trebol := state as TrebolState
	var actions: Array[Dictionary] = []
	if trebol.status != TrebolRules.PLAYING or trebol.turn != seat:
		return actions
	var hand := FrenchDeck.indexes_of(trebol.hands[seat])
	var cards := PackedInt32Array()
	if trebol.is_domino():
		cards = trebol.board.playable(hand)
	else:
		cards = TrebolRules.playable(hand, FrenchDeck.indexes_of(trebol.current))
	for index in cards:
		actions.append({"type": &"play", "seat": seat, "card": FrenchDeck.card_at(index)})
	if actions.is_empty():
		actions.append({"type": &"pass", "seat": seat})
	return actions


func is_legal(state: GameState, action: Dictionary) -> bool:
	var seat: Variant = action.get("seat")
	var kind: Variant = action.get("type")
	if not seat is int or not (kind is StringName or kind is String):
		return false
	var card: Variant = action.get("card")
	for option in legal_actions(state, seat as int):
		if option["type"] != kind:
			continue
		if kind == &"pass" or (card is int and card == option["card"]):
			return true
	return false


func apply_action(state: GameState, action: Dictionary) -> GameState:
	assert(is_legal(state, action))
	var next := (state as TrebolState).copy()
	var seat: int = action["seat"]
	if action["type"] == &"pass":
		next.moves.append({"seat": seat, "card": TrebolState.PASS})
		next.turn = (seat + 1) % next.players
		return next
	var card: int = action["card"]
	var hand := next.hands[seat].duplicate()
	hand.remove_at(hand.find(card))
	next.hands[seat] = hand
	next.turn = (seat + 1) % next.players
	if next.is_domino():
		next.board.place(FrenchDeck.index_of(card))
		next.moves.append({"seat": seat, "card": card})
		if hand.is_empty():
			_finish_round(next)
		return next
	next.current = next.current.duplicate()
	next.current.append(card)
	if next.current.size() < next.players:
		return next
	var best := TrebolRules.best_of(FrenchDeck.indexes_of(next.current))
	var winner := (next.leader + best) % next.players
	next.tricks.append({"leader": next.leader, "cards": next.current, "winner": winner})
	next.current = PackedInt32Array()
	next.turn = winner
	next.leader = winner
	if next.hands[winner].is_empty():
		_finish_round(next)
	return next


func view_for(state: GameState, seat: int) -> Dictionary:
	var trebol := state as TrebolState
	var counts := PackedInt32Array()
	for hand in trebol.hands:
		counts.append(hand.size())
	return {
		"game": id(),
		"seat": seat,
		"players": trebol.players,
		"dealer": trebol.dealer,
		"leader": trebol.leader,
		"turn": trebol.turn,
		"over": trebol.is_over(),
		"round": trebol.round_index + 1,
		"round_over": trebol.is_round_over(),
		"hand": trebol.hands[seat],
		"hand_counts": counts,
		"current": trebol.current,
		"tricks": trebol.tricks.duplicate(true),
		"board": trebol.board.ends(),
		"moves": trebol.moves.duplicate(true),
		"live": TrebolScoring.round_points(trebol),
		"results": trebol.results.duplicate(),
		"score": score(state),
		"legal": legal_actions(state, seat),
	}


func score(state: GameState) -> Dictionary:
	var trebol := state as TrebolState
	return TrebolScoring.match_score(trebol.results, trebol.players)


func progress(view: Dictionary) -> Dictionary:
	return {"round": view["round"]}


func create_bot(level: StringName) -> Bot:
	match level:
		&"easy":
			return TrebolEasyBot.new()
		&"medium":
			return TrebolMediumBot.new()
	return TrebolHardBot.new()


func _deal(state: TrebolState, rng: Rng) -> void:
	var deck := FrenchDeck.cards_at(rng.shuffle(TrebolRules.deck(state.players)))
	state.rng = rng.state
	state.status = TrebolRules.PLAYING
	state.leader = (state.dealer + 1) % state.players
	state.turn = state.leader
	state.current = PackedInt32Array()
	state.tricks = []
	state.moves = []
	state.board = TrebolDomino.create(state.players)
	state.hands = []
	for seat in state.players:
		state.hands.append(PackedInt32Array())
	var dealt := 0
	for packet in TrebolRules.packets(state.players):
		for offset in state.players:
			var seat := (state.leader + offset) % state.players
			state.hands[seat].append_array(deck.slice(dealt, dealt + packet))
			dealt += packet


func _finish_round(state: TrebolState) -> void:
	state.results.append(TrebolScoring.round_points(state))
	state.status = TrebolRules.MATCH_OVER if state.is_domino() else TrebolRules.ROUND_OVER
