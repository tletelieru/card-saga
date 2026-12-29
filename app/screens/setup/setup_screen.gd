extends OxScreen

const MODES: Array[String] = ["MODE_BOTS", "MODE_LOCAL", "MODE_ONLINE"]
const TIME_KEYS: Array[String] = ["TIME_30", "TIME_45", "TIME_90", "TIME_NONE"]
const LEVEL_KEYS: Array[String] = ["LEVEL_EASY", "LEVEL_MEDIUM", "LEVEL_HARD"]

var _players := 0
var _level := 1
var _hints := false
var _options: PackedInt32Array
var _hints_toggle: OxToggle
var _time := 1
var _time_picker: OxSegmented
var _deal: OxButton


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
	var modes := OxSegmented.create(MODES, int(_is_local()), _on_mode_changed)
	if not Lobby.is_supported():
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
	body.add_child(OxLabel.create("TURN_TIME"))
	_time_picker = OxSegmented.create(TIME_KEYS, _time, _on_time_changed)
	body.add_child(_time_picker)
	var box := OxPanel.create()
	_hints_toggle = OxToggle.create("HINTS", "HINTS_HINT", _hints, _on_hints_changed)
	box.content.add_child(_hints_toggle)
	body.add_child(box)
	var note := OxPanel.create()
	note.content.add_child(OxLabel.create("SETUP_%s" % key, &"OxMuted", true))
	body.add_child(note)
	_deal = OxButton.create("DEAL", _on_deal, OxButton.Kind.PRIMARY)
	footer.add_child(_deal)
	_show_mode()
	OxMusic.play(TrackMap.track(game, &"setup"))


func _load_choices() -> void:
	var all: Dictionary = Settings.value(&"setups")
	var saved: Variant = all.get(String(game))
	if not saved is Array or (saved as Array).size() < 3:
		return
	_players = clampi(int(saved[0]), 0, _options.size() - 1)
	_level = clampi(int(saved[1]), 0, LEVEL_KEYS.size() - 1)
	_hints = bool(saved[2])
	if (saved as Array).size() > 3:
		_time = clampi(int(saved[3]), 0, TIME_KEYS.size() - 1)


func _save_choices() -> void:
	var all := (Settings.value(&"setups") as Dictionary).duplicate()
	all[String(game)] = [_players, _level, _hints, _time]
	Settings.update(&"setups", all)


func _is_local() -> bool:
	return Router.mode == &"local"


func _show_mode() -> void:
	_hints_toggle.disabled = _is_local() or _level != 0
	_time_picker.disabled = not _is_local()
	_deal.text = "CREATE_TABLE" if _is_local() else "DEAL"


func _on_mode_changed(index: int) -> void:
	Router.mode = &"local" if index == 1 else &"bots"
	_show_mode()


func _on_time_changed(index: int) -> void:
	_time = index


func _on_players_changed(index: int) -> void:
	_players = index


func _on_level_changed(index: int) -> void:
	_level = index
	_show_mode()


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
	if _is_local():
		SavedMatch.clear()
		var error := Lobby.create_table(
			game, _options[_players], GameModule.LEVELS[_level], Room.TURN_OPTIONS[_time]
		)
		if error == OK:
			Router.open_lobby()
		else:
			OxToast.show_in(self, "TABLE_FAILED")
		return
	Session.start(game, _options[_players], GameModule.LEVELS[_level], _hints)
	Router.open_table()
