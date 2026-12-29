extends OxScreen

const MODES: Array[String] = ["MODE_BOTS", "MODE_LOCAL", "MODE_ONLINE"]
const LEVEL_KEYS: Array[String] = ["LEVEL_EASY", "LEVEL_MEDIUM", "LEVEL_HARD"]

var _players := 0
var _level := 1
var _hints := false
var _options: PackedInt32Array
var _hints_toggle: OxToggle


func _init() -> void:
	super()
	game = Router.game


func _build() -> void:
	_options = GameRegistry.module(game).seat_options()
	_players = _options.size() - 1
	_load_choices()
	var key := String(game).to_upper()
	var book := OxButton.create("RULES", Router.go.bind(&"rules"), OxButton.Kind.SMALL)
	set_top_bar(OxTopBar.create("GAME_%s" % key, true, [book]))
	body.add_child(OxLabel.create("PLAY"))
	var modes := OxSegmented.create(MODES, 0, func(_index: int) -> void: pass)
	modes.disable_option(1)
	modes.disable_option(2)
	body.add_child(modes)
	body.add_child(OxLabel.create("PLAYERS"))
	var counts: Array[String] = []
	for count in _options:
		counts.append(str(count))
	body.add_child(OxSegmented.create(counts, _players, _on_players_changed))
	body.add_child(OxLabel.create("BOTS"))
	body.add_child(OxSegmented.create(LEVEL_KEYS, _level, _on_level_changed))
	var box := OxPanel.create()
	_hints_toggle = OxToggle.create("HINTS", "HINTS_HINT", _hints, _on_hints_changed)
	box.content.add_child(_hints_toggle)
	body.add_child(box)
	var note := OxPanel.create()
	note.content.add_child(OxLabel.create("SETUP_%s" % key, &"OxMuted", true))
	body.add_child(note)
	footer.add_child(OxButton.create("DEAL", _on_deal, OxButton.Kind.PRIMARY))
	_hints_toggle.disabled = _level != 0
	OxMusic.play(TrackMap.track(game, &"setup"))


func _load_choices() -> void:
	var all: Dictionary = Settings.value(&"setups")
	var saved: Variant = all.get(String(game))
	if not saved is Array or (saved as Array).size() != 3:
		return
	_players = clampi(int(saved[0]), 0, _options.size() - 1)
	_level = clampi(int(saved[1]), 0, LEVEL_KEYS.size() - 1)
	_hints = bool(saved[2])


func _save_choices() -> void:
	var all := (Settings.value(&"setups") as Dictionary).duplicate()
	all[String(game)] = [_players, _level, _hints]
	Settings.update(&"setups", all)


func _on_players_changed(index: int) -> void:
	_players = index


func _on_level_changed(index: int) -> void:
	_level = index
	_hints_toggle.disabled = index != 0


func _on_hints_changed(value: bool) -> void:
	_hints = value


func _on_deal() -> void:
	if SavedMatch.read().is_empty():
		_start()
		return
	var replace := OxButton.create("START_NEW", Callable(), OxButton.Kind.DANGER)
	replace.name = "replace"
	var keep := OxButton.create("CANCEL")
	keep.name = "keep"
	var dialog := OxDialog.create("REPLACE_TITLE", "REPLACE_BODY", [keep, replace])
	dialog.action.connect(
		func(id: StringName) -> void:
			if id == &"replace":
				_start()
	)
	add_child(dialog)


func _start() -> void:
	_save_choices()
	Session.start(game, _options[_players], GameModule.LEVELS[_level], _hints)
	Router.open_table()
