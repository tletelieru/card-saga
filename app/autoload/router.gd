extends Node

const SCREENS: Dictionary[StringName, String] = {
	&"welcome": "res://app/screens/welcome/welcome_screen.tscn",
	&"home": "res://app/screens/home/home_screen.tscn",
	&"settings": "res://app/screens/settings/settings_screen.tscn",
}

var _stack: Array[StringName] = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		back()


func start() -> void:
	reset(&"welcome" if Settings.text(&"player_name").is_empty() else &"home")


func current() -> StringName:
	return &"" if _stack.is_empty() else _stack[-1]


func go(screen: StringName) -> void:
	_stack.append(screen)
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


func _show() -> void:
	get_tree().change_scene_to_file.call_deferred(SCREENS[current()])
