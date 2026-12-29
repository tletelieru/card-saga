extends OxScreen

const GAMES: Array[Dictionary] = [
	{&"id": &"trebol", &"icon": &"clubs"},
	{&"id": &"brisca", &"icon": &"oros"},
	{&"id": &"carioca", &"icon": &"crown"},
	{&"id": &"escoba", &"icon": &"broom"},
	{&"id": &"tele", &"icon": &"tv"},
	{&"id": &"one", &"icon": &"one"},
]
const MODES: Array[String] = ["MODE_BOTS", "MODE_LOCAL", "MODE_ONLINE"]
const LINKS: Array[String] = ["HISTORY", "RULES", "CREDITS"]

var _games := GridContainer.new()


func _build() -> void:
	var gear := OxButton.create("", Router.go.bind(&"settings"), OxButton.Kind.GHOST)
	gear.set_icon_only(&"gear", "SETTINGS")
	var actions: Array[Control] = [gear]
	set_top_bar(OxTopBar.create("APP_NAME", false, actions))
	_games.add_theme_constant_override(&"h_separation", 8)
	_games.add_theme_constant_override(&"v_separation", 8)
	for game: Dictionary in GAMES:
		var id: StringName = game[&"id"]
		var key := String(id).to_upper()
		var icon: StringName = game[&"icon"]
		var tile := OxGameTile.create(
			id, "GAME_%s" % key, "GAME_%s_SUMMARY" % key, "GAME_%s_PLAYERS" % key, icon
		)
		tile.disabled = true
		_games.add_child(tile)
	body.add_child(_games)
	var soon := OxLabel.create("GAMES_SOON", &"OxMuted", true)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(soon)
	footer.add_child(_row(MODES, OxButton.Kind.NORMAL))
	footer.add_child(_row(LINKS, OxButton.Kind.GHOST))


func _resized() -> void:
	_games.columns = 3 if is_wide() else 2


func _row(keys: Array[String], kind: OxButton.Kind) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for key in keys:
		var button := OxButton.create(key, Callable(), kind)
		button.disabled = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	return row
