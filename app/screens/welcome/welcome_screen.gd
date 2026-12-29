extends OxScreen

var _name_field: OxTextField
var _start: OxButton


func _build() -> void:
	set_top_bar(OxTopBar.create("APP_NAME", false))
	body.add_child(OxLabel.create("WELCOME_TITLE", &"OxTitle", true))
	body.add_child(OxLabel.create("WELCOME_HINT", &"OxMuted", true))
	_name_field = OxTextField.create("", Settings.NAME_LENGTH, "NAME_PLACEHOLDER")
	_name_field.text_changed.connect(_on_name_changed)
	_name_field.text_submitted.connect(func(_text: String) -> void: _on_start())
	body.add_child(_name_field)
	body.add_child(OxLabel.create("LANGUAGE"))
	var languages: Array[String] = ["LANGUAGE_ES", "LANGUAGE_EN"]
	body.add_child(
		OxSegmented.create(
			languages, Settings.LANGUAGES.find(Settings.language()), _on_language_changed
		)
	)
	_start = OxButton.create("START", _on_start, OxButton.Kind.PRIMARY)
	_start.disabled = true
	footer.add_child(_start)


func _on_name_changed(text: String) -> void:
	_start.disabled = text.strip_edges().is_empty()


func _on_language_changed(index: int) -> void:
	Settings.update(&"language", Settings.LANGUAGES[index])


func _on_start() -> void:
	if _start.disabled:
		return
	Settings.update(&"player_name", _name_field.text)
	Router.reset(&"home")
