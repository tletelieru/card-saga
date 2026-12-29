class_name TestScreens
extends GdUnitTestSuite

const SIZES: Array[Vector2] = [Vector2(360, 640), Vector2(390, 844), Vector2(1280, 800)]

const TEST_FILES := "user://test_%s"
const SMALL_BUTTONS: Array[String] = ["EXIT", "SCORES", "RULES"]

var _before: Dictionary


func before() -> void:
	_before = (Settings.get(&"_values") as Dictionary).duplicate()
	SavedMatch.path = TEST_FILES % "match.save"
	HistoryStore.path = TEST_FILES % "history.json"
	RecentTable.path = TEST_FILES % "rooms.cfg"
	_use({&"player_name": "Nico", &"reduced_motion": true, &"music": false, &"effects": false})
	for index in 3:
		HistoryStore.add(
			{
				"at": int(Time.get_unix_time_from_system()) - index * 86400,
				"game": "brisca",
				"mode": "bots",
				"place": index + 1,
				"tied": index == 0,
				"points": 40
			}
		)


func after() -> void:
	Session.quit()
	RecentTable.path = "user://rooms.cfg"
	SavedMatch.clear()
	DirAccess.remove_absolute(HistoryStore.path)
	SavedMatch.path = "user://match.save"
	HistoryStore.path = "user://history.json"
	Settings.set(&"_values", _before)
	Settings.call(&"_apply")


func test_nothing_overflows_in_any_size_text_font_or_language() -> void:
	var problems: Array[String] = []
	for screen: StringName in Router.SCREENS:
		for language: String in Settings.LANGUAGES:
			for pixel: bool in [true, false]:
				for text in Tokens.TEXT_SCALES.size():
					_use({&"language": language, &"pixel_font": pixel, &"text_size": text})
					for area in SIZES:
						var found := await _overflow(screen, area)
						if not found.is_empty():
							problems.append(
								"%s %s pixel=%s text=%d %s" % [screen, language, pixel, text, found]
							)
	assert_array(problems).is_empty()


func test_the_widest_table_code_fits() -> void:
	_use({&"language": "es", &"pixel_font": false, &"text_size": Tokens.TEXT_SCALES.size() - 1})
	var node := await _open(&"lobby", SIZES[0])
	var code: OxLabel = node.get(&"_code")
	code.shrink_to_fit("W W W W")
	for frame in 3:
		await get_tree().process_frame
	var font := code.get_theme_font(&"font")
	var used := font.get_string_size(
		code.text, HORIZONTAL_ALIGNMENT_LEFT, -1, code.get_theme_font_size(&"font_size")
	)
	assert_float(used.x).is_less_equal(code.size.x)
	assert_float(code.get_global_rect().end.x).is_less_equal(SIZES[0].x)
	node.get_parent().queue_free()


func test_text_has_enough_contrast() -> void:
	for dark: bool in [false, true]:
		var colors := Tokens.colors(dark)
		for tone: StringName in [&"ink", &"mute", &"gold", &"bad", &"good"]:
			for fill: StringName in [&"bg", &"surface"]:
				assert_float(_contrast(colors[tone], colors[fill])).is_greater_equal(4.5)
		for game: StringName in GamePalettes.LIGHT:
			var accent := GamePalettes.accent(game, dark)
			assert_float(_contrast(accent, colors[&"on_accent"])).is_greater_equal(4.5)


func test_every_text_has_both_languages() -> void:
	var keys: Array[String] = []
	for source: String in ["ui", "rules"]:
		_check_texts("res://i18n/%s.csv" % source, keys)


func test_every_game_has_its_texts() -> void:
	for game in GameRegistry.ids():
		for key: String in ["GAME", "RESUME", "SETUP", "HINTS", "RULES"]:
			var full := "%s_%s" % [key, String(game).to_upper()]
			assert_str(tr(full)).is_not_equal(full)
		for option in GameRegistry.module(game).options():
			var full := ("OPTION_%s_%s" % [game, option["id"]]).to_upper()
			assert_str(tr(full)).is_not_equal(full)


func _check_texts(path: String, keys: Array[String]) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() == 1 and line[0].is_empty():
			continue
		assert_int(line.size()).is_equal(3)
		assert_str(line[1]).is_not_empty()
		assert_str(line[2]).is_not_empty()
		assert_bool(line[0] in keys).is_false()
		keys.append(line[0])


func test_no_visible_text_is_a_raw_key() -> void:
	var raw := RegEx.create_from_string("^[A-Z]+(_[A-Z]+)+$")
	for screen: StringName in Router.SCREENS:
		var node := await _open(screen, SIZES[1])
		for child in _controls(node):
			for property: StringName in [&"text", &"placeholder_text", &"tooltip_text"]:
				var text: Variant = child.get(property)
				if text is String:
					assert_object(raw.search(child.tr(text as String))).is_null()
		node.get_parent().queue_free()


func test_start_needs_a_name() -> void:
	var node := await _open(&"welcome", SIZES[1])
	var field: OxTextField = node.get(&"_name_field")
	var start: OxButton = node.get(&"_start")
	assert_bool(start.disabled).is_true()
	field.text_changed.emit("  ")
	assert_bool(start.disabled).is_true()
	field.text_changed.emit("Nico")
	assert_bool(start.disabled).is_false()
	node.get_parent().queue_free()


func test_touch_targets_are_big_enough() -> void:
	for screen: StringName in Router.SCREENS:
		var node := await _open(screen, SIZES[0])
		for child in _controls(node):
			if child is BaseButton and child.is_visible_in_tree():
				var small := child is OxButton and (child as OxButton).text in SMALL_BUTTONS
				assert_float(child.size.y).is_greater_equal(34.0 if small else 36.0)
		node.get_parent().queue_free()


func _use(values: Dictionary) -> void:
	var all: Dictionary = Settings.get(&"_values")
	for key: StringName in values:
		all[key] = values[key]
	Settings.call(&"_apply")


func _open(screen: StringName, area: Vector2) -> Control:
	var table := String(screen).ends_with("_table")
	var game := StringName(String(screen).trim_suffix("_table")) if table else &"brisca"
	if (table or screen == &"result") and (not Session.is_active() or Session.game() != game):
		Session.start(game, 4, &"easy", false, 3)
		Session.fresh = false
	if screen == &"lobby" and not Lobby.is_active():
		Lobby.create_table(&"brisca", 4, &"easy", 45)
		for frame in 10:
			await get_tree().process_frame
	Session.paused = true
	var host := SubViewport.new()
	host.size = Vector2i(area)
	add_child(host)
	var node: Control = (load(Router.SCREENS[screen]) as PackedScene).instantiate()
	host.add_child(node)
	for frame in 3:
		await get_tree().process_frame
	return node


func _overflow(screen: StringName, area: Vector2) -> String:
	var node := await _open(screen, area)
	var found := ""
	for child in _controls(node):
		var box := child.get_global_rect()
		if box.position.x < -1.0 or box.end.x > area.x + 1.0:
			found = "%s %s %s" % [area, child.get_class(), box]
			break
		if child is OxLabel and _is_cut(child as OxLabel):
			found = "%s cut: %s" % [area, (child as OxLabel).text]
			break
	node.get_parent().queue_free()
	return found


func _is_cut(label: OxLabel) -> bool:
	return label.is_visible_in_tree() and label.get_minimum_size().y > label.size.y + 1.0


func _controls(node: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child in node.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			found.append(child as Control)
		found.append_array(_controls(child))
	return found


func _contrast(a: Color, b: Color) -> float:
	var first := a.srgb_to_linear().get_luminance()
	var second := b.srgb_to_linear().get_luminance()
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)
