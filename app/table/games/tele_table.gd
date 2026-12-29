extends OxDrawTable

const FINAL_FROM := TeleRules.MATCH_POINTS - 5

var _trump_pile := OxDiscardPile.new()
var _out: OxButton
var _trump := 0


func _build_area() -> Control:
	_trump = view["trump"]
	_trump_pile.pressed.connect(_on_trump_pile)
	var row := _build_piles([_trump_pile])
	_show_piles(view)
	return row


func _build_actions() -> void:
	_out = add_action("GO_OUT", _on_go_out)
	_drop = add_action("DISCARD", _on_drop)
	add_action("SORT", _on_sort)


func _music_part(state: Dictionary) -> StringName:
	var points: PackedInt32Array = state["score"]["points"]
	return &"special" if Array(points).max() >= FINAL_FROM else &"match"


func _deal_packets() -> PackedInt32Array:
	return [TeleRules.HAND_SIZE / 2, TeleRules.HAND_SIZE / 2]


func _is_wild(card: int) -> bool:
	return TeleRules.is_wild(card, _trump)


func _pile_of(source: StringName) -> OxPile:
	return _trump_pile if source in [TeleModule.TRUMP, TeleModule.MIRROR] else super(source)


func _pile_for(card: int) -> OxDiscardPile:
	return _trump_pile if card == TeleRules.mirror_of(_trump) else discards


func _start_round(next: Dictionary) -> void:
	_trump = next["trump"]
	_show_holder(next)
	await super(next)


func _render() -> void:
	super()
	_show_holder(view)


func _show_holder(state: Dictionary) -> void:
	for seat in _badges:
		var holds := (state["taken"][seat] as PackedInt32Array).has(_trump)
		_badges[seat].set_open_card(_trump if holds else NO_CARD)


func take_from(seat: int, card: int) -> Rect2:
	if seat != Session.my_seat and card == _trump:
		_badges[seat].set_open_card(NO_CARD)
	return super(seat, card)


func _is_covered(state: Dictionary) -> bool:
	return state["cover"] != TeleState.NOBODY


func _show_other_move(move: Dictionary, _after: Dictionary) -> void:
	var seat: int = move["seat"]
	await bring(seat, move["card"] as int, discards, true)
	OxSfx.play(&"chime")
	await OxCallout.announce(area, tell("CALL_OUT", seat))


func _show_piles(state: Dictionary, with_discards: bool = true) -> void:
	super(state, with_discards)
	var under := PackedInt32Array()
	if state["trump_on_table"]:
		under.append(state["trump"] as int)
	if state["mirror"] != TeleState.NOBODY:
		under.append(state["mirror"] as int)
	_trump_pile.cards = under
	_trump_pile.set_label(
		tr("TRUMP_PILE" if state["mirror"] == TeleState.NOBODY else "MIRROR_PILE")
	)
	if with_discards and state["cover"] != TeleState.NOBODY:
		discards.cards = discards.cards + PackedInt32Array([state["cover"]])


func _set_header(state: Dictionary) -> void:
	var trump: int = state["trump"]
	var key := "WILD_RED" if FrenchDeck.is_red(trump) else "WILD_BLACK"
	header.set_card(OxCard.create(trump, OxCard.SMALL))
	header.set_texts(
		tr("TRUMP_PILE"), tr(key).format({"rank": OxCard.label_of(TeleRules.wild_rank(trump))})
	)


func _turn_text() -> String:
	if not view["drawn"]:
		return tr("DRAW_FIRST" if view["first_draw"] else "DRAW_ANY")
	if Session.hints and view["legal"][0]["type"] == &"go_out":
		return tr("CAN_GO_OUT")
	return tr("DISCARD_ONE")


func _update_actions() -> void:
	super()
	_out.disabled = _drop.disabled


func _on_go_out() -> void:
	if not can_leave_card():
		return
	var card := hand.selected
	for action: Dictionary in view["legal"]:
		if action["type"] == &"go_out" and action["cover"] == card:
			submit({"type": &"go_out", "cover": card})
			_update_actions()
			return
	set_status(tr("NOT_SETS"), true)


func _on_trump_pile() -> void:
	_on_pile(TeleModule.TRUMP if view["mirror"] == TeleState.NOBODY else TeleModule.MIRROR)


func _why_not(source: StringName) -> String:
	match source:
		TeleModule.TRUMP:
			return "TRUMP_LATE"
		TeleModule.MIRROR:
			return "MIRROR_LATE"
	return super(source)


func _score_note() -> String:
	return tr("GOAL_NOTE").format({"points": TeleRules.MATCH_POINTS})


func _describe_other(move: Dictionary) -> String:
	return tell("OUT_WITH", move["seat"] as int, move["card"] as int)


func _won_round() -> bool:
	return view["out"] == Session.my_seat


func _round_content() -> Control:
	var out: int = view["out"]
	return round_rows(tell("OUT_WITH", out, view["cover"] as int), out, _round_row)


func _round_row(seat: int) -> Array[Control]:
	var last: Dictionary = view["results"][-1]
	var parts: Array[String] = []
	for part: String in last["parts"][seat]:
		if last["parts"][seat][part] > 0:
			parts.append("%s %d" % [tr("PART_%s" % part.to_upper()), last["parts"][seat][part]])
	var detail := tr("NO_POINTS") if parts.is_empty() else ", ".join(parts)
	var gained := OxLabel.literal("+%d" % last["points"][seat], &"OxGoldTitle")
	var shown: Dictionary = view["reveal"][seat]
	var melds: Array[PackedInt32Array] = []
	melds.assign(shown["melds"] as Array)
	return [
		OxListRow.create(null, seat_name(seat), detail, gained),
		OxMeldView.row(melds, shown["loose"] as PackedInt32Array)
	]
