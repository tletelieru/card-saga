class_name TableSuite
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


func _until_my_turn_or_round_end(table: OxTableScreen) -> bool:
	for frame in 3000:
		if table.my_turn():
			return true
		if Session.view().get("round_over", false):
			return false
		await get_tree().process_frame
	fail("The table stopped")
	return false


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
