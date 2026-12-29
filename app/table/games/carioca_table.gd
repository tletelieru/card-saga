extends OxDrawTable

const LOW := CariocaRules.End.LOW
const HIGH := CariocaRules.End.HIGH
const STAGGER := 0.1

var _board := OxMeldBoard.new()
var _zone := OxSplit.new()
var _lay: OxButton


func _build_area() -> Control:
	_board.chosen.connect(_on_meld)
	_zone.add_child(_board)
	_zone.add_child(_build_piles())
	_show_piles(view)
	return _zone


func _build_actions() -> void:
	_lay = add_action("LAY_DOWN", _on_lay_down)
	_drop = add_action("DISCARD", _on_second)
	add_action("SORT", _on_sort)


func _contract(state: Dictionary) -> CariocaContracts:
	return CariocaContracts.of(state["round"] - 1)


func _music_part(state: Dictionary) -> StringName:
	return &"special" if state["round"] == CariocaContracts.count() else &"match"


func _deal_packets() -> PackedInt32Array:
	return [CariocaRules.HAND_SIZE / 2, CariocaRules.HAND_SIZE / 2]


func _is_wild(card: int) -> bool:
	return FrenchDeck.is_joker(card)


func _show_piles(state: Dictionary, with_discards: bool = true) -> void:
	super(state, with_discards)
	_show_melds(state)


func _show_melds(state: Dictionary) -> void:
	var melds: Array[PackedInt32Array] = []
	var owners: Array[String] = []
	for meld: Dictionary in state["melds"]:
		melds.append(meld["cards"])
		owners.append(seat_name(meld["seat"] as int))
	_board.show_melds(melds, owners)


func _show_other_move(move: Dictionary, after: Dictionary) -> void:
	var seat: int = move["seat"]
	if move["type"] == &"add":
		var card: int = move["card"]
		await _lay_cards(seat, [card], after)
		return
	await _lay_cards(seat, move["cards"] as PackedInt32Array, after)
	OxSfx.play(&"chime")
	await OxCallout.announce(area, tell("CALL_OUT", seat))


func _lay_cards(seat: int, cards: PackedInt32Array, after: Dictionary) -> void:
	var from: Array[Rect2] = []
	for card in cards:
		if seat == Session.my_seat:
			from.append(hand.card_rect(card))
		else:
			from.append(take_from(seat, card))
	_show_melds(after)
	for card in cards:
		_board.card_node(card).modulate.a = 0.0
	_board.ensure_control_visible(_board.card_node(cards[-1]))
	await get_tree().process_frame
	hand.several = false
	for index in cards.size():
		if seat == Session.my_seat:
			take_from(seat, cards[index])
		OxSfx.play(&"card")
		_land(cards[index], from[index])
		if index < cards.size() - 1:
			await OxMotion.pause(self, OxMotion.seconds(STAGGER))
	await OxMotion.pause(self, OxMotion.seconds(OxMotion.TRAVEL))


func _land(card: int, from: Rect2) -> void:
	await fly(OxCard.create(card), from, _board.card_node(card).get_global_rect())
	var node := _board.card_node(card)
	if node != null:
		node.modulate.a = 1.0


func _is_covered(state: Dictionary) -> bool:
	if not (state["round_over"] or state["over"]) or (state["results"] as Array).is_empty():
		return false
	return state["results"][-1]["out"] != NO_CARD and state["moves"][-1]["type"] == &"discard"


func _play_change(before: Dictionary, after: Dictionary) -> void:
	await super(before, after)
	var ended: bool = after["round_over"] or after["over"]
	if ended and Session.is_active() and after["results"][-1]["out"] != NO_CARD:
		OxSfx.play(&"chime")
		var key := "CALL_COVERED" if _is_covered(after) else "CALL_WON"
		await OxCallout.announce(area, tell(key, after["results"][-1]["out"] as int))


func _set_header(state: Dictionary) -> void:
	header.set_texts(
		tr("CONTRACT_%d" % state["round"]),
		tr("ROUND_OF").format({"round": state["round"], "total": CariocaContracts.count()})
	)


func _render() -> void:
	hand.several = false
	super()


func _turn_text() -> String:
	if not view["drawn"]:
		return tr("DRAW_ANY")
	if view["turns"][Session.my_seat] == 0:
		return tr("FIRST_TURN")
	if view["laid"][Session.my_seat] == 1:
		return tr("JUST_LAID" if view["laid_now"] else "DISCARD_OR_ADD")
	if Session.hints and view["legal"][0]["type"] == &"lay_down":
		return tr("HAS_CONTRACT")
	return tr("DISCARD_OR_LAY")


func _chosen_text() -> String:
	var adds: bool = view["laid"][Session.my_seat] == 1 and not view["laid_now"]
	return "CARD_CHOSEN_ADD" if adds else "CARD_CHOSEN"


func _update_actions() -> void:
	super()
	var total := _contract(view).cards()
	var open: bool = my_turn() and view["drawn"] and view["laid"][Session.my_seat] == 0
	_lay.disabled = not open
	_lay.text = "LAY_DOWN"
	_drop.text = "DISCARD"
	if hand.several:
		_lay.text = tr("LAY_COUNT").format({"chosen": hand.chosen.size(), "total": total})
		_lay.disabled = hand.chosen.size() != total
		_drop.text = "CANCEL_CHOICE"
		_drop.disabled = false


func _on_card_selected(card: int) -> void:
	if hand.several:
		_update_actions()
		return
	super(card)


func _on_second() -> void:
	if hand.several:
		_stop_choosing()
	else:
		_on_drop()


func _stop_choosing() -> void:
	hand.several = false
	_update_actions()
	set_status(_turn_text())


func _on_lay_down() -> void:
	if not my_turn() or not view["drawn"]:
		return
	if view["turns"][Session.my_seat] == 0:
		set_status(tr("LAY_LATER"), true)
		return
	if not hand.several:
		hand.several = true
		_update_actions()
		set_status(tr("CHOOSE_CARDS").format({"total": _contract(view).cards()}))
		return
	var found := CariocaFinder.find(hand.chosen, _contract(view), 1)
	if found.is_empty():
		set_status(tr("NOT_CONTRACT"), true)
		return
	submit({"type": &"lay_down", "melds": found[0]})
	_update_actions()


func _on_pile(source: StringName) -> void:
	if hand.several:
		_stop_choosing()
	super(source)


func _on_drop() -> void:
	if can_leave_card() and hand.selected == view["taken"] and hand.cards().size() > 1:
		set_status(tr("JUST_TOOK"), true)
		return
	super()


func _on_meld(index: int, at_start: bool) -> void:
	if hand.several:
		return
	if hand.selected < 0 and my_turn() and view["drawn"]:
		set_status(tr("PICK_CARD"), true)
		return
	if not can_leave_card():
		return
	if view["laid"][Session.my_seat] == 0:
		set_status(tr("ADD_AFTER_LAYING"), true)
		return
	if view["laid_now"]:
		set_status(tr("ADD_LATER"), true)
		return
	var card := hand.selected
	var ends: Array[int] = []
	for action: Dictionary in view["legal"]:
		if action["type"] == &"add" and action["card"] == card and action["meld"] == index:
			ends.append(action["end"] as int)
	if ends.is_empty():
		set_status(tr("DOES_NOT_FIT"), true)
		return
	var end := ends[0]
	if ends.size() > 1:
		end = LOW if at_start else HIGH
	submit({"type": &"add", "card": card, "meld": index, "end": end})
	_update_actions()


func _score_note() -> String:
	return tr("LOW_WINS").format({"rounds": CariocaContracts.count()})


func _describe_other(move: Dictionary) -> String:
	if move["type"] == &"add":
		return tell("MOVE_ADD", move["seat"] as int, move["card"] as int)
	return tell("MOVE_LAY_DOWN", move["seat"] as int)


func _won_round() -> bool:
	return view["results"][-1]["out"] == Session.my_seat


func _round_content() -> Control:
	var out: int = view["results"][-1]["out"]
	var line := tr("NOBODY_CLOSED") if out == NO_CARD else tell("CLOSED_BY", out)
	return round_rows(line, out, _round_row)


func _round_row(seat: int) -> Array[Control]:
	var left: PackedInt32Array = view["reveal"][seat]
	var points: int = view["results"][-1]["points"][seat]
	var gained := OxLabel.literal("+%d" % points, &"OxGoldTitle")
	var detail := tr("NO_CARDS_LEFT") if left.is_empty() else ""
	var parts: Array[Control] = [OxListRow.create(null, seat_name(seat), detail, gained)]
	if not left.is_empty():
		var sorted := Array(left)
		sorted.sort_custom(_sorter())
		parts.append(OxMeldView.create(PackedInt32Array(sorted)))
	return parts
