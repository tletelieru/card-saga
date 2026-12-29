extends OxScreen

const QR_SIDE := 120.0
const LEVEL_KEYS: Array[String] = ["LEVEL_EASY", "LEVEL_MEDIUM", "LEVEL_HARD"]
const TIME_KEYS: Array[String] = ["TIME_30", "TIME_45", "TIME_90", "TIME_NONE"]
const REFRESH := 2.0

var _qr := OxQrCode.create(QR_SIDE)
var _code := OxLabel.literal("", &"OxHuge")
var _address := OxLabel.literal("", &"OxMuted", true)
var _seats := OxPanel.create()
var _summary := OxLabel.literal("", &"OxMuted", true)
var _options: OxButton
var _go: OxButton
var _players := 0
var _level := 0
var _time := 0
var _since := 0.0


func _init() -> void:
	super()
	game = Router.game
	if Lobby.is_active() and Lobby.client.room.has("game"):
		game = StringName(Lobby.client.room["game"] as String)


func _build() -> void:
	var exit := OxButton.create("EXIT", _ask_exit, OxButton.Kind.SMALL)
	set_top_bar(OxTopBar.create("GAME_%s" % String(game).to_upper(), false, [exit]))
	var card := OxPanel.create()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.add_child(_qr)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override(&"separation", 2)
	texts.add_child(OxLabel.create("TABLE_CODE", &"OxMuted", true))
	texts.add_child(_code)
	texts.add_child(_address)
	row.add_child(texts)
	card.content.add_child(row)
	if Lobby.is_online():
		card.content.add_child(OxButton.create("SHARE_LINK", _on_share))
	body.add_child(card)
	body.add_child(_seats)
	body.add_child(_summary)
	_options = OxButton.create("CHANGE_SETUP", _ask_options)
	body.add_child(_options)
	if Lobby.is_host() and Lobby.hotspot:
		body.add_child(_hotspot_note())
	_go = OxButton.create("DEAL", _on_go, OxButton.Kind.PRIMARY)
	footer.add_child(_go)
	add_child(OxConnectionGuard.new())
	Lobby.room_changed.connect(_fill)
	_fill()
	OxMusic.play(TrackMap.track(game, &"setup"))


func _process(delta: float) -> void:
	_since += delta
	if _since > REFRESH:
		_since = 0.0
		_show_link()


func handle_back() -> bool:
	if not super():
		_ask_exit()
	return true


func _hotspot_note() -> OxPanel:
	var note := OxPanel.create()
	note.content.add_child(OxLabel.create("HOTSPOT_STEPS", &"OxMuted", true))
	var open := OxButton.create("OPEN_HOTSPOT", AndroidDevice.open_hotspot_settings)
	open.disabled = not AndroidDevice.is_here()
	note.content.add_child(open)
	return note


func _show_link() -> void:
	if not Lobby.is_active():
		return
	var link := Lobby.link()
	_code.shrink_to_fit(" ".join(link.code.split("")))
	if link.is_online():
		_address.text = tr("SHARE_HINT")
	else:
		_address.text = tr("NO_NETWORK") if link.hosts.is_empty() else link.hosts[0]
	_qr.text = str(link)


func _fill() -> void:
	if not Lobby.is_active() or Lobby.client.room.is_empty():
		_go.disabled = true
		_options.disabled = true
		return
	_show_link()
	for child in _seats.content.get_children():
		_seats.content.remove_child(child)
		child.queue_free()
	var room := Lobby.client.room
	var waiting := 0
	var teams := GameRegistry.module(game).teams(room["players"] as int)
	for index: int in room["players"]:
		var seat: Dictionary = room["seats"][index]
		if _seats.content.get_child_count() > 0:
			_seats.content.add_child(HSeparator.new())
		_seats.content.add_child(_row(seat, _pair_name(teams, index)))
		if not seat["ready"] and seat["online"]:
			waiting += 1
	_level = GameModule.LEVELS.find(StringName(room["level"] as String))
	_time = maxi(Room.TURN_OPTIONS.find(room["turn_seconds"]), 0)
	_players = maxi(_counts().find(room["players"]), 0)
	_summary.text = tr("TABLE_SUMMARY").format(
		{"players": room["players"], "level": tr(LEVEL_KEYS[_level]), "time": tr(TIME_KEYS[_time])}
	)
	var rules := OxGameOptions.describe(game, room["options"] as Dictionary)
	if not rules.is_empty():
		_summary.text += "\n" + rules
	var creator := Lobby.client.is_creator()
	_options.disabled = not creator or room["continuing"]
	if creator:
		_go.disabled = waiting > 0
		_go.text = "DEAL"
		if waiting > 0:
			_go.text = tr("WAITING_READY").format({"number": waiting})
		elif room["continuing"]:
			_go.text = "CONTINUE_MATCH"
		return
	_go.disabled = room["phase"] == "playing"
	_go.text = "NOT_READY" if _my_ready() else "READY"


func _pair_name(teams: PackedInt32Array, seat: int) -> String:
	if teams.count(teams[seat]) < 2:
		return ""
	return tr("PAIR").format({"number": teams[seat] + 1})


func _row(seat: Dictionary, pair: String) -> OxListRow:
	var state := "SEAT_WAITING"
	var style := &"OxMuted"
	if not seat["online"]:
		state = "NO_SIGNAL"
		style = &"OxBad"
	elif seat["bot"]:
		state = LEVEL_KEYS[GameModule.LEVELS.find(StringName(Lobby.client.room["level"] as String))]
	elif seat["ready"]:
		state = "SEAT_READY"
		style = &"OxGood"
	var detail := ""
	if seat["player"] == Lobby.client.room["creator"]:
		detail = "SEAT_CREATOR"
	elif seat["bot"]:
		detail = "SEAT_FREE"
	if not pair.is_empty():
		detail = pair if detail.is_empty() else "%s, %s" % [pair, tr(detail).to_lower()]
	var player_name: String = seat["name"]
	if seat["player"] == Lobby.client.player_id:
		player_name = tr("NAME_YOU").format({"name": player_name})
	var avatar := OxAvatar.create(seat["name"] as String, seat["bot"] as bool)
	return OxListRow.create(avatar, player_name, detail, OxLabel.create(state, style))


func _my_ready() -> bool:
	var seat := Lobby.client.my_seat()
	return seat >= 0 and Lobby.client.seat(seat)["ready"]


func _counts() -> Array:
	return Array(GameRegistry.module(game).seat_options())


func _on_go() -> void:
	if Lobby.client.is_creator():
		Lobby.client.start()
	else:
		Lobby.client.set_ready(not _my_ready())


func _on_share() -> void:
	if not Lobby.is_online():
		return
	var text := str(Lobby.link())
	if AndroidDevice.share(text):
		return
	DisplayServer.clipboard_set(text)
	OxToast.show_in(self, "LINK_COPIED")


func _ask_options() -> void:
	var counts: Array[String] = []
	for count: int in _counts():
		counts.append(str(count))
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	content.add_child(OxLabel.create("PLAYERS"))
	content.add_child(
		OxSegmented.create(counts, _players, func(index: int) -> void: _players = index)
	)
	content.add_child(OxLabel.create("BOTS"))
	content.add_child(
		OxSegmented.create(LEVEL_KEYS, _level, func(index: int) -> void: _level = index)
	)
	content.add_child(OxLabel.create("TURN_TIME"))
	content.add_child(OxSegmented.create(TIME_KEYS, _time, func(index: int) -> void: _time = index))
	var rules := (Lobby.client.room["options"] as Dictionary).duplicate()
	if not rules.is_empty():
		content.add_child(OxGameOptions.create(game, rules))
	var done := OxButton.create("SAVE", Callable(), OxButton.Kind.PRIMARY)
	done.name = "save"
	var dialog := OxDialog.with_content("CHANGE_SETUP", content, [done])
	dialog.action.connect(
		func(_id: StringName) -> void:
			Lobby.client.configure(
				_counts()[_players] as int,
				GameModule.LEVELS[_level],
				Room.TURN_OPTIONS[_time],
				rules
			)
	)
	add_child(dialog)


func _ask_exit() -> void:
	if Lobby.is_host() and Lobby.client.room["seats"].any(_is_guest):
		var leave := OxButton.create("CLOSE_TABLE", Callable(), OxButton.Kind.DANGER)
		leave.name = "leave"
		var stay := OxButton.create("CANCEL")
		stay.name = "stay"
		var dialog := OxDialog.create("CLOSE_TABLE_TITLE", "CLOSE_TABLE_BODY", [stay, leave])
		dialog.action.connect(
			func(id: StringName) -> void:
				if id == &"leave":
					_exit()
		)
		add_child(dialog)
		return
	_exit()


func _is_guest(seat: Dictionary) -> bool:
	return not seat["bot"] and seat["player"] != Lobby.client.player_id


func _exit() -> void:
	Session.quit()
	Router.reset(&"home")
