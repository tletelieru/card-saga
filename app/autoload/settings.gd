extends Node

signal changed

const VERSION := 1
const SECTION := "settings"
const THEMES: Array[StringName] = [&"system", &"light", &"dark"]
const LANGUAGES: Array[String] = ["es", "en"]
const NAME_LENGTH := 14
const DEFAULTS: Dictionary[StringName, Variant] = {
	&"player_name": "",
	&"language": "",
	&"theme": 0,
	&"text_size": 0,
	&"pixel_font": true,
	&"music": true,
	&"effects": true,
	&"vibration": true,
	&"color_symbols": false,
	&"reduced_motion": false,
	&"setups": {},
}

var path := "user://settings.cfg"
var _values: Dictionary[StringName, Variant] = DEFAULTS.duplicate()
var _system_dark := false


func _ready() -> void:
	_system_dark = DisplayServer.is_dark_mode()
	load_file()
	_apply()


func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_IN:
		return
	var dark := DisplayServer.is_dark_mode()
	if dark != _system_dark:
		_system_dark = dark
		changed.emit()


func value(key: StringName) -> Variant:
	return _values[key]


func flag(key: StringName) -> bool:
	return _values[key]


func index(key: StringName) -> int:
	return _values[key]


func text(key: StringName) -> String:
	return _values[key]


func update(key: StringName, new_value: Variant) -> void:
	if not DEFAULTS.has(key) or typeof(new_value) != typeof(DEFAULTS[key]):
		push_error("Invalid setting: %s" % key)
		return
	if _values[key] == new_value:
		return
	_values[key] = _clean(key, new_value)
	save_file()
	_apply()
	changed.emit()


func language() -> String:
	var chosen := text(&"language")
	if chosen in LANGUAGES:
		return chosen
	return "es" if OS.get_locale_language() == "es" else "en"


func is_dark() -> bool:
	match THEMES[index(&"theme")]:
		&"light":
			return false
		&"dark":
			return true
	return _system_dark


func build_theme(game: StringName = GamePalettes.HUB) -> Theme:
	var dark := is_dark()
	return ThemeBuilder.build(
		GamePalettes.accent(game, dark),
		dark,
		Tokens.TEXT_SCALES[index(&"text_size")],
		flag(&"pixel_font")
	)


func load_file() -> void:
	_values = DEFAULTS.duplicate()
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK or file.get_value(SECTION, "version", 0) != VERSION:
		SafeFile.set_aside(path)
		return
	for key: StringName in DEFAULTS:
		var stored: Variant = file.get_value(SECTION, key, DEFAULTS[key])
		if typeof(stored) == typeof(DEFAULTS[key]):
			_values[key] = _clean(key, stored)


func save_file() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", VERSION)
	for key: StringName in _values:
		file.set_value(SECTION, key, _values[key])
	var error := SafeFile.write_text(path, file.encode_to_text())
	if error != OK:
		push_error("Settings not saved: %s" % error_string(error))


func _clean(key: StringName, raw: Variant) -> Variant:
	match key:
		&"player_name":
			return (raw as String).strip_edges().left(NAME_LENGTH)
		&"theme":
			return clampi(raw as int, 0, THEMES.size() - 1)
		&"text_size":
			return clampi(raw as int, 0, Tokens.TEXT_SCALES.size() - 1)
	return raw


func _apply() -> void:
	OxMotion.reduced = flag(&"reduced_motion")
	TranslationServer.set_locale(language())
