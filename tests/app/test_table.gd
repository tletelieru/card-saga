class_name TestTable
extends GdUnitTestSuite

const TABLE := "res://app/table/games/%s_table.tscn"
const PHONE := Vector2i(390, 844)

var _before: Dictionary
var _host: SubViewport


func before() -> void:
	_before = (Settings.get(&"_values") as Dictionary).duplicate()
	SavedMatch.path = "user://test_table_match.save"
	HistoryStore.path = "user://test_table_history.json"


func after() -> void:
	Session.leave()
	SavedMatch.clear()
	if FileAccess.file_exists(HistoryStore.path):
		DirAccess.remove_absolute(HistoryStore.path)
	SavedMatch.path = "user://match.save"
	HistoryStore.path = "user://history.json"
	Settings.set(&"_values", _before)
	Settings.call(&"_apply")


func before_test() -> void:
	var values: Dictionary = Settings.get(&"_values")
	values.merge(
		{&"reduced_motion": true, &"music": false, &"effects": false, &"player_name": "Nico"}, true
	)
	Settings.call(&"_apply")


func after_test() -> void:
	if is_instance_valid(_host):
		_host.queue_free()
	Session.leave()


func test_the_zones_do_not_move_between_turns() -> void:
	for game: StringName in GameRegistry.ids():
		for players in GameRegistry.module(game).seat_options():
			var table := await _open(players, false, game)
			var start := _zones(table)
			for turn in 6:
				await _play_first_legal(table)
				assert_array(_zones(table)).is_equal(start)
			_host.queue_free()
			await get_tree().process_frame


func test_a_card_needs_two_taps() -> void:
	var table := await _open(4, false)
	await _until_my_turn(table)
	var hand: OxHand = table.get(&"hand")
	var card: int = Session.view()["legal"][0]["card"]
	var node := _card_node(hand, card)
	node.pressed.emit()
	assert_int(hand.selected).is_equal(card)
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_true()
	node.pressed.emit()
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_false()


func test_an_illegal_card_explains_why_and_stays() -> void:
	var table := await _open(4, false)
	for turn in 9:
		await _until_my_turn(table)
		var view := Session.view()
		var legal: Array[Dictionary] = view["legal"]
		var allowed := legal.map(func(action: Dictionary) -> int: return action["card"])
		for card in view["hand"] as PackedInt32Array:
			if card in allowed:
				continue
			table.call(&"_on_card_confirmed", card)
			assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_true()
			var status: Label = table.get(&"_status")
			assert_str(String(status.theme_type_variation)).is_equal("OxBad")
			assert_str(status.text).is_not_empty()
			return
		await _play_first_legal(table)
	fail("No illegal card came up")


func test_the_hand_shows_no_help_unless_asked() -> void:
	for hints: bool in [false, true]:
		var table := await _open(4, hints)
		var dimmed := 0
		for turn in 7:
			await _until_my_turn(table)
			for card: OxCard in _cards(table.get(&"hand") as OxHand):
				dimmed += int(card.dimmed)
			await _play_first_legal(table)
		assert_bool(dimmed > 0).is_equal(hints)
		_host.queue_free()
		await get_tree().process_frame


func test_a_saved_match_opens_where_it_was() -> void:
	var table := await _open(4, true)
	await _play_first_legal(table)
	await _until_my_turn(table)
	var before := var_to_str(Session.view())
	Session.leave()
	_host.queue_free()
	assert_bool(Session.is_active()).is_false()
	assert_bool(Session.resume()).is_true()
	assert_str(var_to_str(Session.view())).is_equal(before)
	assert_bool(Session.hints).is_true()


func test_back_opens_and_then_closes_the_exit_question() -> void:
	var table := await _open(4, false)
	table.handle_back()
	assert_int(_dialogs(table)).is_equal(1)
	table.handle_back()
	assert_int(_dialogs(table)).is_equal(0)


func test_one_back_press_received_twice_goes_back_once() -> void:
	var before: Array[StringName] = Router.get(&"_stack").duplicate()
	var stack: Array[StringName] = Router.get(&"_stack")
	stack.assign([&"home", &"settings", &"rules"])
	Router.set(&"_last_back", Time.get_ticks_msec())
	Router.call(&"_request_back")
	assert_int(stack.size()).is_equal(3)
	stack.assign(before)


func test_a_damaged_save_is_set_aside() -> void:
	SafeFile.write_text(SavedMatch.path, "not a match")
	assert_dict(SavedMatch.read()).is_empty()
	assert_bool(FileAccess.file_exists(SavedMatch.path)).is_false()
	assert_bool(FileAccess.file_exists(SavedMatch.path + ".bad")).is_true()
	DirAccess.remove_absolute(SavedMatch.path + ".bad")


func test_a_finished_match_goes_to_the_history_once() -> void:
	var before := HistoryStore.read().size()
	Session.start(&"brisca", 3, &"easy", false, 11)
	var host: MatchHost = Session.get(&"_host")
	host.bot_delay_ms = 0
	Session.paused = true
	for step in 20000:
		var view := Session.view()
		if view["over"]:
			break
		var legal: Array[Dictionary] = view["legal"]
		if legal.is_empty():
			host.advance(step)
			OS.delay_usec(50)
		else:
			Session.submit(legal[0])
	assert_int(HistoryStore.read().size()).is_equal(before + 1)
	assert_bool(FileAccess.file_exists(SavedMatch.path)).is_false()
	var entry := HistoryStore.read()[0]
	assert_str(entry["game"] as String).is_equal("brisca")
	assert_int(int(entry["place"])).is_between(1, 3)


func test_escoba_takes_drops_and_never_says_what_adds_up() -> void:
	var table := await _open(2, false, &"escoba")
	await _until_my_turn(table)
	var hand: OxHand = table.get(&"hand")
	var cards: OxTableCards = table.get(&"_cards")
	var take: OxButton = table.get(&"_take")
	var drop: OxButton = table.get(&"_drop")
	assert_bool(take.disabled).is_true()
	assert_bool(drop.disabled).is_true()
	var card: int = (Session.view()["hand"] as PackedInt32Array)[0]
	_card_node(hand, card).pressed.emit()
	assert_bool(drop.disabled).is_false()
	assert_bool(take.disabled).is_true()
	var wrong := _wrong_choice(card)
	cards.choose([wrong])
	assert_bool(take.disabled).is_false()
	take.pressed.emit()
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_true()
	assert_str((table.get(&"_status") as Label).text).is_equal(table.tr("NOT_FIFTEEN"))
	cards.choose(PackedInt32Array())
	drop.pressed.emit()
	assert_bool((Session.view()["hand"] as PackedInt32Array).has(card)).is_false()


func test_escoba_takes_the_chosen_cards() -> void:
	var table := await _open(2, false, &"escoba")
	for turn in 60:
		await _until_my_turn(table)
		for action: Dictionary in Session.view()["legal"]:
			if action["type"] != &"play" or (action["capture"] as PackedInt32Array).is_empty():
				continue
			(table.get(&"hand") as OxHand).selected = action["card"]
			(table.get(&"_cards") as OxTableCards).choose(action["capture"] as PackedInt32Array)
			(table.get(&"_take") as OxButton).pressed.emit()
			var pile: PackedInt32Array = Session.view()["piles"][0]["cards"]
			assert_bool(pile.has(action["card"] as int)).is_true()
			return
		await _play_first_legal(table)
	fail("Nothing could be taken")


func test_a_new_hand_waits_for_the_person() -> void:
	var table := await _open(2, false, &"escoba")
	for step in 4000:
		if Session.view()["round_over"]:
			break
		if table.my_turn():
			Session.submit(Session.view()["legal"][0] as Dictionary)
		await get_tree().process_frame
	for frame in 400:
		if _dialogs(table) == 1:
			break
		await get_tree().process_frame
	assert_int(_dialogs(table)).is_equal(1)
	table.handle_back()
	assert_int(_dialogs(table)).is_equal(2)
	table.handle_back()
	assert_int(_dialogs(table)).is_equal(1)
	assert_int(Session.view()["round"] as int).is_equal(1)
	(table.get(&"_round_dialog") as OxDialog).action.emit(&"next")
	await _until_my_turn(table)
	assert_int(Session.view()["round"] as int).is_equal(2)
	assert_int(_dialogs(table)).is_equal(0)
	assert_int(_cards(table.get(&"hand") as OxHand).size()).is_equal(3)


func test_dominoes_only_lets_you_pass_without_a_move() -> void:
	var table := await _open(3, false, &"trebol")
	var host: MatchHost = Session.get(&"_host")
	for step in 6000:
		if Session.view()["round"] == 6:
			break
		var legal := host.legal_actions(0)
		if Session.view()["round_over"]:
			Session.submit({"type": MatchHost.NEXT})
		elif not legal.is_empty():
			Session.submit(legal[0])
		await get_tree().process_frame
	var action: OxButton = table.get(&"_main_action")
	for turn in 40:
		await _until_my_turn(table)
		var moves := (Session.view()["moves"] as Array).size()
		var can_play: bool = Session.view()["legal"][0]["type"] == &"play"
		assert_bool(action.disabled).is_false()
		action.pressed.emit()
		var passed := (Session.view()["moves"] as Array).size() > moves
		assert_bool(passed).is_equal(not can_play)
		if not can_play:
			return
		await _play_first_legal(table)
	fail("Never had to pass")


func test_many_table_cards_fit() -> void:
	var cards := OxTableCards.new()
	add_child(cards)
	for space: Vector2 in [Vector2(332, 130), Vector2(362, 420)]:
		cards.size = space
		cards.set_cards(PackedInt32Array(range(14)))
		await get_tree().process_frame
		for node in cards.get_children():
			var card := node as OxCard
			(
				assert_bool(Rect2(Vector2.ZERO, space).encloses(Rect2(card.position, card.size)))
				. is_true()
			)
	cards.free()


func _wrong_choice(card: int) -> int:
	for other in Session.view()["table"] as PackedInt32Array:
		if EscobaRules.value(other) + EscobaRules.value(card) != EscobaRules.TARGET:
			return other
	return -1


func _open(players: int, hints: bool, game: StringName = &"brisca") -> OxTableScreen:
	Session.start(game, players, &"easy", hints, 5)
	Session.fresh = false
	var host: MatchHost = Session.get(&"_host")
	host.bot_delay_ms = 0
	host.reaction_scale = 0.0
	host.call(&"_open_window")
	_host = SubViewport.new()
	_host.size = PHONE
	add_child(_host)
	var table: OxTableScreen = (load(TABLE % game) as PackedScene).instantiate()
	table.set(&"trick_hold", 0.0)
	table.set(&"take_hold", 0.0)
	_host.add_child(table)
	for frame in 3:
		await get_tree().process_frame
	return table


func _until_my_turn(table: OxTableScreen) -> void:
	for frame in 3000:
		if table.my_turn():
			return
		await get_tree().process_frame
	fail("My turn never came")


func _play_first_legal(table: OxTableScreen) -> void:
	await _until_my_turn(table)
	var legal: Array[Dictionary] = Session.view()["legal"]
	Session.submit(legal[0])
	await get_tree().process_frame


func _dialogs(table: OxTableScreen) -> int:
	var count := 0
	for child in table.get_children():
		count += int(child is OxDialog and not child.is_queued_for_deletion())
	return count


func _zones(table: OxTableScreen) -> Array[Rect2]:
	var zones: Array[Rect2] = []
	for zone: StringName in [&"header", &"_opponents", &"area", &"actions", &"_status", &"hand"]:
		zones.append((table.get(zone) as Control).get_global_rect())
	return zones


func _card_node(hand: OxHand, card: int) -> OxCard:
	for node in _cards(hand):
		if node.card == card:
			return node
	return null


func _cards(hand: OxHand) -> Array[OxCard]:
	var found: Array[OxCard] = []
	for child in hand.get_children():
		if child is OxCard and not child.is_queued_for_deletion():
			found.append(child as OxCard)
	return found
