extends OxScreen

var _code := ""
var _enter: OxButton
var _status := OxLabel.create("SERVER_CHECKING", &"OxMuted", true).centered()
var _flow := OxJoinFlow.new()
var _probe: ServerProbe


func _build() -> void:
	var access := OxButton.create("ACCESS", Router.go.bind(&"access"), OxButton.Kind.SMALL)
	set_top_bar(OxTopBar.create("ONLINE_TITLE", true, [access]))
	body.add_child(OxButton.create("CREATE_ROOM", _on_create, OxButton.Kind.PRIMARY))
	body.add_child(OxLabel.create("OR_CODE", &"OxMuted", true))
	var field := OxCodeInput.create(RoomCode.LENGTH)
	field.accessibility_name = "CODE_TITLE"
	field.text_changed.connect(
		func(_raw: String) -> void:
			_code = field.text
			_enter.disabled = _code.length() < RoomCode.LENGTH
	)
	field.text_submitted.connect(func(_text: String) -> void: _join_typed())
	body.add_child(field)
	_enter = OxButton.create("ENTER", _join_typed)
	_enter.disabled = true
	body.add_child(_enter)
	var recent := RecentTable.read()
	if not recent.is_empty() and recent["server"] == ServerLogin.address:
		body.add_child(OxLabel.create("RECENT_ROOMS", &"OxMuted"))
		body.add_child(_recent_panel(recent))
	footer.add_child(_status)
	_flow.cancelled.connect(Lobby.leave)
	add_child(_flow)
	Lobby.failed.connect(_on_failed)
	Lobby.room_changed.connect(Router.open_lobby)
	if Lobby.scanned != null:
		_join(Lobby.scanned.code)
		Lobby.scanned = null
	elif ServerLogin.is_ready():
		_check()


func _process(_delta: float) -> void:
	if _probe != null:
		_probe.poll()


func _exit_tree() -> void:
	if _probe != null:
		_probe.cancel()
	if Lobby.room_changed.is_connected(Router.open_lobby):
		Lobby.room_changed.disconnect(Router.open_lobby)


func handle_back() -> bool:
	if _flow.is_waiting():
		_flow.abort()
		return true
	return super()


func _check() -> void:
	_probe = ServerProbe.ask(
		ServerAddress.socket_url(ServerLogin.address), ServerLogin.fields(), Lobby.app_version()
	)
	_probe.answered.connect(_on_checked)


func _on_checked(reason: StringName) -> void:
	_probe = null
	var good := reason == &""
	_status.text = "SERVER_OK" if good else OxJoinFlow.key_of(reason, true)
	_status.theme_type_variation = &"OxGood" if good else &"OxBad"


func _on_create() -> void:
	Router.mode = &"online"
	OxGamePicker.open(self, func(id: StringName) -> void: Router.go_game(&"setup", id))


func _join_typed() -> void:
	if not _enter.disabled:
		_join(_code)


func _join(code: String) -> void:
	_flow.wait("CONNECTING_BODY")
	Lobby.join_online(code)


func _on_failed(reason: StringName) -> void:
	_flow.explain(reason, true)


func _recent_panel(table: Dictionary) -> OxPanel:
	var panel := OxPanel.create()
	var icon := OxIcon.create(GameList.icon(StringName(table["game"] as String)), 26.0)
	icon.game = StringName(table["game"] as String)
	var title := tr("ROOM_OF").format({"name": table["owner"]})
	var button := OxButton.create("RETURN", _on_return.bind(table), OxButton.Kind.SMALL)
	panel.content.add_child(OxListRow.create(icon, title, "RETURN_HINT", button))
	return panel


func _on_return(table: Dictionary) -> void:
	_flow.wait("CONNECTING_BODY")
	Lobby.rejoin(table)
