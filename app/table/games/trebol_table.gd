extends OxTrickTable

const SUIT_ORDER: PackedInt32Array = [3, 2, 0, 1]
const TWO_OF_DIAMONDS := 18

var _board := OxDominoBoard.new()
var _main_action: OxButton
var _low_ace := false


func _build_area() -> Control:
	var both := MarginContainer.new()
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_child(_trick)
	both.add_child(_board)
	_show_area(view)
	return both


func _build_actions() -> void:
	_main_action = add_action("MY_TRICKS", _on_main_action)
	add_action("SORT", _on_sort)
	_main_action.text = _action_text(view)


func _action_text(state: Dictionary) -> String:
	return "PASS" if _is_domino(state) else "MY_TRICKS"


func _show_area(state: Dictionary) -> void:
	_low_ace = _is_domino(state)
	_trick.visible = not _low_ace
	_board.visible = _low_ace


func _is_domino(state: Dictionary) -> bool:
	return state["round"] - 1 == TrebolRules.DOMINO


func _music_part(state: Dictionary) -> StringName:
	if _is_domino(state):
		return &"special"
	return &"match" if TrebolRules.SIGNS[state["round"] - 1] > 0 else &"negative"


func _deal_packets() -> PackedInt32Array:
	return TrebolRules.packets(view["players"] as int)


func _start_round(next: Dictionary) -> void:
	_show_area(next)
	_main_action.text = _action_text(next)
	_board.show_board(next["board"] as Array, -1, _removed())
	_set_header(next)
	await super(next)


func _clear_area() -> void:
	_trick.show_cards({})


func _sorter() -> Callable:
	return func(a: int, b: int) -> bool: return _weight(a) < _weight(b)


func _weight(card: int) -> int:
	if _low_ace:
		return card
	var index := FrenchDeck.index_of(card)
	return SUIT_ORDER[CardCode.suit(card)] * 100 - index % FrenchDeck.PER_SUIT


func _play_change(before: Dictionary, after: Dictionary) -> void:
	if _is_domino(before):
		await _show_move(after)
		return
	await _play_card(before, after)
	await _collect_trick(after)


func _show_move(after: Dictionary) -> void:
	var move: Dictionary = after["moves"][-1]
	var seat: int = move["seat"]
	var card: int = move["card"]
	if card == TrebolState.PASS:
		OxSfx.play(&"knock")
		if seat != Session.my_seat:
			await OxCallout.announce(area, tr("PASSED").format({"name": seat_name(seat)}))
		return
	var from := anchor(seat)
	if seat == Session.my_seat:
		from = hand.card_center(card)
		hand.set_cards(after["hand"] as PackedInt32Array, _sorter())
	else:
		lose_card(seat)
	OxSfx.play(&"card")
	var flying := OxCard.create(card, OxCard.SMALL)
	await OxCardFlight.fly(_board, flying, from, _board.center_of(card))
	flying.queue_free()
	_board.show_board(after["board"] as Array, card, _removed())


func _removed() -> int:
	return TWO_OF_DIAMONDS if view["players"] == 3 else -1


func _render() -> void:
	_set_header(view)
	if _is_domino(view):
		_board.show_board(view["board"] as Array, _last_placed(), _removed())
	_show_trick()
	_main_action.disabled = _is_domino(view) and not my_turn()


func _set_header(state: Dictionary) -> void:
	var contract := _contract_key(state["round"] - 1)
	header.set_texts("%d. %s" % [state["round"], tr("PART_%s" % contract)], tr("AIM_%s" % contract))


func _contract_key(index: int) -> String:
	return String(TrebolRules.CONTRACTS[index]).to_upper()


func _last_placed() -> int:
	var moves: Array[Dictionary] = view["moves"]
	for index in range(moves.size() - 1, -1, -1):
		if moves[index]["card"] != TrebolState.PASS:
			return moves[index]["card"]
	return -1


func _seat_detail(seat: int) -> String:
	if _is_domino(view):
		return tr("CARDS_LEFT").format({"number": view["hand_counts"][seat]})
	return _signed(view["live"][seat] as int)


func _signed(points: int) -> String:
	return "+%d" % points if points > 0 else str(points)


func _best_of(cards: PackedInt32Array) -> int:
	return TrebolRules.best_of(FrenchDeck.indexes_of(cards))


func _points_of(card: int) -> int:
	return TrebolRules.card_points(FrenchDeck.index_of(card), view["round"] - 1)


func _trick_points(points: int) -> int:
	return (points + TrebolRules.TRICK) * TrebolRules.SIGNS[view["round"] - 1]


func _on_card_confirmed(card: int) -> void:
	if not my_turn():
		set_status(tr("WAIT_TURN"), true)
	elif _allowed(card):
		submit({"type": &"play", "card": card})
	elif _is_domino(view):
		set_status(tr("DOMINO_NO_FIT"), true)
	else:
		var lead := CardCode.suit((view["current"] as PackedInt32Array)[0])
		set_status(tr("MUST_FOLLOW").format({"lead": tr(OxCard.suit_key(lead))}), true)


func _on_main_action() -> void:
	if not _is_domino(view):
		_show_tricks()
	elif view["legal"][0]["type"] == &"pass":
		submit({"type": &"pass"})
	else:
		set_status(tr("CAN_PLAY"), true)


func _score_head() -> Array[String]:
	var head: Array[String] = ["GAME_TITLE"]
	for seat in view["players"] as int:
		head.append(seat_name(seat))
	return head


func _score_rows() -> Array[Array]:
	var rows: Array[Array] = []
	var results: Array[PackedInt32Array] = view["results"]
	var total: PackedInt32Array = view["score"]["points"]
	for index in TrebolRules.CONTRACTS.size():
		var points := PackedInt32Array()
		if index < results.size():
			points = results[index]
		elif index == view["round"] - 1:
			points = view["live"]
		rows.append(_score_row("PART_%s" % _contract_key(index), points))
	rows.append(_score_row("TOTAL", total))
	return rows


func _score_row(title: String, points: PackedInt32Array) -> Array:
	var row: Array = [title]
	for seat in view["players"] as int:
		row.append(_signed(points[seat]) if seat < points.size() else "")
	return row


func _highlighted_row(rows: Array[Array]) -> int:
	return rows.size() - 1


func _score_note() -> String:
	return tr("LIVE_NOTE")


func _recent_plays() -> Array[String]:
	if not _is_domino(view):
		return super()
	var plays: Array[String] = []
	for move: Dictionary in view["moves"]:
		var mine: bool = move["seat"] == Session.my_seat
		var facts := {"name": seat_name(move["seat"] as int)}
		if move["card"] == TrebolState.PASS:
			plays.push_front(tr("YOU_PASSED" if mine else "PASSED").format(facts))
			continue
		facts["card"] = OxCard.describe(move["card"] as int)
		plays.push_front(tr("YOU_PLAYED" if mine else "PLAYED").format(facts))
	return plays.slice(0, RECENT)


func _round_title() -> String:
	return tr("GAME_OVER_NAME").format({"name": tr("PART_%s" % _contract_key(view["round"] - 1))})


func _won_round() -> bool:
	var points: PackedInt32Array = view["results"][-1]
	return points[Session.my_seat] == Array(points).max()


func _round_content() -> Control:
	return _score_table()
