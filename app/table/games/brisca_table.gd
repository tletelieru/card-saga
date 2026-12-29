extends OxTableScreen

const LAST_CARDS := 3
const SUIT_ORDER := 4

var trick_hold := 0.9
var _trick := OxTrickArea.new()
var _knock: OxButton
var _tricks: OxButton


func _build_area() -> Control:
	return _trick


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
	var trick := _cards_on_table(after)
	var cards: PackedInt32Array = trick["cards"]
	var card := cards[(before["current"] as PackedInt32Array).size()]
	var from := hand.card_center(card) if seat == Session.my_seat else anchor(seat)
	if seat == Session.my_seat:
		hand.set_cards(after["hand"] as PackedInt32Array, _sorter())
	OxSfx.play(&"card")
	await _trick.play(place_of(seat), card, from)
	var cantos: Array[Dictionary] = after["cantos"]
	if cantos.size() > (before["cantos"] as Array).size():
		OxSfx.play(&"knock")
		var text := tr("CANTO_CALL").format(
			{"name": seat_name(seat), "points": cantos[-1]["points"]}
		)
		await OxCallout.announce(area, text)
	if not trick["done"]:
		return
	_mark_best(cards, trick["leader"] as int)
	await OxMotion.pause(self, trick_hold)
	await _trick.collect(anchor(trick["winner"] as int))


func _render() -> void:
	var trump: int = view["trump"]
	header.set_card(OxCard.create(trump, OxCard.SMALL))
	header.set_texts(
		tr("TRUMP").format({"suit": tr(OxCard.SUITS[CardCode.suit(trump)])}), _trump_holder(trump)
	)
	var cards: PackedInt32Array = view["current"]
	var shown: Dictionary[OxTrickArea.Place, int] = {}
	for index in cards.size():
		shown[place_of(_seat_of(index))] = cards[index]
	_trick.show_cards(shown)
	_mark_best(cards, view["leader"] as int)
	_knock.disabled = not my_turn()
	var dimmed: Array[int] = []
	if Session.hints and my_turn():
		dimmed.assign(
			Array(hand.cards()).filter(func(card: int) -> bool: return not _allowed(card))
		)
	hand.dim(dimmed)


func _seat_detail(seat: int) -> String:
	return tr("POINTS").format({"points": view["score"]["points"][seat]})


func _turn_text() -> String:
	return tr("TAP_AGAIN") if hand.selected >= 0 else tr("YOUR_TURN")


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


func _recent_plays() -> Array[String]:
	var plays: Array[String] = []
	var tricks: Array[Dictionary] = view["tricks"]
	var groups: Array[Dictionary] = tricks.slice(-1)
	groups.append({"leader": view["leader"], "cards": view["current"]})
	for group in groups:
		var cards: PackedInt32Array = group["cards"]
		for index in cards.size():
			var seat: int = (group["leader"] + index) % view["players"]
			var key := "YOU_PLAYED" if seat == Session.my_seat else "PLAYED"
			plays.push_front(
				tr(key).format({"name": seat_name(seat), "card": OxCard.describe(cards[index])})
			)
	return plays.slice(0, RECENT)


func _on_card_selected(_card: int) -> void:
	if my_turn():
		set_status(tr("TAP_AGAIN"))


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
	Session.submit({"type": &"play", "card": card, "golpe": knock})


func _explain() -> String:
	var lead := CardCode.suit((view["current"] as PackedInt32Array)[0])
	var trump := CardCode.suit(view["trump"] as int)
	var rule := BriscaRules.requirement(
		BriscaRules.to_indexes(view["hand"] as PackedInt32Array),
		BriscaRules.to_indexes(view["current"] as PackedInt32Array),
		trump
	)
	return tr("MUST_%s" % String(rule).to_upper()).format(
		{"lead": tr(OxCard.SUITS[lead]), "trump": tr(OxCard.SUITS[trump])}
	)


func _on_sort() -> void:
	hand.sort(_sorter())


func _show_tricks() -> void:
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 6)
	var tricks: Array[Dictionary] = view["tricks"]
	for index in tricks.size():
		if tricks[index]["winner"] != Session.my_seat:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		var number := OxLabel.literal(str(index + 1), &"OxMuted")
		number.size_flags_horizontal = Control.SIZE_FILL
		number.custom_minimum_size.x = 26
		row.add_child(number)
		var points := 0
		for card: int in tricks[index]["cards"]:
			row.add_child(OxCard.create(card, OxCard.SMALL))
			points += BriscaRules.POINTS[BriscaRules.to_index(card) % BriscaRules.PER_SUIT]
		var total := OxLabel.literal(tr("POINTS").format({"points": points}))
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(total)
		content.add_child(row)
	if content.get_child_count() == 0:
		content.add_child(OxLabel.create("NO_TRICKS", &"OxMuted", true))
	show_panel("MY_TRICKS", content)


func _allowed(card: int) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(func(action: Dictionary) -> bool: return action["card"] == card)


func _can_knock(card: int) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(
		func(action: Dictionary) -> bool: return action["card"] == card and action["golpe"]
	)


func place_of(seat: int) -> OxTrickArea.Place:
	var players: int = view["players"]
	return OxTrickArea.place_of(posmod(seat - Session.my_seat, players), players)


func _seat_of(index: int) -> int:
	return (view["leader"] + index) % view["players"]


func _cards_on_table(after: Dictionary) -> Dictionary:
	var tricks: Array[Dictionary] = after["tricks"]
	if tricks.size() > (view["tricks"] as Array).size():
		var last := tricks[-1]
		return {
			"cards": last["cards"], "done": true, "winner": last["winner"], "leader": last["leader"]
		}
	return {"cards": after["current"], "done": false, "leader": after["leader"]}


func _mark_best(cards: PackedInt32Array, leader: int) -> void:
	if not Session.hints or cards.is_empty():
		_trick.mark_best(-1)
		return
	var trump := CardCode.suit(view["trump"] as int)
	var seat := leader + BriscaRules.best_of(BriscaRules.to_indexes(cards), trump)
	_trick.mark_best(place_of(seat % (view["players"] as int)))


func _trump_holder(trump: int) -> String:
	if (view["hand"] as PackedInt32Array).has(trump):
		return tr("TRUMP_MINE")
	var played: Array[PackedInt32Array] = [view["current"]]
	for trick: Dictionary in view["tricks"]:
		played.append(trick["cards"] as PackedInt32Array)
	if played.any(func(cards: PackedInt32Array) -> bool: return cards.has(trump)):
		return tr("TRUMP_PLAYED")
	return tr("TRUMP_HELD").format({"name": seat_name(view["dealer"] as int)})
