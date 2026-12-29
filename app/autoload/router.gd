extends Node

const SCREENS: Dictionary[StringName, String] = {
	&"welcome": "res://app/screens/welcome/welcome_screen.tscn",
	&"home": "res://app/screens/home/home_screen.tscn",
	&"settings": "res://app/screens/settings/settings_screen.tscn",
	&"setup": "res://app/screens/setup/setup_screen.tscn",
	&"rules": "res://app/screens/rules/rules_screen.tscn",
	&"history": "res://app/screens/history/history_screen.tscn",
	&"local": "res://app/screens/local/local_screen.tscn",
	&"scan": "res://app/screens/scan/scan_screen.tscn",
	&"connect": "res://app/screens/connect/connect_screen.tscn",
	&"lobby": "res://app/screens/lobby/lobby_screen.tscn",
	&"brisca_table": "res://app/table/games/brisca_table.tscn",
	&"result": "res://app/screens/result/result_screen.tscn",
}

const BACK_REPEAT_MS := 250

var game := &"brisca"
var mode := &"bots"
var _last_back := -BACK_REPEAT_MS
var _stack: Array[StringName] = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_request_back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_request_back()


func start() -> void:
	reset(&"welcome" if Settings.text(&"player_name").is_empty() else &"home")


func current() -> StringName:
	return &"" if _stack.is_empty() else _stack[-1]


func go(screen: StringName) -> void:
	_stack.append(screen)
	_show()


func go_game(screen: StringName, game_id: StringName) -> void:
	game = game_id
	go(screen)


func open_lobby() -> void:
	_stack.assign([&"home", &"lobby"])
	_show()


func open_table() -> void:
	game = Session.game()
	_stack.assign([&"home", StringName("%s_table" % game)])
	_show()


func reset(screen: StringName) -> void:
	_stack.assign([screen])
	_show()


func back() -> void:
	if _stack.size() > 1:
		_stack.pop_back()
		_show()
	elif OS.has_feature("android"):
		get_tree().quit()


func _request_back() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_back < BACK_REPEAT_MS:
		return
	_last_back = now
	var screen := get_tree().current_scene as OxScreen
	if screen == null or not screen.handle_back():
		back()


func _show() -> void:
	get_tree().change_scene_to_file.call_deferred(SCREENS[current()])
