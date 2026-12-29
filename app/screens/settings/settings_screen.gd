extends OxScreen

const TOGGLES: Array[StringName] = [
	&"pixel_font", &"music", &"effects", &"vibration", &"color_symbols", &"reduced_motion"
]
const LETTER_SIDES: Array[float] = [14.0, 21.0, 28.0]
const WITH_HINT: Array[StringName] = [&"pixel_font", &"color_symbols"]


func _build() -> void:
	set_top_bar(OxTopBar.create("SETTINGS", true))
	body.add_child(OxLabel.create("NAME"))
	var player := OxTextField.create(Settings.text(&"player_name"), Settings.NAME_LENGTH)
	player.text_changed.connect(_on_name_changed)
	body.add_child(player)
	_choice("THEME", ["THEME_SYSTEM", "THEME_LIGHT", "THEME_DARK"], &"theme")
	_choice("TEXT_SIZE", ["TEXT_NORMAL", "TEXT_LARGE", "TEXT_HUGE"], &"text_size").use_growing_icon(
		&"letter_a", LETTER_SIDES
	)
	var box := OxPanel.create()
	for key in TOGGLES:
		if key != TOGGLES[0]:
			box.content.add_child(HSeparator.new())
		var name_key := "SETTING_%s" % String(key).to_upper()
		var hint := name_key + "_HINT" if key in WITH_HINT else ""
		box.content.add_child(
			OxToggle.create(name_key, hint, Settings.flag(key), _on_toggled.bind(key))
		)
	body.add_child(box)
	body.add_child(OxLabel.create("LANGUAGE"))
	var languages: Array[String] = ["LANGUAGE_ES", "LANGUAGE_EN"]
	body.add_child(
		OxSegmented.create(
			languages, Settings.LANGUAGES.find(Settings.language()), _on_language_changed
		)
	)


func _choice(title: String, options: Array[String], key: StringName) -> OxSegmented:
	body.add_child(OxLabel.create(title))
	var choice := OxSegmented.create(options, Settings.index(key), _on_chosen.bind(key))
	body.add_child(choice)
	return choice


func _on_chosen(index: int, key: StringName) -> void:
	Settings.update(key, index)


func _on_toggled(value: bool, key: StringName) -> void:
	Settings.update(key, value)


func _on_language_changed(index: int) -> void:
	Settings.update(&"language", Settings.LANGUAGES[index])


func _on_name_changed(text: String) -> void:
	if not text.strip_edges().is_empty():
		Settings.update(&"player_name", text)
