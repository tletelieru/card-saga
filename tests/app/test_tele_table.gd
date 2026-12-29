class_name TestTeleTable
extends TableSuite


func test_drawing_needs_two_taps() -> void:
	var table := await _open(2, false, &"tele")
	await _until_my_turn(table)
	var deck: OxDeckPile = table.get(&"deck")
	var before := (Session.view()["hand"] as PackedInt32Array).size()
	deck.pressed.emit()
	assert_bool(Session.view()["drawn"]).is_false()
	deck.pressed.emit()
	assert_bool(Session.view()["drawn"]).is_true()
	assert_int((Session.view()["hand"] as PackedInt32Array).size()).is_equal(before + 1)


func test_a_card_cannot_leave_before_drawing() -> void:
	var table := await _open(2, false, &"tele")
	await _until_my_turn(table)
	var card: int = (Session.view()["hand"] as PackedInt32Array)[0]
	table.call(&"_on_card_confirmed", card)
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_true()
	assert_str((table.get(&"_status") as Label).text).is_equal(table.tr("MUST_DRAW"))
	assert_bool((table.get(&"_drop") as OxButton).disabled).is_true()


func test_going_out_without_sets_only_explains_why() -> void:
	var table := await _open(2, false, &"tele")
	await _until_my_turn(table)
	await _play_first_legal(table)
	await _until_my_turn(table)
	var out: OxButton = table.get(&"_out")
	assert_bool(out.disabled).is_true()
	var card: int = (Session.view()["hand"] as PackedInt32Array)[0]
	_card_node(table.get(&"hand") as OxHand, card).pressed.emit()
	assert_bool(out.disabled).is_false()
	out.pressed.emit()
	assert_bool(Session.view()["round_over"]).is_false()
	assert_str((table.get(&"_status") as Label).text).is_equal(table.tr("NOT_SETS"))
	(table.get(&"discards") as OxDiscardPile).pressed.emit()
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_false()


func test_the_last_round_is_shown_before_the_result() -> void:
	var table := await _open(4, false, &"tele")
	for step in 60000:
		var view := Session.view()
		if view["over"]:
			break
		if view["round_over"]:
			Session.submit({"type": MatchHost.NEXT})
		elif view["turn"] == 0 and not (view["legal"] as Array).is_empty():
			Session.submit(view["legal"][0] as Dictionary)
		await get_tree().process_frame
	assert_bool(Session.view()["over"]).is_true()
	for frame in 600:
		if _dialogs(table) == 1:
			break
		await get_tree().process_frame
	assert_int(_dialogs(table)).is_equal(1)
	assert_int((Session.view()["results"] as Array).size()).is_greater(1)


func test_everyone_sees_who_holds_the_trump() -> void:
	var table := await _open(4, false, &"tele")
	await _until_my_turn(table)
	var trump: int = table.view["trump"]
	var badges: Dictionary = table.get(&"_badges")
	var before := table.view
	table.view = before.duplicate(true)
	table.view["trump_on_table"] = false
	table.view["taken"] = [
		PackedInt32Array(), PackedInt32Array(), PackedInt32Array([trump]), PackedInt32Array()
	]
	table._render()
	assert_int((badges[2] as OxSeatBadge).open_card()).is_equal(trump)
	assert_int((badges[1] as OxSeatBadge).open_card()).is_equal(OxOpponentHand.NO_CARD)
	table.leave_hand(2, trump)
	assert_int((badges[2] as OxSeatBadge).open_card()).is_equal(OxOpponentHand.NO_CARD)
	table.view = before
