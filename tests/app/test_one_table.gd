class_name TestOneTable
extends TableSuite

const RED := OneDeck.Hue.RED
const BLUE := OneDeck.Hue.BLUE


func test_a_wild_card_asks_for_the_color() -> void:
	var table := await _open_one()
	var wild := CardCode.make(OneDeck.WILD_SUIT, OneDeck.WILD)
	table.call(&"_on_card_confirmed", wild)
	assert_int(_dialogs(table)).is_equal(1)
	assert_int((Session.view()["discards"] as PackedInt32Array)[-1]).is_not_equal(wild)
	var picker: OxColorPicker = table.find_children("*", "OxColorPicker", true, false)[0]
	(picker.get_child(BLUE) as OxColorSwatch).pressed.emit()
	assert_int((Session.view()["discards"] as PackedInt32Array)[-1]).is_equal(wild)
	assert_int(Session.view()["color"]).is_equal(BLUE)


func test_a_card_that_does_not_match_only_explains_why() -> void:
	var table := await _open_one()
	var before: int = Session.view()["move_count"]
	table.call(&"_on_card_confirmed", CardCode.make(BLUE, 5))
	assert_str(_status_of(table)).is_equal(table.tr("NO_MATCH"))
	assert_int(Session.view()["move_count"]).is_equal(before)


func test_buttons_explain_when_there_is_nothing_to_call() -> void:
	var table := await _open_one()
	var call_one: OxButton = table.get(&"_call")
	var catch_one: OxButton = table.get(&"_catch")
	assert_bool(call_one.disabled).is_false()
	assert_bool(catch_one.disabled).is_false()
	call_one.pressed.emit()
	assert_str(_status_of(table)).is_equal(table.tr("ONE_LATER"))
	catch_one.pressed.emit()
	assert_str(_status_of(table)).is_equal(table.tr("NOBODY_FORGOT"))


func test_calling_one_before_the_second_to_last_card() -> void:
	var red := CardCode.make(RED, 3)
	var table := await _open_one([red, CardCode.make(BLUE, 5)])
	(table.get(&"_call") as OxButton).pressed.emit()
	await _until_my_turn(table)
	assert_int(Session.view()["called"]).is_equal(0)
	assert_str(_status_of(table)).is_equal(table.tr("ONE_SAID"))
	table.call(&"_on_card_confirmed", red)
	assert_int(Session.view()["exposed"]).is_equal(OneState.NOBODY)
	assert_int((Session.view()["hand"] as PackedInt32Array).size()).is_equal(1)


func test_the_deck_needs_two_taps() -> void:
	var table := await _open_one()
	var before := (Session.view()["hand"] as PackedInt32Array).size()
	table.call(&"_on_pile", &"deck")
	assert_int((Session.view()["hand"] as PackedInt32Array).size()).is_equal(before)
	table.call(&"_on_pile", &"deck")
	await _until_my_turn(table)
	assert_int((Session.view()["hand"] as PackedInt32Array).size()).is_equal(before + 1)


func test_a_starting_wild_asks_for_the_color() -> void:
	var table := await _open_one([], true)
	assert_int(_dialogs(table)).is_equal(1)
	var picker: OxColorPicker = table.find_children("*", "OxColorPicker", true, false)[0]
	(picker.get_child(BLUE) as OxColorSwatch).pressed.emit()
	await _until_my_turn(table)
	assert_int(Session.view()["color"]).is_equal(BLUE)
	assert_int(_dialogs(table)).is_equal(0)


func test_nothing_to_play_or_draw_passes_alone() -> void:
	await _open_one()
	var state := _state()
	state.hands[1].append_array(state.deck)
	state.hands[0] = PackedInt32Array([CardCode.make(BLUE, 5)])
	state.deck = PackedInt32Array()
	(Session.get(&"_host") as MatchHost).publish()
	for frame in 600:
		await get_tree().process_frame
		var moves: Array[Dictionary] = Session.view()["moves"]
		if moves.any(func(move: Dictionary) -> bool: return move["type"] == &"pass"):
			return
	fail("The turn was not passed")


func test_a_big_hand_moves_nothing() -> void:
	var table := await _open_one()
	var before := _zones(table)
	var state := _state()
	state.hands[0] = state.deck.slice(0, 28)
	state.deck = state.deck.slice(28)
	(Session.get(&"_host") as MatchHost).publish()
	for frame in 10:
		await get_tree().process_frame
	assert_array(_zones(table)).is_equal(before)
	var hand: OxHand = table.get(&"hand")
	assert_int(_cards(hand).size()).is_equal(28)
	for card in _cards(hand):
		assert_bool(hand.get_global_rect().grow(1.0).encloses(card.get_global_rect())).is_true()


func test_a_callout_is_centered_and_moves_nothing() -> void:
	var table := await _open_one()
	var before := _zones(table)
	OxCallout.announce(table.area, "Bot 5 te pilló, saca una carta")
	for frame in 3:
		await get_tree().process_frame
	assert_array(_zones(table)).is_equal(before)
	var callout: OxCallout = table.area.find_children("*", "OxCallout", true, false)[0]
	var gap := callout.get_global_rect().get_center() - table.area.get_global_rect().get_center()
	assert_float(gap.length()).is_less(2.0)


func test_house_rules_start_the_match_and_stay_in_a_rematch() -> void:
	var chosen := {OneRules.TARGET: 200, OneRules.STACKING: false, OneRules.DRAW_TO_PLAY: true}
	Session.start(&"one", 2, &"easy", false, 5, chosen)
	assert_dict(Session.view()["rules"]).is_equal(chosen)
	Session.rematch()
	assert_dict(Session.view()["rules"]).is_equal(chosen)


func test_the_options_box_writes_the_chosen_values() -> void:
	var values := OneModule.new().clean_options({})
	var box := OxGameOptions.create(&"one", values)
	add_child(box)
	for toggle: OxToggle in box.find_children("*", "OxToggle", true, false):
		toggle.button_pressed = not toggle.button_pressed
	var target: OxSegmented = box.find_children("*", "OxSegmented", true, false)[0]
	target.selection_changed.emit(1)
	assert_dict(values).is_equal(
		{OneRules.TARGET: 200, OneRules.STACKING: false, OneRules.DRAW_TO_PLAY: true}
	)
	box.free()


func _open_one(cards: Array[int] = [], choosing: bool = false) -> OxTableScreen:
	var table := await _open(2, false, &"one")
	var state := _state()
	state.turn = 0
	state.pending = 0
	state.choosing = choosing
	state.hue = RED
	state.discards = PackedInt32Array([CardCode.make(RED, 9)])
	var mine := PackedInt32Array(cards)
	if cards.is_empty():
		mine = PackedInt32Array(
			[
				CardCode.make(RED, 3),
				CardCode.make(BLUE, 5),
				CardCode.make(OneDeck.WILD_SUIT, OneDeck.WILD)
			]
		)
	state.hands[0] = mine
	(Session.get(&"_host") as MatchHost).call(&"_stop_bot")
	(Session.get(&"_host") as MatchHost).publish()
	await _until_my_turn(table)
	return table


func _state() -> OneState:
	return (Session.get(&"_host") as MatchHost).get(&"_state") as OneState


func _status_of(table: OxTableScreen) -> String:
	return (table.get(&"_status") as Label).text
