class_name TestFlights
extends TableSuite

const NEAR := Vector2(0.6, 0.6)


func test_a_card_grows_or_shrinks_into_its_place() -> void:
	OxMotion.reduced = false
	var layer: Control = auto_free(Control.new())
	add_child(layer)
	layer.position = Vector2(30, 40)
	var small := Rect2(Vector2(12, 300), OxOpponentHand.BACK)
	var large := Rect2(Vector2(200, 90), OxCard.NORMAL)
	for path: Array in [[small, large], [large, small]]:
		var card := OxCard.create(CardCode.make(0, 1))
		OxCardFlight.fly(layer, card, path[0] as Rect2, path[1] as Rect2)
		_same_place(card.get_global_rect(), path[0] as Rect2)
		await get_tree().create_timer(OxMotion.TRAVEL + 0.15).timeout
		_same_place(card.get_global_rect(), path[1] as Rect2)


func test_a_card_drawn_lands_where_the_hand_keeps_it() -> void:
	var table := await _open(2, false, &"tele")
	await _until_my_turn(table)
	Session.paused = true
	OxMotion.reduced = false
	var card := 0
	while table.hand.cards().has(card) or CardCode.rank(card) == 0:
		card += 1
	var count := table.hand.cards().size()
	await table.hand.receive(card, table._table_deck().top_rect())
	var node := _card_node(table.hand, card)
	_same_place(node.get_global_rect(), table.hand.slot_rect(count, count + 1))
	assert_vector(node.scale).is_equal(Vector2.ONE)


func test_the_cards_of_a_deal_land_in_their_final_place() -> void:
	for game: StringName in GameRegistry.ids():
		var players := GameRegistry.module(game).seat_options()[0]
		var table := await _open(players, false, game)
		await _until_my_turn_or_round_end(table)
		var total := table._cards_each()
		await table._deal(Session.view())
		assert_int(table.hand.expected).is_equal(0)
		var last := table._deal_place(Session.my_seat, total - 1)
		var cards := _cards(table.hand)
		if cards.size() == total:
			_same_place(cards[-1].get_global_rect(), last)
		_host.queue_free()
		await get_tree().process_frame


func test_the_last_card_of_a_round_stays_face_down() -> void:
	var covered := {}
	for game: StringName in [&"carioca", &"tele"]:
		var table: OxDrawTable = await _open(2, false, game)
		var bot := GameRegistry.module(game).create_bot(&"easy")
		for step in 3000:
			var view := Session.view()
			if view["round_over"] or view["over"]:
				break
			var legal: Array[Dictionary] = view["legal"]
			if not legal.is_empty():
				Session.submit(bot.choose(view, legal, step, 0))
			await get_tree().process_frame
		await _until_round_dialog(table)
		covered[game] = table._is_covered(Session.view())
		assert_bool(table.discards.covered).is_equal(covered[game] as bool)
		var shown: Array[OxCard] = table.discards.get(&"_shown")
		assert_bool(shown[-1].face_up).is_equal(not covered[game])
		_host.queue_free()
		await get_tree().process_frame
	assert_bool(covered[&"tele"] as bool).is_true()
	assert_bool(covered[&"carioca"] as bool).is_true()


func _until_round_dialog(table: OxTableScreen) -> void:
	for frame in 1000:
		if _dialogs(table) > 0:
			return
		await get_tree().process_frame
	fail("The round never ended")


func _same_place(found: Rect2, wanted: Rect2) -> void:
	assert_vector(found.position).is_equal_approx(wanted.position, NEAR)
	assert_vector(found.size).is_equal_approx(wanted.size, NEAR)


func test_a_long_round_end_keeps_its_button_on_the_screen() -> void:
	OxMotion.reduced = false
	for space: Vector2i in [PHONE, Vector2i(360, 640)]:
		for won: bool in [true, false]:
			_host = SubViewport.new()
			_host.size = space
			add_child(_host)
			var content := VBoxContainer.new()
			for row in 14:
				content.add_child(OxListRow.create(null, "Bot %d" % row, "No cards left"))
			var next := OxButton.create("NEXT_ROUND", Callable(), OxButton.Kind.PRIMARY)
			var dialog := OxDialog.with_content("A long title for a round", content, [next])
			_host.add_child(dialog)
			dialog.show_outcome(won)
			await get_tree().create_timer(0.7).timeout
			var box := (dialog.get(&"_box") as Control).get_global_rect()
			assert_bool(Rect2(Vector2.ZERO, space).encloses(box)).is_true()
			assert_bool(box.encloses(next.get_global_rect())).is_true()
			_host.queue_free()
			await get_tree().process_frame
