class_name TeleModule
extends GameModule

const DECK := &"deck"
const DISCARD := &"discard"
const TRUMP := &"trump"
const MIRROR := &"mirror"


func id() -> StringName:
	return &"tele"


func seat_options() -> PackedInt32Array:
	return [2, 3, 4, 5, 6]


func create_match(config: MatchConfig, seed_value: int) -> GameState:
	var rng := Rng.new(seed_value)
	var state := TeleState.new()
	state.players = config.players
	_deal(state, rng.below(config.players), rng)
	return state


func next_round(state: GameState) -> GameState:
	assert(state.is_round_over())
	var next := (state as TeleState).copy()
	next.round_index += 1
	_deal(next, (next.dealer + 1) % next.players, Rng.new(next.rng))
	return next


func load_state(data: Dictionary) -> GameState:
	return TeleState.from_data(data)


func acting_seats(state: GameState) -> PackedInt32Array:
	var tele := state as TeleState
	return [tele.turn] if tele.status == TeleRules.PLAYING else []


func legal_actions(state: GameState, seat: int) -> Array[Dictionary]:
	var tele := state as TeleState
	var actions: Array[Dictionary] = []
	if tele.status != TeleRules.PLAYING or tele.turn != seat:
		return actions
	if not tele.drawn:
		for source: StringName in [DECK, DISCARD, TRUMP, MIRROR]:
			if _can_draw(tele, source):
				actions.append({"type": &"draw", "seat": seat, "source": source})
		return actions
	for card in TeleSolver.mine().covers(tele.hands[seat], tele.trump):
		actions.append({"type": &"go_out", "seat": seat, "cover": card})
	for card in tele.hands[seat]:
		actions.append({"type": &"discard", "seat": seat, "card": card})
	return actions


func is_legal(state: GameState, action: Dictionary) -> bool:
	var tele := state as TeleState
	var seat: Variant = action.get("seat")
	var kind: Variant = action.get("type")
	if not seat is int or not (kind is StringName or kind is String):
		return false
	if tele.status != TeleRules.PLAYING or tele.turn != seat:
		return false
	if kind == &"draw":
		var source: Variant = action.get("source")
		var named := source is StringName or source is String
		return not tele.drawn and named and _can_draw(tele, StringName(str(source)))
	var card: Variant = action.get("cover" if kind == &"go_out" else "card")
	var hand := tele.hands[tele.turn]
	if not tele.drawn or not card is int or not hand.has(card as int):
		return false
	if kind == &"go_out":
		return TeleSolver.mine().can_partition(TeleRules.without(hand, card as int), tele.trump)
	return kind == &"discard"


func apply_action(state: GameState, action: Dictionary) -> GameState:
	assert(is_legal(state, action))
	var next := (state as TeleState).copy()
	var seat: int = action["seat"]
	match StringName(str(action["type"])):
		&"draw":
			_draw(next, seat, StringName(str(action["source"])))
		&"discard":
			_discard(next, seat, action["card"] as int)
		&"go_out":
			_go_out(next, seat, action["cover"] as int)
	return next


func view_for(state: GameState, seat: int) -> Dictionary:
	var tele := state as TeleState
	var counts := PackedInt32Array()
	for hand in tele.hands:
		counts.append(hand.size())
	return {
		"game": id(),
		"seat": seat,
		"players": tele.players,
		"dealer": tele.dealer,
		"leader": tele.first,
		"turn": tele.turn,
		"over": tele.is_over(),
		"round": tele.round_index + 1,
		"round_over": tele.is_round_over(),
		"drawn": tele.drawn,
		"first_draw": tele.draws == 0,
		"trump": tele.trump,
		"trump_on_table": tele.trump_on_table,
		"mirror": tele.mirror,
		"mirror_offer": tele.mirror_offer,
		"hand": tele.hands[seat],
		"hand_counts": counts,
		"deck_count": tele.stock.size(),
		"discards": tele.discards,
		"taken": tele.taken.duplicate(),
		"dropped": tele.dropped.duplicate(),
		"moves": tele.moves.duplicate(true),
		"move_count": tele.move_count,
		"out": tele.out,
		"cover": tele.cover,
		"reveal": tele.reveal.duplicate(true),
		"results": tele.results.duplicate(true),
		"score": score(state),
		"legal": legal_actions(state, seat),
	}


func score(state: GameState) -> Dictionary:
	return TeleScoring.match_score(state as TeleState)


func progress(view: Dictionary) -> Dictionary:
	return {"round": view["round"]}


func create_bot(level: StringName) -> Bot:
	match level:
		&"easy":
			return TeleEasyBot.new()
		&"medium":
			return TeleMediumBot.new()
	return TeleHardBot.new()


func _can_draw(state: TeleState, source: StringName) -> bool:
	match source:
		DECK:
			return not state.stock.is_empty() or state.discards.size() > 1
		DISCARD:
			return not state.discards.is_empty()
		TRUMP:
			return state.draws == 0 and state.trump_on_table
		MIRROR:
			return state.mirror != TeleState.NOBODY and state.mirror_offer == state.turn
	return false


func _deal(state: TeleState, dealer: int, rng: Rng) -> void:
	var deck := _cut(FrenchDeck.double_deck(), rng)
	var players := state.players
	state.rng = rng.state
	state.dealer = dealer
	state.first = (dealer + 1) % players
	state.status = TeleRules.PLAYING
	state.trump = deck[1]
	state.trump_on_table = true
	state.mirror = TeleState.NOBODY
	state.mirror_offer = TeleState.NOBODY
	state.stock = deck.slice(2)
	state.stock.append(deck[0])
	state.hands = _empty(players)
	state.taken = _empty(players)
	state.dropped = _empty(players)
	for index in TeleRules.HAND_SIZE * players:
		state.hands[(state.first + index) % players].append(state.stock[index])
	state.stock = state.stock.slice(TeleRules.HAND_SIZE * players)
	state.discards = PackedInt32Array()
	state.turn = state.first
	state.drawn = false
	state.draws = 0
	state.moves = []
	state.move_count = 0
	state.out = TeleState.NOBODY
	state.cover = TeleState.NOBODY
	state.reveal = []


static func _empty(players: int) -> Array[PackedInt32Array]:
	var lists: Array[PackedInt32Array] = []
	for seat in players:
		lists.append(PackedInt32Array())
	return lists


static func _cut(cards: PackedInt32Array, rng: Rng) -> PackedInt32Array:
	var mixed := rng.shuffle(cards)
	if mixed.size() < 2:
		return mixed
	var at := rng.below(mixed.size() - 1) + 1
	var cut := mixed.slice(at)
	cut.append_array(mixed.slice(0, at))
	return cut


func _draw(state: TeleState, seat: int, source: StringName) -> void:
	var card := TeleState.NOBODY
	match source:
		DECK:
			if state.stock.is_empty():
				var rng := Rng.new(state.rng)
				state.stock = _cut(state.discards.slice(0, -1), rng)
				state.rng = rng.state
				state.discards = state.discards.slice(-1)
				state.note({"type": &"reshuffle", "seat": seat})
			card = state.stock[0]
			state.stock = state.stock.slice(1)
		DISCARD:
			card = state.discards[-1]
			state.discards = state.discards.slice(0, -1)
		TRUMP:
			card = state.trump
			state.trump_on_table = false
		MIRROR:
			card = state.mirror
			state.mirror = TeleState.NOBODY
	var shown := TeleState.NOBODY if source == DECK else card
	if source != DECK:
		state.taken[seat] = state.taken[seat].duplicate()
		state.taken[seat].append(card)
	state.give(seat, card)
	state.mirror_offer = TeleState.NOBODY
	state.drawn = true
	state.draws += 1
	state.note({"type": &"draw", "seat": seat, "source": source, "card": shown})


func _discard(state: TeleState, seat: int, card: int) -> void:
	var next := (seat + 1) % state.players
	state.remove(seat, card)
	state.taken[seat] = TeleRules.without(state.taken[seat], card)
	state.dropped[seat] = state.dropped[seat].duplicate()
	state.dropped[seat].append(card)
	state.mirror_offer = TeleState.NOBODY
	if card == TeleRules.mirror_of(state.trump):
		state.mirror = card
		state.mirror_offer = next
	else:
		state.discards = state.discards.duplicate()
		state.discards.append(card)
	state.turn = next
	state.drawn = false
	state.note({"type": &"discard", "seat": seat, "card": card})


func _go_out(state: TeleState, seat: int, cover: int) -> void:
	state.remove(seat, cover)
	state.out = seat
	state.cover = cover
	state.note({"type": &"go_out", "seat": seat, "card": cover})
	var points := PackedInt32Array()
	var parts: Array[Dictionary] = []
	state.reveal = []
	for other in state.players:
		var scored := TeleScoring.score_hand(
			TeleSolver.mine(), state.hands[other], state.trump, other == seat
		)
		state.reveal.append({"melds": scored["melds"], "loose": scored["loose"]})
		parts.append(scored["parts"])
		points.append(TeleScoring.total_of(scored["parts"] as Dictionary))
	state.results.append({"out": seat, "points": points, "parts": parts})
	state.winner = TeleScoring.winner_of(TeleScoring.totals(state.results, state.players), seat)
	var decided := state.winner != TeleState.NOBODY
	state.status = TeleRules.MATCH_OVER if decided else TeleRules.ROUND_OVER
