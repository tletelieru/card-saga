class_name TestCariocaTable
extends TableSuite


func test_the_first_turn_cannot_lay_down() -> void:
	var table := await _open(2, false, &"carioca")
	await _until_my_turn(table)
	var lay: OxButton = table.get(&"_lay")
	assert_bool(lay.disabled).is_true()
	await _play_first_legal(table)
	await _until_my_turn(table)
	lay.pressed.emit()
	assert_str(_status_of(table)).is_equal(table.tr("LAY_LATER"))
	assert_bool((table.get(&"hand") as OxHand).several).is_false()


func test_the_chosen_cards_are_laid_down_and_grow_later() -> void:
	var table := await _open_with_contract()
	var hand: OxHand = table.get(&"hand")
	var lay: OxButton = table.get(&"_lay")
	lay.pressed.emit()
	assert_bool(hand.several).is_true()
	assert_bool(lay.disabled).is_true()
	for card in _cards_of([1, 2]):
		_card_node(hand, card).pressed.emit()
	assert_int(hand.chosen.size()).is_equal(6)
	assert_bool(lay.disabled).is_false()
	lay.pressed.emit()
	await _settle(table)
	assert_int((Session.view()["melds"] as Array).size()).is_equal(2)
	assert_int((Session.view()["hand"] as PackedInt32Array).size()).is_equal(7)
	assert_bool(hand.several).is_false()
	assert_bool(lay.disabled).is_true()
	hand.selected = CardCode.make(3, 1)
	table.call(&"_on_meld", 0, false)
	assert_str(_status_of(table)).is_equal(table.tr("ADD_LATER"))
	table.call(&"_on_card_confirmed", CardCode.make(3, 9))
	await _until_my_turn(table)
	await _play_first_legal(table)
	await _settle(table)
	hand.selected = CardCode.make(3, 8)
	table.call(&"_on_meld", 0, false)
	assert_str(_status_of(table)).is_equal(table.tr("DOES_NOT_FIT"))
	hand.selected = CardCode.make(3, 1)
	table.call(&"_on_meld", 0, false)
	await _settle(table)
	assert_int((Session.view()["melds"][0]["cards"] as PackedInt32Array).size()).is_equal(4)


func test_wrong_cards_only_explain_why_and_cancel_goes_back() -> void:
	var table := await _open_with_contract()
	var hand: OxHand = table.get(&"hand")
	var lay: OxButton = table.get(&"_lay")
	lay.pressed.emit()
	var wrong := _cards_of([1]) + PackedInt32Array([CardCode.make(3, 8), CardCode.make(3, 9)])
	wrong.append(CardCode.make(0, 2))
	for card in wrong:
		_card_node(hand, card).pressed.emit()
	lay.pressed.emit()
	assert_str(_status_of(table)).is_equal(table.tr("NOT_CONTRACT"))
	assert_int((Session.view()["melds"] as Array).size()).is_equal(0)
	(table.get(&"_drop") as OxButton).pressed.emit()
	assert_bool(hand.several).is_false()
	assert_int(hand.chosen.size()).is_equal(0)
	assert_int((Session.view()["hand"] as PackedInt32Array).size()).is_equal(13)


func test_the_card_just_taken_cannot_go_back() -> void:
	var table := await _open(2, false, &"carioca")
	await _until_my_turn(table)
	var card: int = (Session.view()["discards"] as PackedInt32Array)[-1]
	Session.submit({"type": &"draw", "source": &"discard"})
	await _until_my_turn(table)
	table.call(&"_on_card_confirmed", card)
	assert_str(_status_of(table)).is_equal(table.tr("JUST_TOOK"))
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_true()


func test_many_sets_scroll_when_they_do_not_fit() -> void:
	OxCard.use_deck_of(&"carioca")
	var melds: Array[PackedInt32Array] = []
	var owners: Array[String] = []
	for index in 15:
		melds.append(PackedInt32Array(range(2, 7)))
		owners.append("Bot %d" % (index / 3 + 1))
	var board := OxMeldBoard.new()
	add_child(board)
	for space: Vector2 in [Vector2(362, 230), Vector2(140, 110), Vector2(900, 330)]:
		board.size = space
		board.show_melds(melds, owners)
		for frame in 3:
			await get_tree().process_frame
		var boxes: Array[Rect2] = board.get(&"_boxes")
		var canvas: Control = board.get(&"_canvas")
		assert_int(boxes.size()).is_equal(15)
		for index in boxes.size():
			assert_float(boxes[index].end.x).is_less_equal(space.x)
			assert_float(boxes[index].end.y).is_less_equal(canvas.size.y)
			for other in index:
				assert_bool(boxes[index].intersects(boxes[other])).is_false()
	board.free()


func _open_with_contract() -> OxTableScreen:
	var table := await _open(2, false, &"carioca")
	await _until_my_turn(table)
	await _play_first_legal(table)
	await _until_my_turn(table)
	await _play_first_legal(table)
	await _until_my_turn(table)
	var host: MatchHost = Session.get(&"_host")
	var state := host.get(&"_state") as CariocaState
	var hand := _cards_of([1, 2])
	for card: int in [CardCode.make(3, 1), CardCode.make(3, 8), CardCode.make(3, 9)]:
		hand.append(card)
	for rank in 3:
		hand.append(CardCode.make(rank, 11 + rank))
	state.hands[0] = hand
	state.stock[-1] = CardCode.make(0, 4)
	Session.submit({"type": &"draw", "source": &"deck"})
	await _settle(table)
	return table


func _cards_of(ranks: Array[int]) -> PackedInt32Array:
	var cards := PackedInt32Array()
	for rank in ranks:
		for suit in 3:
			cards.append(CardCode.make(suit, rank))
	return cards


func _settle(table: OxTableScreen) -> void:
	for frame in 300:
		await get_tree().process_frame
		if table.my_turn():
			return
	fail("The table did not settle")


func _status_of(table: OxTableScreen) -> String:
	return (table.get(&"_status") as Label).text
