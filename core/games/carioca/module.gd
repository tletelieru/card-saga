class_name CariocaModule
extends GameModule

const DECK := &"deck"
const DISCARD := &"discard"


func id() -> StringName:
	return &"carioca"


func seat_options() -> PackedInt32Array:
	return [2, 3, 4, 5]


func create_match(config: MatchConfig, seed_value: int) -> GameState:
	var rng := Rng.new(seed_value)
	var state := CariocaState.new()
	state.players = config.players
	_deal(state, rng.below(config.players), rng)
	return state


func next_round(state: GameState) -> GameState:
	assert(state.is_round_over())
	var next := (state as CariocaState).copy()
	next.round_index += 1
	_deal(next, (next.dealer + 1) % next.players, Rng.new(next.rng))
	return next


func load_state(data: Dictionary) -> GameState:
	return CariocaState.from_data(data)


func acting_seats(state: GameState) -> PackedInt32Array:
	var carioca := state as CariocaState
	return [carioca.turn] if carioca.status == CariocaRules.PLAYING else []


func legal_actions(state: GameState, seat: int) -> Array[Dictionary]:
	var carioca := state as CariocaState
	var actions: Array[Dictionary] = []
	if carioca.status != CariocaRules.PLAYING or carioca.turn != seat:
		return actions
	if not carioca.drawn:
		for source: StringName in [DECK, DISCARD]:
			if _can_draw(carioca, source):
				actions.append({"type": &"draw", "seat": seat, "source": source})
		return actions
	var hand := carioca.hands[seat]
	if _can_lay_down(carioca, seat):
		for plans in CariocaFinder.find(hand, carioca.contract()):
			actions.append({"type": &"lay_down", "seat": seat, "melds": plans})
	if _can_add(carioca, seat):
		for option in CariocaMelds.add_options(hand, carioca.melds):
			option.merge({"type": &"add", "seat": seat})
			actions.append(option)
	for card in hand:
		if _can_discard(carioca, hand, card):
			actions.append({"type": &"discard", "seat": seat, "card": card})
	return actions


func is_legal(state: GameState, action: Dictionary) -> bool:
	var carioca := state as CariocaState
	var seat: Variant = action.get("seat")
	var kind: Variant = action.get("type")
	if not seat is int or not (kind is StringName or kind is String):
		return false
	if carioca.status != CariocaRules.PLAYING or carioca.turn != seat:
		return false
	if kind == &"draw":
		var source: Variant = action.get("source")
		var named := source is StringName or source is String
		return not carioca.drawn and named and _can_draw(carioca, StringName(str(source)))
	return carioca.drawn and _is_play(carioca, StringName(str(kind)), action)


func apply_action(state: GameState, action: Dictionary) -> GameState:
	assert(is_legal(state, action))
	var next := (state as CariocaState).copy()
	var seat: int = action["seat"]
	match StringName(str(action["type"])):
		&"draw":
			_draw(next, seat, StringName(str(action["source"])))
		&"lay_down":
			_lay_down(next, seat, action["melds"] as Array)
		&"add":
			_add(next, seat, action)
		&"discard":
			_discard(next, seat, action["card"] as int)
	return next


func view_for(state: GameState, seat: int) -> Dictionary:
	var carioca := state as CariocaState
	var counts := PackedInt32Array()
	for hand in carioca.hands:
		counts.append(hand.size())
	var ended := carioca.status != CariocaRules.PLAYING
	return {
		"game": id(),
		"seat": seat,
		"players": carioca.players,
		"dealer": carioca.dealer,
		"leader": (carioca.dealer + 1) % carioca.players,
		"turn": carioca.turn,
		"over": carioca.is_over(),
		"round": carioca.round_index + 1,
		"round_over": carioca.is_round_over(),
		"drawn": carioca.drawn,
		"hand": carioca.hands[seat],
		"hand_counts": counts,
		"deck_count": carioca.stock.size(),
		"discards": carioca.discards,
		"melds": carioca.melds.duplicate(true),
		"laid": carioca.laid.duplicate(),
		"laid_now": carioca.laid_now,
		"taken": carioca.taken,
		"draws": carioca.draws.duplicate(),
		"turns": carioca.turns.duplicate(),
		"pickups": carioca.pickups.duplicate(),
		"moves": carioca.moves.duplicate(true),
		"move_count": carioca.move_count,
		"reveal": carioca.hands.duplicate() if ended else [],
		"results": carioca.results.duplicate(true),
		"score": score(state),
		"legal": legal_actions(state, seat),
	}


func score(state: GameState) -> Dictionary:
	return CariocaScoring.match_score(state as CariocaState)


func progress(view: Dictionary) -> Dictionary:
	return {"round": view["round"]}


func create_bot(level: StringName) -> Bot:
	match level:
		&"easy":
			return CariocaEasyBot.new()
		&"medium":
			return CariocaMediumBot.new()
	return CariocaHardBot.new()


func _can_draw(state: CariocaState, source: StringName) -> bool:
	var drawn := 0
	for count in state.draws:
		drawn += count
	if drawn >= CariocaRules.MOST_DRAWS:
		return false
	match source:
		DECK:
			return not state.stock.is_empty() or state.discards.size() > 1
		DISCARD:
			return not state.discards.is_empty()
	return false


func _can_lay_down(state: CariocaState, seat: int) -> bool:
	return state.laid[seat] == 0 and state.turns[seat] > 0


func _can_add(state: CariocaState, seat: int) -> bool:
	return state.laid[seat] == 1 and not state.laid_now


func _is_addition(state: CariocaState, action: Dictionary) -> bool:
	var index: Variant = action.get("meld")
	var end: Variant = action.get("end")
	if not index is int or not end is int or not _can_add(state, state.turn):
		return false
	if index < 0 or index >= state.melds.size():
		return false
	var meld := state.melds[index as int]
	if not CariocaMelds.ends_of(meld).has(end as int):
		return false
	return not CariocaMelds.extended(meld, action["card"] as int, end as int).is_empty()


func _can_discard(state: CariocaState, hand: PackedInt32Array, card: int) -> bool:
	return card != state.taken or hand.size() == 1


func _deal(state: CariocaState, dealer: int, rng: Rng) -> void:
	var players := state.players
	var deck := rng.shuffle(FrenchDeck.with_jokers())
	var first := (dealer + 1) % players
	state.rng = rng.state
	state.dealer = dealer
	state.status = CariocaRules.PLAYING
	state.turn = first
	state.drawn = false
	state.hands = _empty(players)
	for index in CariocaRules.HAND_SIZE * players:
		state.hands[(first + index) % players].append(deck[-1 - index])
	deck.resize(deck.size() - CariocaRules.HAND_SIZE * players)
	state.discards = deck.slice(-1)
	state.stock = deck.slice(0, -1)
	state.melds = []
	state.laid = _zeros(players)
	state.laid_now = false
	state.taken = CariocaState.NOBODY
	state.draws = _zeros(players)
	state.turns = _zeros(players)
	state.pickups = _empty(players)
	state.moves = []
	state.move_count = 0


static func _empty(players: int) -> Array[PackedInt32Array]:
	var lists: Array[PackedInt32Array] = []
	for seat in players:
		lists.append(PackedInt32Array())
	return lists


static func _zeros(players: int) -> PackedInt32Array:
	var zeros := PackedInt32Array()
	zeros.resize(players)
	return zeros


func _draw(state: CariocaState, seat: int, source: StringName) -> void:
	var shown := CariocaState.NOBODY
	if source == DISCARD:
		shown = state.discards[-1]
		state.discards = state.discards.slice(0, -1)
		state.give(seat, shown)
		state.pickups[seat] = state.pickups[seat].duplicate()
		state.pickups[seat].append(shown)
	else:
		if state.stock.is_empty():
			var rng := Rng.new(state.rng)
			state.stock = rng.shuffle(state.discards.slice(0, -1))
			state.rng = rng.state
			state.discards = state.discards.slice(-1)
			state.note({"type": &"reshuffle", "seat": seat})
		state.give(seat, state.stock[-1])
		state.stock = state.stock.slice(0, -1)
	state.drawn = true
	state.taken = shown
	state.draws[seat] += 1
	state.note({"type": &"draw", "seat": seat, "source": source, "card": shown})


func _lay_down(state: CariocaState, seat: int, plans: Array) -> void:
	var contract := state.contract()
	var gone := PackedInt32Array()
	for plan: Dictionary in plans:
		var cards: PackedInt32Array = plan["cards"]
		var kind: int = plan["kind"]
		gone.append_array(cards)
		(
			state
			. melds
			. append(
				{
					"kind": kind,
					"cards": cards,
					"start": CariocaMelds.start_of(kind, cards, contract),
					"mixed": contract.mixed,
					"seat": seat,
				}
			)
		)
	state.remove(seat, gone)
	state.laid[seat] = 1
	state.laid_now = true
	state.note({"type": &"lay_down", "seat": seat, "cards": gone})
	_settle(state, seat)


func _add(state: CariocaState, seat: int, action: Dictionary) -> void:
	var card: int = action["card"]
	var index: int = action["meld"]
	state.melds[index] = CariocaMelds.extended(state.melds[index], card, action["end"] as int)
	state.remove(seat, [card])
	state.note({"type": &"add", "seat": seat, "card": card, "meld": index})
	_settle(state, seat)


func _discard(state: CariocaState, seat: int, card: int) -> void:
	state.remove(seat, [card])
	state.discards = state.discards.duplicate()
	state.discards.append(card)
	state.turns[seat] += 1
	state.note({"type": &"discard", "seat": seat, "card": card})
	if state.hands[seat].is_empty():
		_finish(state, seat)
		return
	state.turn = (seat + 1) % state.players
	state.drawn = false
	state.taken = CariocaState.NOBODY
	state.laid_now = false
	if not _can_draw(state, DECK) and not _can_draw(state, DISCARD):
		_finish(state, CariocaState.NOBODY)


func _settle(state: CariocaState, seat: int) -> void:
	if state.hands[seat].is_empty():
		_finish(state, seat)


func _finish(state: CariocaState, out: int) -> void:
	var points := PackedInt32Array()
	for hand in state.hands:
		points.append(CariocaRules.hand_points(hand))
	state.results.append({"out": out, "points": points})
	var last := state.round_index == CariocaContracts.count() - 1
	state.status = CariocaRules.MATCH_OVER if last else CariocaRules.ROUND_OVER


func _is_play(state: CariocaState, kind: StringName, action: Dictionary) -> bool:
	var hand := state.hands[state.turn]
	if kind == &"lay_down":
		var plans: Variant = action.get("melds")
		if not plans is Array or not _can_lay_down(state, state.turn):
			return false
		return CariocaMelds.is_contract(hand, plans as Array, state.contract())
	var card: Variant = action.get("card")
	if not card is int or not hand.has(card as int):
		return false
	if kind == &"add":
		return _is_addition(state, action)
	return kind == &"discard" and _can_discard(state, hand, card as int)
