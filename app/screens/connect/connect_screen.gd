extends OxScreen

const WAYS: Array[String] = ["WAY_WIFI", "WAY_HOTSPOT", "WAY_DIRECT"]

var _notes: Array[OxPanel] = []


func _build() -> void:
	set_top_bar(OxTopBar.create("CREATE_TABLE", true))
	body.add_child(OxLabel.create("WAY_TITLE"))
	var ways := OxSegmented.create(WAYS, int(Lobby.hotspot), _on_way_changed)
	ways.disable_option(2)
	body.add_child(ways)
	for way in WAYS:
		var panel := OxPanel.create()
		panel.content.add_child(OxLabel.create(way, &"OxTitle", true))
		panel.content.add_child(OxLabel.create("%s_BODY" % way, &"OxMuted", true))
		_notes.append(panel)
		body.add_child(panel)
	footer.add_child(OxButton.create("NEXT", _on_next, OxButton.Kind.PRIMARY))
	_mark()


func _mark() -> void:
	for index in _notes.size():
		_notes[index].highlighted = index == int(Lobby.hotspot)


func _on_way_changed(index: int) -> void:
	Lobby.hotspot = index == 1
	_mark()


func _on_next() -> void:
	Router.mode = &"local"
	OxGamePicker.open(self, func(id: StringName) -> void: Router.go_game(&"setup", id))
