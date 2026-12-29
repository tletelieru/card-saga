class_name EscobaModule
extends GameModule

const SOPLADA_MS := 2500
const EASY_PACE := 2.5


func id() -> StringName:
	return &"escoba"


func seat_options() -> PackedInt32Array:
	return [2, 3, 4]


func teams(players: int) -> PackedInt32Array:
	var sides := PackedInt32Array()
	for seat in players:
		sides.append(EscobaRules.side_of(seat, players))
	return sides


func create_match(config: MatchConfig, seed_value: int) -> GameState:
	var rng := Rng.new(seed_value)
	var state := EscobaState.new()
	state.players = config.players
	state.dealer = rng.below(config.players)
	_start_round(state, rng)
	return state


func next_round(state: GameState) -> GameState:
	assert(state.is_round_over())
	var next := (state as EscobaState).copy()
	next.dealer = (next.dealer + 1) % next.players
	next.round_index += 1
	_start_round(next, Rng.new(next.rng))
	return next


func load_state(data: Dictionary) -> GameState:
	return EscobaState.from_data(data)


func acting_seats(state: GameState) -> PackedInt32Array:
	var escoba := state as EscobaState
	return [escoba.turn] if escoba.status == EscobaRules.PLAYING else []


func legal_actions(state: GameState, seat: int) -> Array[Dictionary]:
	var actions := turn_actions(state as EscobaState, seat)
	actions.append_array(reactions(state, seat))
	return actions


func turn_actions(state: EscobaState, seat: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if state.status != EscobaRules.PLAYING or state.turn != seat:
		return actions
	var hand := state.hands[seat]
	if can_call_real_hand(state, seat) and EscobaRules.sum(hand) == EscobaRules.TARGET:
		actions.append({"type": &"real_hand", "seat": seat})
	for card in hand:
		actions.append({"type": &"play", "seat": seat, "card": card, "capture": PackedInt32Array()})
		for cards in EscobaRules.captures(card, state.table):
			actions.append({"type": &"play", "seat": seat, "card": card, "capture": cards})
	return actions


func reaction_types() -> Array[StringName]:
	return [&"soplar", &"real_table"]


func reactions(state: GameState, seat: int) -> Array[Dictionary]:
	var escoba := state as EscobaState
	var actions: Array[Dictionary] = []
	if escoba.status != EscobaRules.PLAYING:
		return actions
	if not escoba.soplada.is_empty() and escoba.soplada["seat"] != seat:
		var card: int = escoba.soplada["card"]
		for cards in EscobaRules.captures(card, EscobaRules.without(escoba.table, [card])):
			var taken := PackedInt32Array([card])
			taken.append_array(cards)
			actions.append({"type": &"soplar", "seat": seat, "cards": taken})
	if escoba.real_table_open and escoba.dealer == seat:
		if (
			escoba.table.size() == EscobaRules.TABLE_SIZE
			and EscobaRules.sum(escoba.table) == EscobaRules.TARGET
		):
			actions.append({"type": &"real_table", "seat": seat})
	return actions


func reaction_window_ms(state: GameState) -> int:
	for seat in (state as EscobaState).players:
		if not reactions(state, seat).is_empty():
			return SOPLADA_MS
	return 0


func easy_reaction_pace() -> float:
	return EASY_PACE


func can_call_real_hand(state: EscobaState, seat: int) -> bool:
	return (
		state.status == EscobaRules.PLAYING
		and state.turn == seat
		and state.fresh[seat] == 1
		and state.hands[seat].size() == EscobaRules.HAND_SIZE
	)


func is_legal(state: GameState, action: Dictionary) -> bool:
	var seat: Variant = action.get("seat")
	if not seat is int or seat < 0 or seat >= (state as EscobaState).players:
		return false
	return not _matching(state, action).is_empty()


func apply_action(state: GameState, action: Dictionary) -> GameState:
	var known := _matching(state, action)
	assert(not known.is_empty())
	var next := (state as EscobaState).copy()
	var seat: int = known["seat"]
	match known["type"]:
		&"soplar":
			_soplar(next, seat, known["cards"] as PackedInt32Array)
		&"real_table":
			_real_table(next, seat)
		&"real_hand":
			next.soplada = {}
			_real_hand(next, seat)
		&"play":
			next.soplada = {}
			next.real_table_open = false
			_play(next, seat, known["card"] as int, known["capture"] as PackedInt32Array)
	return next


func view_for(state: GameState, seat: int) -> Dictionary:
	var escoba := state as EscobaState
	var counts := PackedInt32Array()
	for hand in escoba.hands:
		counts.append(hand.size())
	return {
		"game": id(),
		"seat": seat,
		"players": escoba.players,
		"dealer": escoba.dealer,
		"leader": (escoba.dealer + 1) % escoba.players,
		"turn": escoba.turn,
		"over": escoba.is_over(),
		"round": escoba.round_index + 1,
		"round_over": escoba.is_round_over(),
		"hand": escoba.hands[seat],
		"hand_counts": counts,
		"deck_count": escoba.deck.size(),
		"table": escoba.table,
		"piles": escoba.piles.duplicate(true),
		"real_table_open": escoba.real_table_open,
		"deal": escoba.deal,
		"fresh": escoba.fresh,
		"last_capturer": escoba.last_capturer,
		"soplada": escoba.soplada.duplicate(),
		"moves": escoba.moves.duplicate(true),
		"results": escoba.results.duplicate(true),
		"score": score(state),
		"legal": legal_actions(state, seat),
	}


func score(state: GameState) -> Dictionary:
	var escoba := state as EscobaState
	return EscobaScoring.match_score(escoba.results, escoba.players)


func progress(view: Dictionary) -> Dictionary:
	return {"round": view["round"]}


func create_bot(level: StringName) -> Bot:
	match level:
		&"easy":
			return EscobaEasyBot.new()
		&"medium":
			return EscobaMediumBot.new()
	return EscobaHardBot.new()


func _matching(state: GameState, action: Dictionary) -> Dictionary:
	var kind: Variant = action.get("type")
	if not (kind is StringName or kind is String):
		return {}
	for option in legal_actions(state, action["seat"] as int):
		if option["type"] != kind:
			continue
		match kind:
			&"play":
				if not action.get("card") is int or action["card"] != option["card"]:
					continue
				if _is_group(action.get("capture"), option["capture"] as PackedInt32Array):
					return option
			&"soplar":
				if _is_group(action.get("cards"), option["cards"] as PackedInt32Array):
					return option
			_:
				return option
	return {}


func _is_group(given: Variant, cards: PackedInt32Array) -> bool:
	return given is PackedInt32Array and EscobaRules.same_cards(given as PackedInt32Array, cards)


func _start_round(state: EscobaState, rng: Rng) -> void:
	state.deck = rng.shuffle(SpanishDeck.create())
	state.rng = rng.state
	state.status = EscobaRules.PLAYING
	state.piles.clear()
	for seat in state.players:
		state.piles.append(EscobaScoring.empty_pile())
	_deal_hands(state)
	state.table = state.deck.slice(0, EscobaRules.TABLE_SIZE)
	state.deck = state.deck.slice(EscobaRules.TABLE_SIZE)
	state.real_table_open = true
	state.deal = 1
	state.last_capturer = EscobaState.NOBODY
	state.soplada = {}
	state.moves = [{"type": &"deal", "deal": 1}]


func _deal_hands(state: EscobaState) -> void:
	state.hands.clear()
	state.hands.resize(state.players)
	for offset in state.players:
		var seat := (state.dealer + 1 + offset) % state.players
		var first := offset * EscobaRules.HAND_SIZE
		state.hands[seat] = state.deck.slice(first, first + EscobaRules.HAND_SIZE)
	state.deck = state.deck.slice(state.players * EscobaRules.HAND_SIZE)
	state.fresh.resize(state.players)
	state.fresh.fill(1)
	state.turn = (state.dealer + 1) % state.players


func _play(state: EscobaState, seat: int, card: int, capture: PackedInt32Array) -> void:
	state.hands[seat] = EscobaRules.without(state.hands[seat], [card])
	state.fresh[seat] = 0
	var move := {"type": &"play", "seat": seat, "card": card, "captured": capture, "escoba": false}
	state.moves.append(move)
	if capture.is_empty():
		state.table = state.table.duplicate()
		state.table.append(card)
		_advance(state, seat)
		if state.status == EscobaRules.PLAYING:
			state.soplada = {"seat": seat, "card": card}
		return
	state.table = EscobaRules.without(state.table, capture)
	var taken := PackedInt32Array([card])
	taken.append_array(capture)
	if state.table.is_empty():
		move["escoba"] = true
		state.give(seat, taken, "escobas", card)
	else:
		state.give(seat, taken)
	state.last_capturer = seat
	_advance(state, seat)


func _real_hand(state: EscobaState, seat: int) -> void:
	var cards := state.hands[seat]
	state.give(seat, cards, "real_hand", cards)
	state.hands[seat] = PackedInt32Array()
	state.fresh[seat] = 0
	state.moves.append({"type": &"real_hand", "seat": seat, "cards": cards})
	_advance(state, seat)


func _real_table(state: EscobaState, seat: int) -> void:
	var cards := state.table
	state.give(seat, cards, "real_table", cards)
	state.table = PackedInt32Array()
	state.last_capturer = seat
	state.real_table_open = false
	state.moves.append({"type": &"real_table", "seat": seat, "cards": cards})


func _soplar(state: EscobaState, seat: int, cards: PackedInt32Array) -> void:
	var from: int = state.soplada["seat"]
	state.give(seat, cards)
	state.table = EscobaRules.without(state.table, cards)
	state.last_capturer = seat
	state.soplada = {}
	state.moves.append({"type": &"soplar", "seat": seat, "from": from, "cards": cards})


func _advance(state: EscobaState, seat: int) -> void:
	for offset in range(1, state.players + 1):
		var candidate := (seat + offset) % state.players
		if not state.hands[candidate].is_empty():
			state.turn = candidate
			return
	if state.deck.is_empty():
		_finish_round(state)
		return
	_deal_hands(state)
	state.deal += 1
	state.moves.append({"type": &"deal", "deal": state.deal})


func _finish_round(state: EscobaState) -> void:
	if not state.table.is_empty() and state.last_capturer != EscobaState.NOBODY:
		var cards := state.table
		state.give(state.last_capturer, cards)
		state.table = PackedInt32Array()
		state.moves.append({"type": &"leftover", "seat": state.last_capturer, "cards": cards})
	state.results.append(
		EscobaScoring.score_tallies(EscobaScoring.tally_piles(state.piles, state.players))
	)
	var totals := EscobaScoring.totals(state.results, state.players)
	var best := EscobaScoring.leaders(totals)
	var done := best.size() == 1 and totals[best[0]] >= EscobaRules.MATCH_POINTS
	state.status = EscobaRules.MATCH_OVER if done else EscobaRules.ROUND_OVER
