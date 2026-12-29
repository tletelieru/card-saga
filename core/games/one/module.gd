class_name OneModule
extends GameModule

const PLAY := &"play"
const DRAW := &"draw"
const PASS := &"pass"
const CALL := &"one"
const CATCH := &"catch"
const CHOOSE := &"choose"
const WINDOW_MS := 1800


func id() -> StringName:
	return &"one"


func seat_options() -> PackedInt32Array:
	return [2, 3, 4, 5, 6]


func options() -> Array[Dictionary]:
	return OneRules.options()


func create_match(config: MatchConfig, seed_value: int) -> GameState:
	var rng := Rng.new(seed_value)
	var state := OneState.new()
	state.players = config.players
	state.rules = clean_options(config.options)
	state.dealer = rng.below(config.players)
	_start_round(state, rng)
	return state


func next_round(state: GameState) -> GameState:
	assert(state.is_round_over())
	var next := (state as OneState).copy()
	next.dealer = (next.dealer + 1) % next.players
	next.round_index += 1
	_start_round(next, Rng.new(next.rng))
	return next


func load_state(data: Dictionary) -> GameState:
	return OneState.from_data(data)


func acting_seats(state: GameState) -> PackedInt32Array:
	var one := state as OneState
	return [one.turn] if one.status == OneRules.PLAYING else []


func legal_actions(state: GameState, seat: int) -> Array[Dictionary]:
	var one := state as OneState
	var actions := reactions(state, seat)
	if one.status == OneRules.PLAYING and one.turn == seat:
		actions.append_array(_turn_actions(one, seat))
	return actions


func reaction_types() -> Array[StringName]:
	return [CALL, CATCH]


func reactions(state: GameState, seat: int) -> Array[Dictionary]:
	var one := state as OneState
	if one.status != OneRules.PLAYING or one.exposed == OneState.NOBODY:
		return []
	return [{"type": CALL if one.exposed == seat else CATCH, "seat": seat}]


func reaction_window_ms(state: GameState) -> int:
	var one := state as OneState
	return WINDOW_MS if one.just_one and one.status == OneRules.PLAYING else 0


func is_legal(state: GameState, action: Dictionary) -> bool:
	var seat: Variant = action.get("seat")
	var kind: Variant = action.get("type")
	if not seat is int or not (kind is StringName or kind is String):
		return false
	if seat < 0 or seat >= (state as OneState).players:
		return false
	for option in legal_actions(state, seat as int):
		if option["type"] == StringName(str(kind)) and _same_detail(option, action):
			return true
	return false


func apply_action(state: GameState, action: Dictionary) -> GameState:
	assert(is_legal(state, action))
	var next := (state as OneState).copy()
	var seat: int = action["seat"]
	next.just_one = false
	match StringName(str(action["type"])):
		CALL:
			_call(next, seat)
		CATCH:
			_catch(next, seat)
		CHOOSE:
			next.hue = action["color"]
			next.choosing = false
			next.picked[seat] = next.hue
			next.note({"type": CHOOSE, "seat": seat, "color": next.hue})
		DRAW:
			_draw(next, seat)
		PASS:
			_pass(next, seat)
		PLAY:
			_play(next, seat, action["card"] as int, action.get("color", 0) as int)
	return next


func view_for(state: GameState, seat: int) -> Dictionary:
	var one := state as OneState
	var counts := PackedInt32Array()
	for hand in one.hands:
		counts.append(hand.size())
	var ended := one.status != OneRules.PLAYING
	return {
		"game": id(),
		"seat": seat,
		"players": one.players,
		"rules": one.rules,
		"dealer": one.dealer,
		"leader": (one.dealer + 1) % one.players,
		"turn": one.turn,
		"direction": one.direction,
		"over": one.is_over(),
		"round": one.round_index + 1,
		"round_over": one.is_round_over(),
		"hand": one.hands[seat],
		"hand_counts": counts,
		"deck_count": one.deck.size(),
		"discards": one.discards,
		"color": one.hue,
		"choosing": one.choosing,
		"pending": one.pending,
		"called": one.called,
		"exposed": one.exposed,
		"voids": one.voids.duplicate(),
		"picked": one.picked.duplicate(),
		"said": one.said.duplicate(),
		"moves": one.moves.duplicate(true),
		"move_count": one.move_count,
		"reveal": one.hands.duplicate() if ended else [],
		"results": one.results.duplicate(true),
		"score": score(state),
		"legal": legal_actions(state, seat),
	}


func score(state: GameState) -> Dictionary:
	return OneScoring.match_score(state as OneState)


func progress(view: Dictionary) -> Dictionary:
	return {"round": view["round"]}


func create_bot(level: StringName) -> Bot:
	match level:
		&"easy":
			return OneEasyBot.new()
		&"medium":
			return OneMediumBot.new()
	return OneHardBot.new()


func _turn_actions(state: OneState, seat: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if state.choosing:
		for hue in OneDeck.HUES:
			actions.append({"type": CHOOSE, "seat": seat, "color": hue})
		return actions
	for card in _playable(state, seat):
		if not OneDeck.is_wild(card):
			actions.append({"type": PLAY, "seat": seat, "card": card})
			continue
		for hue in OneDeck.HUES:
			actions.append({"type": PLAY, "seat": seat, "card": card, "color": hue})
	var stuck := actions.is_empty()
	if not stuck and state.hands[seat].size() == 2 and state.called != seat:
		actions.push_front({"type": CALL, "seat": seat})
	if state.pending > 0 or state.drawable() > 0:
		actions.append({"type": DRAW, "seat": seat})
	elif stuck:
		actions.append({"type": PASS, "seat": seat})
	return actions


func _playable(state: OneState, seat: int) -> PackedInt32Array:
	var cards := PackedInt32Array()
	var top := state.top()
	for card in state.hands[seat]:
		var fits := OneRules.matches(card, top, state.hue)
		if state.pending > 0:
			fits = (state.rules[OneRules.STACKING] and OneRules.can_stack(card, top, state.hue))
		if fits:
			cards.append(card)
	return cards


func _same_detail(option: Dictionary, action: Dictionary) -> bool:
	for field: String in ["card", "color"]:
		var given: Variant = action.get(field)
		if not option.has(field):
			if given != null and option["type"] == PLAY:
				return false
			continue
		if not given is int or given != option[field]:
			return false
	return true


func _start_round(state: OneState, rng: Rng) -> void:
	var cards := rng.shuffle(OneDeck.create())
	var first := (state.dealer + 1) % state.players
	state.hands.clear()
	for seat in state.players:
		state.hands.append(PackedInt32Array())
	for index in OneRules.HAND_SIZE * state.players:
		state.hands[(first + index) % state.players].append(cards[index])
	var pile := cards.slice(OneRules.HAND_SIZE * state.players)
	while CardCode.rank(pile[0]) == OneDeck.DRAW_FOUR:
		pile = rng.shuffle(pile)
	var start := pile[0]
	state.deck = pile.slice(1)
	state.discards = [start]
	state.rng = rng.state
	state.status = OneRules.PLAYING
	state.hue = 0 if OneDeck.is_wild(start) else CardCode.suit(start)
	state.turn = first
	state.direction = 1
	state.choosing = OneDeck.is_wild(start)
	state.pending = OneDeck.penalty(start)
	state.called = OneState.NOBODY
	state.exposed = OneState.NOBODY
	state.just_one = false
	state.passes = 0
	state.voids = _filled(state.players, 0)
	state.picked = _filled(state.players, OneState.NOBODY)
	state.said = _filled(state.players, 0)
	state.moves = []
	state.move_count = 0
	match CardCode.rank(start):
		OneDeck.SKIP:
			state.turn = state.seat_after(first)
		OneDeck.REVERSE:
			state.turn = state.dealer
			state.direction = -1


func _filled(count: int, value: int) -> PackedInt32Array:
	var all := PackedInt32Array()
	all.resize(count)
	all.fill(value)
	return all


func _call(state: OneState, seat: int) -> void:
	if state.exposed == seat:
		state.exposed = OneState.NOBODY
	else:
		state.called = seat
	state.said[seat] = 1
	state.note({"type": CALL, "seat": seat})


func _catch(state: OneState, seat: int) -> void:
	var target := state.exposed
	state.exposed = OneState.NOBODY
	state.note({"type": CATCH, "seat": seat, "target": target})
	_penalize(state, target, OneRules.FORGOT_PENALTY)


func _take(state: OneState, seat: int, count: int) -> PackedInt32Array:
	var taken := PackedInt32Array()
	for index in count:
		if state.deck.is_empty() and state.discards.size() > 1:
			var rng := Rng.new(state.rng)
			state.deck = rng.shuffle(state.discards.slice(0, -1))
			state.discards = [state.top()]
			state.rng = rng.state
		if state.deck.is_empty():
			break
		taken.append(state.deck[0])
		state.deck = state.deck.slice(1)
	state.hands[seat] = state.hands[seat] + taken
	if not taken.is_empty():
		state.said[seat] = 0
	return taken


func _penalize(state: OneState, seat: int, count: int) -> void:
	var taken := _take(state, seat, count)
	state.note({"type": DRAW, "seat": seat, "count": taken.size(), "penalty": true})


func _draw(state: OneState, seat: int) -> void:
	state.exposed = OneState.NOBODY
	state.passes = 0
	if state.pending > 0:
		_penalize(state, seat, state.pending)
		state.pending = 0
		return
	var count := 0
	while true:
		var taken := _take(state, seat, 1)
		count += taken.size()
		if not state.rules[OneRules.DRAW_TO_PLAY] or taken.is_empty():
			break
		if OneRules.matches(taken[0], state.top(), state.hue):
			break
	state.voids[seat] |= 1 << state.hue
	state.note({"type": DRAW, "seat": seat, "count": count, "penalty": false})


func _pass(state: OneState, seat: int) -> void:
	state.passes += 1
	state.exposed = OneState.NOBODY
	state.note({"type": PASS, "seat": seat})
	if state.passes >= state.players:
		_finish(state, OneScoring.blocked_winner(state.hands), true)
		return
	state.turn = state.seat_after(seat)
	state.called = OneState.NOBODY


func _play(state: OneState, seat: int, card: int, chosen: int) -> void:
	state.hands[seat] = OneRules.without(state.hands[seat], card)
	var left := state.hands[seat].size()
	state.exposed = seat if left == 1 and state.called != seat else OneState.NOBODY
	state.just_one = left == 1
	state.called = OneState.NOBODY
	state.passes = 0
	state.discards = state.discards + PackedInt32Array([card])
	state.hue = chosen if OneDeck.is_wild(card) else CardCode.suit(card)
	state.voids[seat] &= ~(1 << state.hue)
	if OneDeck.is_wild(card):
		state.picked[seat] = state.hue
	state.note({"type": PLAY, "seat": seat, "card": card, "color": state.hue})
	var amount := OneDeck.penalty(card)
	if left == 0:
		if state.pending + amount > 0:
			_penalize(state, state.seat_after(seat), state.pending + amount)
		_finish(state, seat, false)
		return
	state.pending += amount
	match CardCode.rank(card):
		OneDeck.SKIP:
			state.turn = state.seat_after(seat, 2)
		OneDeck.REVERSE:
			state.direction = -state.direction
			state.turn = seat if state.players == 2 else state.seat_after(seat)
		_:
			state.turn = state.seat_after(seat)


func _finish(state: OneState, winner: int, blocked: bool) -> void:
	var remaining := PackedInt32Array()
	var points := 0
	for seat in state.players:
		remaining.append(OneRules.hand_points(state.hands[seat]))
		points += 0 if seat == winner else remaining[seat]
	state.results.append(
		{"winner": winner, "points": points, "remaining": remaining, "blocked": blocked}
	)
	state.exposed = OneState.NOBODY
	state.called = OneState.NOBODY
	state.just_one = false
	state.pending = 0
	var most := Array(OneScoring.totals(state.results, state.players)).max() as int
	var done: bool = most >= state.rules[OneRules.TARGET]
	state.status = OneRules.MATCH_OVER if done else OneRules.ROUND_OVER
