extends OxTableScreen

const FINAL_FROM := EscobaRules.MATCH_POINTS - 3

var take_hold := 0.9
var _cards := OxTableCards.new()
var _deck := OxDeckPile.new()
var _taken := OxDeckPile.new()
var _take: OxButton
var _drop: OxButton
var _blow: OxButton
var _real: OxButton
var _warned := -1
var _lost_blow := false


func _build_area() -> Control:
	_cards.chosen_changed.connect(_on_choice)
	_deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_taken.label_key = "TAKEN"
	_taken.pressed.connect(_show_taken)
	_show_piles(view)
	var split := OxSplit.new()
	split.add_child(_cards)
	split.add_child(OxPileRow.create([_deck, _taken]))
	return split


func _table_deck() -> OxDeckPile:
	return _deck


func _table_cards(dealt: Dictionary) -> PackedInt32Array:
	return EscobaRules.without(dealt["table"] as PackedInt32Array, _cards.cards())


func _deal_table(cards: PackedInt32Array) -> void:
	for card in cards:
		_deck.count -= 1
		OxSfx.play(&"draw")
		await _cards.add(card, _deck.center())


func _show_piles(state: Dictionary) -> void:
	_deck.count = state["deck_count"]
	_taken.count = _taken_cards(state).size()


func _taken_cards(state: Dictionary) -> PackedInt32Array:
	var piles: Array = state["piles"]
	var cards := PackedInt32Array()
	for seat in piles.size():
		if _team(seat) == _my_team():
			cards.append_array(piles[seat]["cards"] as PackedInt32Array)
	return cards


func _build_actions() -> void:
	_take = add_action("TAKE", _on_take)
	_drop = add_action("DROP", _on_drop)
	_blow = add_action("BLOW", _on_blow)
	_real = add_action("REAL", _on_real)


func _music_part(state: Dictionary) -> StringName:
	var points: PackedInt32Array = state["score"]["points"]
	return &"special" if Array(points).max() >= FINAL_FROM else &"match"


func _deal_packets() -> PackedInt32Array:
	return [EscobaRules.HAND_SIZE]


func _sorter() -> Callable:
	return func(a: int, b: int) -> bool: return EscobaRules.value(a) < EscobaRules.value(b)


func _clear_area() -> void:
	_cards.set_cards(PackedInt32Array())
	_taken.count = 0


func _play_change(before: Dictionary, after: Dictionary) -> void:
	var moves: Array[Dictionary] = after["moves"]
	for move: Dictionary in moves.slice((before["moves"] as Array).size()):
		match move["type"]:
			&"play":
				await _show_play(move)
			&"real_hand":
				await _show_real_hand(move)
			&"real_table":
				await _take_away(move, move["cards"] as PackedInt32Array, "CALL_REAL", &"chime")
			&"soplar":
				await _take_away(move, move["cards"] as PackedInt32Array, "CALL_BLOW", &"sweep")
			&"leftover":
				await _take_away(move, move["cards"] as PackedInt32Array)
			&"deal":
				await _show_deal(after)
		if not Session.is_active():
			return


func _show_play(move: Dictionary) -> void:
	var card: int = move["card"]
	await _bring(move["seat"] as int, [card])
	var captured: PackedInt32Array = move["captured"]
	if captured.is_empty():
		return
	var taken := PackedInt32Array([card])
	taken.append_array(captured)
	if move["escoba"]:
		await _take_away(move, taken, "CALL_ESCOBA", &"chime")
	else:
		await _take_away(move, taken)


func _show_real_hand(move: Dictionary) -> void:
	var cards: PackedInt32Array = move["cards"]
	await _bring(move["seat"] as int, cards)
	await _take_away(move, cards, "CALL_REAL", &"chime")


func _show_deal(after: Dictionary) -> void:
	if after["deck_count"] == 0:
		await OxCallout.announce(area, tr("CALL_LAST_DEAL"))
	await _deal(after)


func _bring(seat: int, cards: PackedInt32Array) -> void:
	for card in cards:
		var from := anchor(seat)
		if seat == Session.my_seat:
			from = hand.card_center(card)
			hand.set_cards(EscobaRules.without(hand.cards(), [card]), _sorter())
		else:
			lose_card(seat)
		OxSfx.play(&"card")
		await _cards.add(card, from)


func _take_away(
	move: Dictionary, cards: PackedInt32Array, call: String = "", sound: StringName = &""
) -> void:
	_cards.mark(cards)
	if sound != &"":
		OxSfx.play(sound)
	if call.is_empty():
		await OxMotion.pause(self, take_hold)
	else:
		await OxCallout.announce(area, tr(call))
	var seat: int = move["seat"]
	if _team(seat) != _my_team():
		await _cards.collect(cards, anchor(seat))
		return
	await _cards.collect(cards, _taken.center())
	_taken.count += cards.size()


func _render() -> void:
	header.set_texts(tr("ESCOBA_HAND").format({"round": view["round"]}), _totals())
	_cards.set_cards(view["table"] as PackedInt32Array)
	_show_piles(view)
	_cards.mark(PackedInt32Array())
	_lost_blow = false
	_warned = -1
	_update_actions()


func _totals() -> String:
	var totals := EscobaScoring.totals(_results(), view["players"] as int)
	if view["players"] != 4:
		return tr("POINTS").format({"points": totals[_my_team()]})
	var parts: Array[String] = []
	for side in _sides():
		parts.append(tr("SIDE_POINTS").format({"name": _side_name(side), "points": totals[side]}))
	return ", ".join(parts)


func _seat_detail(seat: int) -> String:
	if view["players"] == 4:
		return tr("US" if _team(seat) == _my_team() else "THEM")
	return tr("POINTS").format({"points": view["score"]["points"][seat]})


func _update_actions() -> void:
	var mine := my_turn()
	var chosen := not _cards.chosen.is_empty()
	_take.disabled = not (mine and hand.selected >= 0 and chosen)
	_drop.disabled = not (mine and hand.selected >= 0)
	_blow.disabled = not (_can_blow() and chosen)
	_real.disabled = not (_can_call_hand() or _can_call_table())


func _can_blow() -> bool:
	var open: Dictionary = view["soplada"]
	return is_open() and not _lost_blow and not open.is_empty() and open["seat"] != Session.my_seat


func _can_call_hand() -> bool:
	var fresh: PackedInt32Array = view["fresh"]
	return my_turn() and fresh[Session.my_seat] == 1


func _can_call_table() -> bool:
	return is_open() and view["real_table_open"] and view["dealer"] == Session.my_seat


func _on_card_selected(_card: int) -> void:
	_on_choice()


func _on_choice() -> void:
	if _take == null:
		return
	_update_actions()
	var picked := PackedInt32Array()
	if hand.selected >= 0:
		picked.append(hand.selected)
	picked.append_array(_cards.chosen)
	if not is_open() or picked.is_empty():
		return
	if my_turn() and hand.selected >= 0 and _cards.chosen.is_empty():
		set_status(tr("TAP_AGAIN"))
		return
	var numbers: Array[String] = []
	for value in EscobaRules.values(picked):
		numbers.append(str(value))
	set_status(tr("SUM").format({"sum": " + ".join(numbers), "total": EscobaRules.sum(picked)}))


func _on_card_confirmed(card: int) -> void:
	hand.selected = card
	if _cards.chosen.is_empty():
		_on_drop()
	else:
		_on_take()


func _on_take() -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
		return
	var card := hand.selected
	var chosen := _cards.chosen
	if EscobaRules.sum(chosen) + EscobaRules.value(card) == EscobaRules.TARGET:
		_play(card, chosen)
	elif _level() == &"hard":
		_play(card, PackedInt32Array())
	else:
		set_status(tr("NOT_FIFTEEN"), true)


func _on_drop() -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
		return
	var card := hand.selected
	var table: PackedInt32Array = view["table"]
	if Session.hints and _warned != card and not EscobaRules.captures(card, table).is_empty():
		_warned = card
		set_status(tr("COULD_FIFTEEN"), true)
		return
	_play(card, PackedInt32Array())


func _play(card: int, capture: PackedInt32Array) -> void:
	submit({"type": &"play", "card": card, "capture": capture})
	_update_actions()


func _on_blow() -> void:
	var chosen := _cards.chosen
	var dropped: int = view["soplada"]["card"]
	if chosen.has(dropped) and EscobaRules.sum(chosen) == EscobaRules.TARGET:
		submit({"type": &"soplar", "cards": chosen})
		_update_actions()
		return
	if _level() == &"easy":
		set_status(tr("NOT_FIFTEEN"), true)
		return
	_lost_blow = true
	_cards.choose(PackedInt32Array())
	set_status(tr("BLOW_LOST"), true)


func _on_real() -> void:
	var cards: PackedInt32Array = view["hand"]
	if _can_call_hand() and EscobaRules.sum(cards) == EscobaRules.TARGET:
		submit({"type": &"real_hand"})
	elif _can_call_table() and EscobaRules.sum(_table()) == EscobaRules.TARGET:
		submit({"type": &"real_table"})
	else:
		set_status(tr("NOT_REAL" if _can_call_hand() else "TABLE_NOT_REAL"), true)
		return
	_update_actions()


func _table() -> PackedInt32Array:
	return view["table"]


func _level() -> StringName:
	return &"medium" if Session.is_remote() else Session.level


func _team(seat: int) -> int:
	return EscobaRules.side_of(seat, view["players"] as int)


func _my_team() -> int:
	return _team(Session.my_seat)


func _sides() -> PackedInt32Array:
	var count := EscobaRules.side_count(view["players"] as int)
	var sides := PackedInt32Array()
	for offset in count:
		sides.append((_my_team() + offset) % count)
	return sides


func _side_name(side: int) -> String:
	if view["players"] == 4:
		return tr("US" if side == _my_team() else "THEM")
	return seat_name(side)


func _results() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	results.assign(view["results"] as Array)
	return results


func _tallies() -> Array[Dictionary]:
	var piles: Array[Dictionary] = []
	piles.assign(view["piles"] as Array)
	return EscobaScoring.tally_piles(piles, view["players"] as int)


func _score_head() -> Array[String]:
	var head: Array[String] = ["HAND_TITLE"]
	for side in _sides():
		head.append(_side_name(side))
	return head


func _score_rows() -> Array[Array]:
	var results := _results()
	var rows: Array[Array] = []
	for index in results.size():
		rows.append(_score_row(str(index + 1), results[index]["points"] as PackedInt32Array))
	if not (view["round_over"] or view["over"]):
		var live := EscobaScoring.score_tallies(_tallies())
		rows.append(_score_row(tr("HAND_LIVE"), live["points"] as PackedInt32Array))
	rows.append(_score_row(tr("TOTAL"), EscobaScoring.totals(results, view["players"] as int)))
	return rows


func _score_row(title: String, points: PackedInt32Array) -> Array:
	var row: Array = [title]
	for side in _sides():
		row.append(points[side])
	return row


func _highlighted_row(rows: Array[Array]) -> int:
	return rows.size() - 1


func _score_note() -> String:
	return tr("LIVE_NOTE")


func _score_extra(content: VBoxContainer) -> void:
	content.add_child(OxLabel.create(_taken_title()))
	_add_taken(content)


func _taken_title() -> String:
	return "MY_PILE_PAIR" if view["players"] == 4 else "MY_PILE"


func _show_taken() -> void:
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	_add_taken(content)
	show_panel(_taken_title(), content)


func _add_taken(content: VBoxContainer) -> void:
	var tally := _tallies()[_my_team()]
	var head: Array[String] = ["COUNT_CARDS", "COUNT_OROS", "COUNT_SEVENS", "COUNT_ESCOBAS"]
	var counts := [tally["cards"], tally["oros"], tally["sevens"], tally["escobas"]]
	content.add_child(OxScoreTable.create(head, [counts]))
	var cards := _taken_cards(view)
	if cards.is_empty():
		content.add_child(OxLabel.create("PILE_EMPTY", &"OxMuted", true))
		return
	content.add_child(OxCardRow.create(cards))


func _recent_plays() -> Array[String]:
	var plays: Array[String] = []
	var moves: Array[Dictionary] = view["moves"]
	for move: Dictionary in moves:
		var text := _describe(move)
		if not text.is_empty():
			plays.push_front(text)
	return plays.slice(0, RECENT)


func _describe(move: Dictionary) -> String:
	if move["type"] == &"deal":
		return ""
	var key := "MOVE_LEFTOVER"
	var cards: PackedInt32Array = move.get("cards", PackedInt32Array())
	var facts := {"name": seat_name(move["seat"] as int), "number": cards.size()}
	match move["type"]:
		&"play":
			var captured: PackedInt32Array = move["captured"]
			key = "MOVE_DROP" if captured.is_empty() else "MOVE_TAKE"
			facts["number"] = captured.size() + 1
			facts["card"] = OxCard.describe(move["card"] as int)
		&"soplar":
			key = "MOVE_BLOW"
		&"real_hand", &"real_table":
			key = "MOVE_REAL"
	if move["seat"] == Session.my_seat:
		key += "_YOU"
	return tr(key).format(facts)


func _round_title() -> String:
	return tr("HAND_OVER").format({"round": view["round"]})


func _won_round() -> bool:
	var points: PackedInt32Array = _results()[-1]["points"]
	return points[_my_team()] == Array(points).max()


func _round_content() -> Control:
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	var last := _results()[-1]
	for side in _sides():
		var parts: Array[String] = []
		var breakdown: Dictionary = last["breakdown"][side]
		for part: String in breakdown:
			if breakdown[part] > 0:
				parts.append("%s %d" % [tr("PART_%s" % part.to_upper()), breakdown[part]])
		var detail := tr("NO_POINTS") if parts.is_empty() else ", ".join(parts)
		var gained := OxLabel.literal("+%d" % last["points"][side], &"OxGoldTitle")
		content.add_child(OxListRow.create(null, _side_name(side), detail, gained))
		content.add_child(HSeparator.new())
	content.add_child(_score_table())
	return content
