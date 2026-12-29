extends OxTrickTable

const LAST_CARDS := 3
const SUIT_ORDER := 4

var _knock: OxButton
var _tricks: OxButton


func _build_actions() -> void:
	_knock = add_action("KNOCK", _on_knock)
	_tricks = add_action("MY_TRICKS", _show_tricks)
	add_action("SORT", _on_sort)


func _music_part(state: Dictionary) -> StringName:
	var mine: PackedInt32Array = state["hand"]
	return &"special" if mine.size() <= LAST_CARDS else &"match"


func _deal_packets() -> PackedInt32Array:
	return BriscaRules.packets(view["players"] as int)


func _sorter() -> Callable:
	var trump := CardCode.suit(view["trump"] as int)
	return func(a: int, b: int) -> bool: return _weight(a, trump) < _weight(b, trump)


func _weight(card: int, trump: int) -> int:
	var suit := CardCode.suit(card)
	var strength := BriscaRules.STRENGTH[BriscaRules.to_index(card) % BriscaRules.PER_SUIT]
	return (SUIT_ORDER if suit == trump else suit) * 100 - strength


func _play_change(before: Dictionary, after: Dictionary) -> void:
	var seat: int = before["turn"]
	await _play_card(before, after)
	var cantos: Array[Dictionary] = after["cantos"]
	if cantos.size() > (before["cantos"] as Array).size():
		OxSfx.play(&"knock")
		var text := tr("CANTO_CALL").format(
			{"name": seat_name(seat), "points": cantos[-1]["points"]}
		)
		await OxCallout.announce(area, text)
	await _collect_trick(after)


func _render() -> void:
	var trump: int = view["trump"]
	header.set_card(OxCard.create(trump, OxCard.SMALL))
	header.set_texts(
		tr("TRUMP").format({"suit": tr(OxCard.suit_key(CardCode.suit(trump)))}),
		_trump_holder(trump)
	)
	_show_trick()
	_knock.disabled = not my_turn()


func _seat_detail(seat: int) -> String:
	return tr("POINTS").format({"points": view["score"]["points"][seat]})


func _score_head() -> Array[String]:
	return ["PLAYER", "TRICKS", "POINTS_TITLE"]


func _score_rows() -> Array[Array]:
	var rows: Array[Array] = []
	var points: PackedInt32Array = view["score"]["points"]
	for seat in view["players"] as int:
		rows.append([seat_name(seat), view["score"]["tricks"][seat], points[seat]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return rows


func _score_note() -> String:
	var tricks: Array[Dictionary] = view["tricks"]
	return tr("TRICKS_LEFT").format({"number": _most_cards() - tricks.size()})


func _on_card_confirmed(card: int) -> void:
	_try_play(card, false)


func _on_knock() -> void:
	if hand.selected < 0:
		set_status(tr("KNOCK_CHOOSE"), true)
		return
	_try_play(hand.selected, true)


func _try_play(card: int, knock: bool) -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
		return
	if not _allowed(card):
		set_status(_explain(), true)
		return
	if knock and not _can_knock(card):
		set_status(tr("KNOCK_NEEDS"), true)
		return
	submit({"type": &"play", "card": card, "golpe": knock})


func _explain() -> String:
	var lead := CardCode.suit((view["current"] as PackedInt32Array)[0])
	var trump := CardCode.suit(view["trump"] as int)
	var rule := BriscaRules.requirement(
		BriscaRules.to_indexes(view["hand"] as PackedInt32Array),
		BriscaRules.to_indexes(view["current"] as PackedInt32Array),
		trump
	)
	return tr("MUST_%s" % String(rule).to_upper()).format(
		{"lead": tr(OxCard.suit_key(lead)), "trump": tr(OxCard.suit_key(trump))}
	)


func _can_knock(card: int) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(
		func(action: Dictionary) -> bool: return action["card"] == card and action["golpe"]
	)


func _trump_holder(trump: int) -> String:
	if (view["hand"] as PackedInt32Array).has(trump):
		return tr("TRUMP_MINE")
	var played: Array[PackedInt32Array] = [view["current"]]
	for trick: Dictionary in view["tricks"]:
		played.append(trick["cards"] as PackedInt32Array)
	if played.any(func(cards: PackedInt32Array) -> bool: return cards.has(trump)):
		return tr("TRUMP_PLAYED")
	return tr("TRUMP_HELD").format({"name": seat_name(view["dealer"] as int)})


func _best_of(cards: PackedInt32Array) -> int:
	return BriscaRules.best_of(BriscaRules.to_indexes(cards), CardCode.suit(view["trump"] as int))


func _points_of(card: int) -> int:
	return BriscaRules.POINTS[BriscaRules.to_index(card) % BriscaRules.PER_SUIT]
