extends OxTableScreen

const FINAL_FROM := TeleRules.MATCH_POINTS - 5
const NOTHING := &""

var _trump_pile := OxDiscardPile.new()
var _deck := OxDeckPile.new()
var _discards := OxDiscardPile.new()
var _piles: OxPileRow
var _out: OxButton
var _drop: OxButton
var _picked := NOTHING
var _by_number := false
var _trump := 0


func _build_area() -> Control:
	_trump = view["trump"]
	_trump_pile.pressed.connect(_on_trump_pile)
	_deck.pressed.connect(_on_pile.bind(TeleModule.DECK))
	_discards.pressed.connect(_on_pile.bind(TeleModule.DISCARD))
	_discards.set_label(tr("DISCARDS"))
	_piles = OxPileRow.create([_trump_pile, _deck, _discards])
	_show_piles(view)
	return _piles


func _build_actions() -> void:
	_out = add_action("GO_OUT", _on_go_out)
	_drop = add_action("DISCARD", _on_drop)
	add_action("SORT", _on_sort)


func _music_part(state: Dictionary) -> StringName:
	var points: PackedInt32Array = state["score"]["points"]
	return &"special" if Array(points).max() >= FINAL_FROM else &"match"


func _deal_packets() -> PackedInt32Array:
	return [TeleRules.HAND_SIZE / 2, TeleRules.HAND_SIZE / 2]


func _sorter() -> Callable:
	return func(a: int, b: int) -> bool: return _weight(a) < _weight(b)


func _weight(card: int) -> int:
	if TeleRules.is_wild(card, _trump):
		return 1000 + card
	var rank := CardCode.rank(card)
	var suit := CardCode.suit(card)
	return rank * 8 + suit if _by_number else suit * 100 + rank


func _on_sort() -> void:
	_by_number = not _by_number
	hand.sort(_sorter())


func _start_round(next: Dictionary) -> void:
	_trump = next["trump"]
	_show_piles(next)
	_set_header(next)
	await super(next)


func _play_change(before: Dictionary, after: Dictionary) -> void:
	var fresh: int = after["move_count"] - before["move_count"]
	var moves: Array[Dictionary] = after["moves"]
	_piles.lift(null)
	for move: Dictionary in moves.slice(-fresh):
		match move["type"]:
			&"draw":
				await _show_draw(move, after)
			&"discard":
				await _show_discard(move)
			&"go_out":
				await _show_out(move)
			&"reshuffle":
				OxSfx.play(&"sweep")
				_discards.cards = _discards.cards.slice(-1)
				await OxCallout.announce(area, tr("CALL_RESHUFFLE"))
		if not Session.is_active():
			return


func _show_draw(move: Dictionary, after: Dictionary) -> void:
	var seat: int = move["seat"]
	var source: StringName = move["source"]
	var mine := seat == Session.my_seat
	var pile: OxPile = _trump_pile
	if source == TeleModule.DECK:
		pile = _deck
	elif source == TeleModule.DISCARD:
		pile = _discards
	var from := pile.center()
	var card: int = move["card"]
	if mine and source == TeleModule.DECK:
		card = (after["hand"] as PackedInt32Array)[-1]
	var flying := OxCard.back() if card == TeleState.NOBODY else OxCard.create(card)
	_show_piles(after, false)
	OxSfx.play(&"draw")
	await _fly(flying, from, anchor(seat))
	if mine:
		hand.set_cards(after["hand"] as PackedInt32Array, _sorter())


func _show_discard(move: Dictionary) -> void:
	var card: int = move["card"]
	var on_trump := card == TeleRules.mirror_of(_trump)
	await _bring(move["seat"] as int, card, _trump_pile if on_trump else _discards)


func _show_out(move: Dictionary) -> void:
	await _bring(move["seat"] as int, move["card"] as int, _discards)
	OxSfx.play(&"chime")
	var mine: bool = move["seat"] == Session.my_seat
	var text := tr("CALL_OUT_YOU" if mine else "CALL_OUT")
	await OxCallout.announce(area, text.format({"name": seat_name(move["seat"] as int)}))


func _bring(seat: int, card: int, pile: OxDiscardPile) -> void:
	var from := anchor(seat)
	if seat == Session.my_seat:
		from = hand.card_center(card)
		hand.set_cards(TeleRules.without(hand.cards(), card), _sorter())
	else:
		lose_card(seat)
	OxSfx.play(&"card")
	await _fly(OxCard.create(card), from, pile.center())
	pile.cards = pile.cards + PackedInt32Array([card])


func _fly(card: OxCard, from: Vector2, to: Vector2) -> void:
	await OxCardFlight.fly(layer, card, from, to)
	card.queue_free()


func _show_piles(state: Dictionary, with_discards: bool = true) -> void:
	var under := PackedInt32Array()
	if state["trump_on_table"]:
		under.append(state["trump"] as int)
	if state["mirror"] != TeleState.NOBODY:
		under.append(state["mirror"] as int)
	_trump_pile.cards = under
	_trump_pile.set_label(tr("MIRROR_PILE" if under.size() > 1 else "TRUMP_PILE"))
	_deck.count = state["deck_count"]
	_discards.cards = state["discards"]
	if with_discards and state["cover"] != TeleState.NOBODY:
		_discards.cards = _discards.cards + PackedInt32Array([state["cover"]])


func _render() -> void:
	_picked = NOTHING
	_piles.lift(null)
	_show_piles(view)
	_set_header(view)
	_update_actions()


func _set_header(state: Dictionary) -> void:
	var trump: int = state["trump"]
	var key := "WILD_RED" if FrenchDeck.is_red(trump) else "WILD_BLACK"
	header.set_texts(
		tr("TRUMP_IS").format({"card": OxCard.describe(trump)}),
		tr(key).format({"rank": OxCard.label_of(TeleRules.wild_rank(trump))})
	)


func _seat_detail(seat: int) -> String:
	return tr("POINTS").format({"points": view["score"]["points"][seat]})


func _turn_text() -> String:
	if not view["drawn"]:
		return tr("DRAW_FIRST" if view["first_draw"] else "DRAW_ANY")
	if Session.hints and view["legal"][0]["type"] == &"go_out":
		return tr("CAN_GO_OUT")
	return tr("DISCARD_ONE")


func _update_actions() -> void:
	var ready: bool = my_turn() and view["drawn"] and hand.selected >= 0
	_out.disabled = not ready
	_drop.disabled = not ready


func _on_card_selected(_card: int) -> void:
	_pick(NOTHING)
	_update_actions()
	if my_turn():
		set_status(tr("CARD_CHOSEN" if view["drawn"] else "MUST_DRAW"), not view["drawn"])


func _on_card_confirmed(card: int) -> void:
	hand.selected = card
	_on_drop()


func _on_drop() -> void:
	if not _can_leave_card():
		return
	submit({"type": &"discard", "card": hand.selected})
	_update_actions()


func _on_go_out() -> void:
	if not _can_leave_card():
		return
	var card := hand.selected
	for action: Dictionary in view["legal"]:
		if action["type"] == &"go_out" and action["cover"] == card:
			submit({"type": &"go_out", "cover": card})
			_update_actions()
			return
	set_status(tr("NOT_SETS"), true)


func _can_leave_card() -> bool:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
		return false
	if not view["drawn"]:
		set_status(tr("MUST_DRAW"), true)
		return false
	return hand.selected >= 0


func _on_trump_pile() -> void:
	_on_pile(TeleModule.TRUMP if view["mirror"] == TeleState.NOBODY else TeleModule.MIRROR)


func _on_pile(source: StringName) -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
	elif view["drawn"]:
		if source == TeleModule.DISCARD and hand.selected >= 0:
			_on_drop()
		else:
			set_status(tr("ALREADY_DREW"), true)
	elif not _offers(source):
		set_status(tr(_why_not(source)), true)
	elif _picked == source:
		submit({"type": &"draw", "source": source})
	else:
		hand.select(-1)
		_update_actions()
		_pick(source)
		set_status(tr("DRAW_AGAIN"))


func _pick(source: StringName) -> void:
	_picked = source
	var pile: OxPile = null
	match source:
		TeleModule.DECK:
			pile = _deck
		TeleModule.DISCARD:
			pile = _discards
		TeleModule.TRUMP, TeleModule.MIRROR:
			pile = _trump_pile
	_piles.lift(pile)


func _offers(source: StringName) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(func(action: Dictionary) -> bool: return action["source"] == source)


func _why_not(source: StringName) -> String:
	match source:
		TeleModule.TRUMP:
			return "TRUMP_LATE"
		TeleModule.MIRROR:
			return "MIRROR_LATE"
	return "NO_DISCARDS"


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


func _score_note() -> String:
	return tr("GOAL_NOTE").format({"points": TeleRules.MATCH_POINTS})


func _recent_plays() -> Array[String]:
	var plays: Array[String] = []
	for move: Dictionary in view["moves"]:
		plays.push_front(_describe(move))
	return plays.slice(0, RECENT)


func _describe(move: Dictionary) -> String:
	if move["type"] == &"reshuffle":
		return tr("CALL_RESHUFFLE")
	var key := "MOVE_DISCARD"
	if move["type"] == &"go_out":
		key = "OUT_WITH"
	elif move["type"] == &"draw":
		key = "MOVE_DRAW_DECK" if move["source"] == TeleModule.DECK else "MOVE_DRAW_CARD"
	return _tell(key, move["seat"] as int, move["card"] as int)


func _tell(key: String, seat: int, card: int) -> String:
	var facts := {"name": seat_name(seat)}
	if card != TeleState.NOBODY:
		facts["card"] = OxCard.describe(card)
	return tr(key + "_YOU" if seat == Session.my_seat else key).format(facts)


func _round_title() -> String:
	return tr("ROUND_FINISHED").format({"round": view["round"]})


func _won_round() -> bool:
	return view["out"] == Session.my_seat


func _shows_last_round() -> bool:
	return true


func _round_content() -> Control:
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	var out := _tell("OUT_WITH", view["out"] as int, view["cover"] as int)
	content.add_child(OxLabel.literal(out, &"OxMuted", true))
	var last: Dictionary = view["results"][-1]
	var seats := Array(range(view["players"] as int))
	seats.erase(view["out"])
	seats.push_front(view["out"])
	for seat: int in seats:
		var parts: Array[String] = []
		for part: String in last["parts"][seat]:
			if last["parts"][seat][part] > 0:
				parts.append("%s %d" % [tr("PART_%s" % part.to_upper()), last["parts"][seat][part]])
		var detail := tr("NO_POINTS") if parts.is_empty() else ", ".join(parts)
		var gained := OxLabel.literal("+%d" % last["points"][seat], &"OxGoldTitle")
		content.add_child(OxListRow.create(null, seat_name(seat), detail, gained))
		var shown: Dictionary = view["reveal"][seat]
		var melds: Array[PackedInt32Array] = []
		melds.assign(shown["melds"] as Array)
		content.add_child(OxMeldView.row(melds, shown["loose"] as PackedInt32Array))
		content.add_child(HSeparator.new())
	content.add_child(_score_table())
	return content
