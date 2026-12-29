extends OxScreen

const MODES: Array[String] = ["MODE_BOTS", "MODE_LOCAL", "MODE_ONLINE"]

var _games := GridContainer.new()


func _build() -> void:
	var gear := OxButton.create("", Router.go.bind(&"settings"), OxButton.Kind.GHOST)
	gear.set_icon_only(&"gear", "SETTINGS")
	set_top_bar(OxTopBar.create("APP_NAME", false, [gear]))
	var saved := SavedMatch.read()
	if not saved.is_empty():
		body.add_child(_resume_panel(saved["host"] as MatchHost, _is_local(saved)))
	var recent := RecentTable.read()
	if not recent.is_empty():
		body.add_child(_return_panel(recent))
	_games.add_theme_constant_override(&"h_separation", 8)
	_games.add_theme_constant_override(&"v_separation", 8)
	for id in GameList.ICONS:
		var key := String(id).to_upper()
		var tile := OxGameTile.create(
			id, "GAME_%s" % key, "GAME_%s_SUMMARY" % key, "GAME_%s_PLAYERS" % key, GameList.icon(id)
		)
		tile.disabled = not GameRegistry.has(id)
		tile.pressed.connect(_on_game.bind(id))
		_games.add_child(tile)
	body.add_child(_games)
	body.add_child(OxLabel.create("GAMES_SOON", &"OxMuted", true).centered())
	var modes := _row()
	for index in MODES.size():
		var open := _on_mode.bind(index)
		_add(modes, OxButton.create(MODES[index], open), _is_blocked(index))
	footer.add_child(modes)
	var links := _row()
	var kind := OxButton.Kind.GHOST
	_add(links, OxButton.create("HISTORY", Router.go.bind(&"history"), kind), false)
	var rules := Router.go_game.bind(&"rules", GameRegistry.ids()[0])
	_add(links, OxButton.create("RULES", rules, kind), false)
	_add(links, OxButton.create("CREDITS", Callable(), kind), true)
	footer.add_child(links)
	OxMusic.play(TrackMap.HOME)


func _resized() -> void:
	_games.columns = 3 if is_wide() else 2


func _is_local(saved: Dictionary) -> bool:
	return saved["details"].get("mode", &"bots") == &"local"


func _return_panel(table: Dictionary) -> OxPanel:
	var icon := OxIcon.create(GameList.icon(StringName(table["game"] as String)), 26.0)
	icon.game = StringName(table["game"] as String)
	var panel := OxPanel.create()
	var button := OxButton.create("RETURN", _on_return.bind(table), OxButton.Kind.PRIMARY)
	var title := tr("TABLE_OF").format({"name": table["owner"]})
	panel.content.add_child(OxListRow.create(icon, title, "RETURN_HINT", button))
	return panel


func _on_return(table: Dictionary) -> void:
	Router.game = StringName(table["game"] as String)
	if not (table["server"] as String).is_empty():
		if table["server"] != ServerLogin.address or not ServerLogin.is_ready():
			Router.go(&"access")
			return
	Lobby.rejoin(table)
	Router.go(&"lobby")


func _resume_panel(host: MatchHost, local: bool) -> OxPanel:
	var view := host.view_of(0)
	var id := host.config.game
	var name_key := tr("GAME_%s" % String(id).to_upper())
	var done: Array = view["tricks"]
	var left: int = (view["hand"] as PackedInt32Array).size()
	var detail := tr("RESUME_%s" % String(id).to_upper()).format(
		{"trick": mini(done.size() + 1, done.size() + left), "bots": host.seats.size() - 1}
	)
	if local:
		detail = tr("RESUME_LOCAL")
	var button := OxButton.create("RESUME", _on_resume, OxButton.Kind.PRIMARY)
	var panel := OxPanel.create()
	var icon := OxIcon.create(GameList.icon(id), 26.0)
	icon.game = id
	panel.content.add_child(
		OxListRow.create(icon, tr("RESUME_TITLE").format({"game": name_key}), detail, button)
	)
	return panel


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	return row


func _add(row: HBoxContainer, button: OxButton, disabled: bool) -> void:
	button.disabled = disabled
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(button)


func _is_blocked(index: int) -> bool:
	return index == 1 and not Lobby.is_supported()


func _on_game(id: StringName) -> void:
	Router.mode = &"bots"
	Router.go_game(&"setup", id)


func _on_mode(index: int) -> void:
	match index:
		0:
			_on_game(GameRegistry.ids()[0])
		1:
			Router.go(&"local")
		2:
			Router.open_online()


func _on_resume() -> void:
	var saved := SavedMatch.read()
	if not saved.is_empty() and _is_local(saved):
		Router.game = (saved["host"] as MatchHost).config.game
		if Lobby.resume_table(saved) == OK:
			Router.go(&"lobby")
		else:
			OxToast.show_in(self, "TABLE_FAILED")
		return
	if Session.resume():
		Router.open_table()
	else:
		Router.reset(&"home")
