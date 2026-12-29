class_name OxDrawTable
extends OxTableScreen

const NOTHING := &""
const NO_CARD := -1
const DECK := &"deck"
const DISCARD := &"discard"

var deck := OxDeckPile.new()
var discards := OxDiscardPile.new()
var piles: OxPileRow
var _drop: OxButton
var _picked := NOTHING
var _by_number := false


func _table_deck() -> OxDeckPile:
	return deck


func _is_wild(_card: int) -> bool:
	return false


func _pile_of(source: StringName) -> OxPile:
	match source:
		DECK:
			return deck
		DISCARD:
			return discards
	return null


func _pile_for(_card: int) -> OxDiscardPile:
	return discards


func _is_covered(_state: Dictionary) -> bool:
	return false


func _show_piles(state: Dictionary, _with_discards: bool = true) -> void:
	deck.count = state["deck_count"]
	discards.covered = _is_covered(state)
	discards.cards = state["discards"]


func _set_header(_state: Dictionary) -> void:
	pass


func _show_other_move(_move: Dictionary, _after: Dictionary) -> void:
	pass


func _describe_other(_move: Dictionary) -> String:
	return ""


func _why_not(_source: StringName) -> String:
	return "NO_DISCARDS"


func _build_piles(first: Array[OxPile] = []) -> OxPileRow:
	deck.pressed.connect(_on_pile.bind(DECK))
	discards.pressed.connect(_on_pile.bind(DISCARD))
	discards.set_label(tr("DISCARDS"))
	var all := first.duplicate()
	all.append_array([deck, discards] as Array[OxPile])
	piles = OxPileRow.create(all)
	return piles


func _sorter() -> Callable:
	return func(a: int, b: int) -> bool: return _weight(a) < _weight(b)


func _weight(card: int) -> int:
	if _is_wild(card):
		return 1000 + card
	var rank := CardCode.rank(card)
	var suit := CardCode.suit(card)
	return rank * 8 + suit if _by_number else suit * 100 + rank


func _on_sort() -> void:
	_by_number = not _by_number
	hand.sort(_sorter())


func _start_round(next: Dictionary) -> void:
	_show_piles(next)
	_set_header(next)
	await super(next)


func _play_change(before: Dictionary, after: Dictionary) -> void:
	var fresh: int = after["move_count"] - before["move_count"]
	var moves: Array[Dictionary] = after["moves"]
	piles.lift(null)
	for move: Dictionary in moves.slice(-fresh):
		match move["type"]:
			&"draw":
				await _show_draw(move, after)
			&"discard":
				var card: int = move["card"]
				var covers := move == moves[-1] and _is_covered(after)
				await bring(move["seat"] as int, card, _pile_for(card), covers)
			&"reshuffle":
				OxSfx.play(&"sweep")
				discards.cards = discards.cards.slice(-1)
				await OxCallout.announce(area, tr("CALL_RESHUFFLE"))
			_:
				await _show_other_move(move, after)
		if not Session.is_active():
			return


func _show_draw(move: Dictionary, after: Dictionary) -> void:
	var seat: int = move["seat"]
	var source: StringName = move["source"]
	var mine := seat == Session.my_seat
	var from := _pile_of(source).top_rect()
	var card: int = move["card"]
	if mine and source == DECK:
		card = (after["hand"] as PackedInt32Array)[-1]
	_show_piles(after, false)
	OxSfx.play(&"draw")
	await _give(seat, card, from)
	if mine:
		hand.set_cards(after["hand"] as PackedInt32Array, _sorter())


func _give(seat: int, card: int, from: Rect2) -> void:
	if seat == Session.my_seat:
		await hand.receive(card, from)
		return
	var flying := OxCard.back() if card == NO_CARD else OxCard.create(card)
	await fly(flying, from, _badges[seat].next_rect())
	_badges[seat].add_card()


func bring(seat: int, card: int, pile: OxDiscardPile, covers: bool = false) -> void:
	var from := take_from(seat, card)
	OxSfx.play(&"card")
	await fly(OxCard.back() if covers else OxCard.create(card), from, pile.top_rect())
	pile.covered = covers
	pile.cards = pile.cards + PackedInt32Array([card])


func fly(card: OxCard, from: Rect2, to: Rect2) -> void:
	await OxCardFlight.fly(layer, card, from, to)
	card.queue_free()


func _render() -> void:
	_picked = NOTHING
	piles.lift(null)
	_show_piles(view)
	_set_header(view)
	_update_actions()


func _seat_detail(seat: int) -> String:
	return tr("POINTS").format({"points": view["score"]["points"][seat]})


func _update_actions() -> void:
	_drop.disabled = not has_card_to_leave()


func has_card_to_leave() -> bool:
	return my_turn() and view["drawn"] and hand.selected >= 0


func _on_card_selected(_card: int) -> void:
	_pick(NOTHING)
	_update_actions()
	if my_turn():
		set_status(tr(_chosen_text() if view["drawn"] else "MUST_DRAW"), not view["drawn"])


func _chosen_text() -> String:
	return "CARD_CHOSEN"


func _on_card_confirmed(card: int) -> void:
	hand.selected = card
	_on_drop()


func _on_drop() -> void:
	if not can_leave_card():
		return
	submit({"type": &"discard", "card": hand.selected})
	_update_actions()


func can_leave_card() -> bool:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
		return false
	if not view["drawn"]:
		set_status(tr("MUST_DRAW"), true)
		return false
	return hand.selected >= 0


func _on_pile(source: StringName) -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
	elif view["drawn"]:
		if source == DISCARD and hand.selected >= 0:
			_on_drop()
		else:
			set_status(tr("ALREADY_DREW"), true)
	elif not _offers(source):
		set_status(tr(_why_not(source)), true)
	elif _picked == source:
		submit({"type": &"draw", "source": source})
	else:
		hand.select(NO_CARD)
		_update_actions()
		_pick(source)
		set_status(tr("DRAW_AGAIN"))


func _pick(source: StringName) -> void:
	_picked = source
	piles.lift(_pile_of(source))


func _offers(source: StringName) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(func(action: Dictionary) -> bool: return action["source"] == source)


func _score_head() -> Array[String]:
	var head: Array[String] = ["ROUND_NUMBER"]
	for seat in view["players"] as int:
		head.append(seat_name(seat))
	return head


func _score_rows() -> Array[Array]:
	var rows: Array[Array] = []
	var results: Array[Dictionary] = view["results"]
	for index in results.size():
		rows.append(_score_row(str(index + 1), results[index]["points"] as PackedInt32Array))
	rows.append(_score_row("TOTAL", view["score"]["points"] as PackedInt32Array))
	return rows


func _score_row(title: String, points: PackedInt32Array) -> Array:
	var row: Array = [title]
	for value in points:
		row.append(value)
	return row


func _highlighted_row(rows: Array[Array]) -> int:
	return rows.size() - 1


func _recent_plays() -> Array[String]:
	var plays: Array[String] = []
	for move: Dictionary in view["moves"]:
		plays.push_front(_describe(move))
	return plays.slice(0, RECENT)


func _describe(move: Dictionary) -> String:
	var key := "MOVE_DISCARD"
	match move["type"]:
		&"reshuffle":
			return tr("CALL_RESHUFFLE")
		&"draw":
			key = "MOVE_DRAW_DECK" if move["source"] == DECK else "MOVE_DRAW_CARD"
		&"discard":
			pass
		_:
			return _describe_other(move)
	return tell(key, move["seat"] as int, move["card"] as int)


func tell(key: String, seat: int, card: int = NO_CARD) -> String:
	var facts := {"name": seat_name(seat)}
	if card != NO_CARD:
		facts["card"] = OxCard.describe(card)
	return tr(key + "_YOU" if seat == Session.my_seat else key).format(facts)


func _round_title() -> String:
	return tr("ROUND_FINISHED").format({"round": view["round"]})


func _shows_last_round() -> bool:
	return true


func round_rows(line: String, first: int, row_for: Callable) -> VBoxContainer:
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	content.add_child(OxLabel.literal(line, &"OxMuted", true))
	var seats := Array(range(view["players"] as int))
	if first != NO_CARD:
		seats.erase(first)
		seats.push_front(first)
	for seat: int in seats:
		var parts: Array[Control] = []
		parts.assign(row_for.call(seat) as Array)
		for part in parts:
			content.add_child(part)
		content.add_child(HSeparator.new())
	content.add_child(_score_table())
	return content
