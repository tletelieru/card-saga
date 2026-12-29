class_name OxTrickTable
extends OxTableScreen

var trick_hold := 1.2
var _trick := OxTrickArea.new()


func _build_area() -> Control:
	return _trick


func _best_of(_cards: PackedInt32Array) -> int:
	return 0


func _points_of(_card: int) -> int:
	return 0


func _trick_points(points: int) -> int:
	return points


func _play_card(before: Dictionary, after: Dictionary) -> void:
	var seat: int = before["turn"]
	var cards: PackedInt32Array = _cards_on_table(after)["cards"]
	var card := cards[(before["current"] as PackedInt32Array).size()]
	var from := hand.card_center(card) if seat == Session.my_seat else anchor(seat)
	if seat == Session.my_seat:
		hand.set_cards(after["hand"] as PackedInt32Array, _sorter())
	OxSfx.play(&"card")
	await _trick.play(place_of(seat), card, from)


func _collect_trick(after: Dictionary) -> void:
	var trick := _cards_on_table(after)
	if not trick["done"]:
		return
	_mark_best(trick["cards"] as PackedInt32Array, trick["leader"] as int)
	await OxMotion.pause(self, trick_hold)
	await _trick.collect(anchor(trick["winner"] as int))


func _show_trick() -> void:
	var cards: PackedInt32Array = view["current"]
	var shown: Dictionary[OxTrickArea.Place, int] = {}
	for index in cards.size():
		shown[place_of(_seat_of(index))] = cards[index]
	_trick.show_cards(shown)
	_mark_best(cards, view["leader"] as int)
	var dimmed: Array[int] = []
	if Session.hints and my_turn():
		dimmed.assign(
			Array(hand.cards()).filter(func(card: int) -> bool: return not _allowed(card))
		)
	hand.dim(dimmed)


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
			points += _points_of(card)
		var total := OxLabel.literal(tr("POINTS").format({"points": _trick_points(points)}))
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(total)
		content.add_child(row)
	if content.get_child_count() == 0:
		content.add_child(OxLabel.create("NO_TRICKS", &"OxMuted", true))
	show_panel("MY_TRICKS", content)


func _allowed(card: int) -> bool:
	var legal: Array[Dictionary] = view["legal"]
	return legal.any(func(action: Dictionary) -> bool: return action["card"] == card)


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
	var seat := leader + _best_of(cards)
	_trick.mark_best(place_of(seat % (view["players"] as int)))


func _on_sort() -> void:
	hand.sort(_sorter())


func _turn_text() -> String:
	return tr("TAP_AGAIN") if hand.selected >= 0 else tr("YOUR_TURN")


func _on_card_selected(_card: int) -> void:
	if my_turn():
		set_status(tr("TAP_AGAIN"))
