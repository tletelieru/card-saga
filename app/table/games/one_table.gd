extends OxDrawTable

const MOST_FLIGHTS := 4
const RESERVED_CARDS := 14
const PASS_WAIT := 1.6

var _call: OxButton
var _catch: OxButton
var _picker: OxDialog


func _build_area() -> Control:
	var row := _build_piles()
	_show_piles(view)
	return row


func _build_actions() -> void:
	_call = add_action("CALL_ONE", _on_call)
	_catch = add_action("CATCH", _on_catch)
	add_action("SORT", _on_sort)


func _music_part(state: Dictionary) -> StringName:
	var counts: PackedInt32Array = state["hand_counts"]
	var last: bool = counts.has(1) and state["exposed"] == OneState.NOBODY
	return &"special" if last else &"match"


func _deal_packets() -> PackedInt32Array:
	return [OneRules.HAND_SIZE / 2, OneRules.HAND_SIZE - OneRules.HAND_SIZE / 2]


func _most_cards() -> int:
	return RESERVED_CARDS


func _is_wild(card: int) -> bool:
	return OneDeck.is_wild(card)


func _show_piles(state: Dictionary, with_discards: bool = true) -> void:
	deck.count = state["deck_count"]
	if state["pending"] > 0:
		deck.set_label(tr("DECK_PENDING").format({"number": state["pending"]}))
	if with_discards:
		discards.cards = state["discards"]


func _set_header(state: Dictionary) -> void:
	var direction := "DIRECTION_RIGHT" if state["direction"] == 1 else "DIRECTION_LEFT"
	if state["choosing"]:
		header.set_card(null)
		header.set_texts(tr("CHOOSE_COLOR"), tr(direction))
		return
	var hue: int = state["color"]
	header.set_card(OxColorSwatch.create(hue))
	header.set_texts(tr("COLOR_IS").format({"color": OxOneFace.hue_name(hue)}), tr(direction))


func _play_change(before: Dictionary, after: Dictionary) -> void:
	_close_picker()
	await super(before, after)
	if not Session.is_active() or not (after["round_over"] or after["over"]):
		return
	OxSfx.play(&"chime")
	var last: Dictionary = after["results"][-1]
	var text := tr("NO_MOVES") if last["blocked"] else tell("CALL_CLOSED", last["winner"] as int)
	await OxCallout.announce(area, text)


func _show_draw(move: Dictionary, after: Dictionary) -> void:
	var seat: int = move["seat"]
	var mine := seat == Session.my_seat
	var fresh := PackedInt32Array()
	if mine:
		for card in after["hand"] as PackedInt32Array:
			if not hand.cards().has(card):
				fresh.append(card)
	_show_piles(after, false)
	for index in mini(move["count"] as int, MOST_FLIGHTS):
		var flying := OxCard.create(fresh[index]) if index < fresh.size() else OxCard.back()
		OxSfx.play(&"draw")
		await fly(flying, deck.center(), anchor(seat))
		if not Session.is_active():
			return
	if mine:
		hand.set_cards(after["hand"] as PackedInt32Array, _sorter())


func _show_other_move(move: Dictionary, _after: Dictionary) -> void:
	var seat: int = move["seat"]
	match move["type"]:
		OneModule.PLAY:
			var card: int = move["card"]
			await bring(seat, card, discards)
			if OneDeck.is_wild(card):
				await _announce_color(move["color"] as int)
		OneModule.CHOOSE:
			await _announce_color(move["color"] as int)
		OneModule.CALL, OneModule.CATCH:
			OxSfx.play(&"one")
			await OxCallout.announce(area, _describe(move))


func _announce_color(hue: int) -> void:
	await OxCallout.announce(area, OxOneFace.hue_name(hue).capitalize())


func _render() -> void:
	super()
	_close_picker()
	hand.dim(_unplayable())
	if not is_open():
		return
	if Session.hints and view["exposed"] == Session.my_seat:
		set_status(tr("SAY_ONE"))
	if my_turn():
		if view["choosing"]:
			_open_starting_picker()
		elif _only_passes():
			_pass_later(view["move_count"] as int)


func _unplayable() -> Array[int]:
	var cards: Array[int] = []
	if Session.hints and my_turn() and not view["choosing"]:
		for card in view["hand"] as PackedInt32Array:
			if not _can_play(card):
				cards.append(card)
	return cards


func _has(type: StringName) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(func(action: Dictionary) -> bool: return action["type"] == type)


func _can_play(card: int) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(func(action: Dictionary) -> bool: return action.get("card", NO_CARD) == card)


func _only_passes() -> bool:
	return _has(OneModule.PASS)


func _pass_later(moment: int) -> void:
	await OxMotion.pause(self, PASS_WAIT)
	if Session.is_active() and my_turn() and view["move_count"] == moment and _only_passes():
		submit({"type": OneModule.PASS})


func _seat_detail(seat: int) -> String:
	if view["said"][seat] == 1 and view["hand_counts"][seat] == 1:
		return tr("SAID_ONE")
	return super(seat)


func _turn_text() -> String:
	if view["choosing"]:
		return tr("CHOOSE_FIRST_COLOR")
	if view["called"] == Session.my_seat:
		return tr("ONE_SAID")
	if view["pending"] > 0:
		var stacks: bool = view["rules"][OneRules.STACKING]
		var key := "STACK_OR_TAKE" if stacks else "TAKE_PENDING"
		return tr(key).format({"number": view["pending"]})
	return tr("NO_MOVES" if _only_passes() else "PLAY_OR_DRAW")


func _update_actions() -> void:
	var exposed: bool = view["exposed"] == Session.my_seat
	_call.disabled = not (is_open() and (my_turn() or exposed))
	_catch.disabled = not is_open()


func _on_call() -> void:
	if not is_open():
		return
	if not _has(OneModule.CALL):
		set_status(tr("ONE_LATER"), true)
		return
	submit({"type": OneModule.CALL})
	_update_actions()


func _on_catch() -> void:
	if not is_open():
		return
	if not _has(OneModule.CATCH):
		set_status(tr("NOBODY_FORGOT"), true)
		return
	submit({"type": OneModule.CATCH})
	_update_actions()


func _on_card_selected(_card: int) -> void:
	_pick(NOTHING)
	if not my_turn():
		return
	if view["choosing"]:
		_open_starting_picker()
		return
	set_status(tr("TAP_TO_PLAY"))


func _on_card_confirmed(card: int) -> void:
	hand.selected = card
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
	elif view["choosing"]:
		_open_starting_picker()
	elif not _can_play(card):
		set_status(_why_not_play(), true)
	elif OneDeck.is_wild(card):
		_open_picker(func(hue: int) -> void: _play_card(card, {"color": hue}))
	else:
		_play_card(card)


func _play_card(card: int, detail: Dictionary = {}) -> void:
	if not my_turn() or not _can_play(card):
		return
	submit({"type": OneModule.PLAY, "card": card}.merged(detail))
	_update_actions()


func _why_not_play() -> String:
	if view["pending"] == 0:
		return tr("NO_MATCH")
	var key := "NO_STACK" if view["rules"][OneRules.STACKING] else "TAKE_FIRST"
	return tr(key).format({"number": view["pending"]})


func _open_picker(action: Callable) -> void:
	_close_picker()
	_picker = OxColorPicker.open(self, action)


func _open_starting_picker() -> void:
	_open_picker(
		func(hue: int) -> void:
			if my_turn() and view["choosing"]:
				submit({"type": OneModule.CHOOSE, "color": hue})
	)


func _close_picker() -> void:
	if is_instance_valid(_picker):
		_picker.queue_free()
	_picker = null


func _on_pile(source: StringName) -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
	elif view["choosing"]:
		_open_starting_picker()
	elif source == DISCARD:
		if hand.selected >= 0:
			_on_card_confirmed(hand.selected)
	elif not _has(OneModule.DRAW):
		set_status(tr("DECK_EMPTY"), true)
	elif _picked == DECK:
		submit({"type": OneModule.DRAW})
		_update_actions()
	else:
		hand.select(NO_CARD)
		_pick(DECK)
		set_status(tr("DRAW_AGAIN"))


func _score_rows() -> Array[Array]:
	var rows: Array[Array] = []
	var results: Array[Dictionary] = view["results"]
	for index in results.size():
		var points := PackedInt32Array()
		points.resize(view["players"] as int)
		points[results[index]["winner"]] = results[index]["points"]
		rows.append(_score_row(str(index + 1), points))
	rows.append(_score_row("TOTAL", view["score"]["points"] as PackedInt32Array))
	return rows


func _score_note() -> String:
	return tr("GOAL_NOTE").format({"points": view["rules"][OneRules.TARGET]})


func _describe(move: Dictionary) -> String:
	var seat: int = move["seat"]
	var facts := {"name": seat_name(seat)}
	if move.has("color"):
		facts["color"] = OxOneFace.hue_name(move["color"] as int)
	var key := "MOVE_ONE"
	match move["type"]:
		OneModule.PLAY:
			facts["card"] = OxCard.describe(move["card"] as int)
			key = "MOVE_PLAY_WILD" if OneDeck.is_wild(move["card"] as int) else "MOVE_PLAY_ONE"
		OneModule.DRAW:
			facts["number"] = move["count"]
			key = "MOVE_DRAW_MANY"
		OneModule.PASS:
			key = "MOVE_PASS_ONE"
		OneModule.CHOOSE:
			key = "MOVE_CHOOSE"
		OneModule.CATCH:
			facts["other"] = seat_name(move["target"] as int)
			if move["target"] == Session.my_seat:
				return tr("CALL_CAUGHT_ME").format(facts)
			key = "CALL_CAUGHT"
	return tr(key + "_YOU" if seat == Session.my_seat else key).format(facts)


func _won_round() -> bool:
	return view["results"][-1]["winner"] == Session.my_seat


func _round_content() -> Control:
	var last: Dictionary = view["results"][-1]
	var winner: int = last["winner"]
	var line := tr("BLOCKED_ROUND") if last["blocked"] else tell("CLOSED_BY", winner)
	return round_rows(line, winner, _round_row)


func _round_row(seat: int) -> Array[Control]:
	var last: Dictionary = view["results"][-1]
	var left: PackedInt32Array = view["reveal"][seat]
	var won: bool = last["winner"] == seat
	var detail := tr("HAND_WORTH_YOU" if seat == Session.my_seat else "HAND_WORTH").format(
		{"points": last["remaining"][seat]}
	)
	if left.is_empty():
		detail = tr("NO_CARDS_LEFT")
	var gained := OxLabel.literal("+%d" % (last["points"] if won else 0), &"OxGoldTitle")
	var parts: Array[Control] = [OxListRow.create(null, seat_name(seat), detail, gained)]
	if not left.is_empty():
		var sorted := Array(left)
		sorted.sort_custom(_sorter())
		parts.append(OxCardRow.create(PackedInt32Array(sorted)))
	return parts
