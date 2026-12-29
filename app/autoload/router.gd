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
	&"access": "res://app/screens/access/access_screen.tscn",
	&"online": "res://app/screens/online/online_screen.tscn",
	&"lobby": "res://app/screens/lobby/lobby_screen.tscn",
	&"brisca_table": "res://app/table/games/brisca_table.tscn",
	&"trebol_table": "res://app/table/games/trebol_table.tscn",
	&"escoba_table": "res://app/table/games/escoba_table.tscn",
	&"tele_table": "res://app/table/games/tele_table.tscn",
	&"carioca_table": "res://app/table/games/carioca_table.tscn",
	&"one_table": "res://app/table/games/one_table.tscn",
	&"result": "res://app/screens/result/result_screen.tscn",
}

const BACK_REPEAT_MS := 250

var game := &"brisca"
var mode := &"bots"
var _last_back := -BACK_REPEAT_MS
var _changing := false
var _stack: Array[StringName] = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_request_back()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_check_link.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_request_back()


func start() -> void:
	Lobby.scanned = IncomingLink.take()
	if Settings.text(&"player_name").is_empty():
		reset(&"welcome")
	else:
		enter()


func enter() -> void:
	if Lobby.scanned == null:
		reset(&"home")
	elif Lobby.scanned.is_online():
		open_online()
	else:
		_stack.assign([&"home", &"local"])
		_show()


func open_online() -> void:
	var link := Lobby.scanned
	var known := link == null or link.server == ServerLogin.address
	_stack.assign([&"home", &"online" if known and ServerLogin.is_ready() else &"access"])
	_show()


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


func _check_link() -> void:
	if current() == &"" or current() == &"welcome":
		return
	var link := IncomingLink.take()
	if link == null or Lobby.is_active() or Session.is_active():
		return
	Lobby.scanned = link
	enter()


func _request_back() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_back < BACK_REPEAT_MS:
		return
	_last_back = now
	var screen := get_tree().current_scene as OxScreen
	if screen == null or not screen.handle_back():
		back()


func _show() -> void:
	if not _changing:
		_changing = true
		_change.call_deferred()


func _change() -> void:
	_changing = false
	get_tree().change_scene_to_file(SCREENS[current()])
