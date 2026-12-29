extends OxScreen

const FIELD_LIMIT := 60

var _address := ""
var _user := ""
var _password := ""
var _keep := true
var _enter: OxButton
var _flow := OxJoinFlow.new()
var _probe: ServerProbe


func _build() -> void:
	set_top_bar(OxTopBar.create("ONLINE_TITLE", true))
	_address = ServerLogin.suggested_address()
	if Lobby.scanned != null and Lobby.scanned.is_online():
		_address = Lobby.scanned.server
	_user = ServerLogin.user
	body.add_child(OxLabel.create("ACCESS_TITLE", &"OxTitle", true))
	body.add_child(OxLabel.create("ACCESS_HINT", &"OxMuted", true))
	_add_field("ACCESS_ADDRESS", ServerAddress.name_of(_address), _set_address)
	_add_field("ACCESS_USER", _user, func(text: String) -> void: _user = text.strip_edges())
	_add_field("ACCESS_PASSWORD", "", func(text: String) -> void: _password = text).secret = true
	var box := OxPanel.create()
	box.content.add_child(
		OxToggle.create("ACCESS_KEEP", "", _keep, func(value: bool) -> void: _keep = value)
	)
	body.add_child(box)
	_enter = OxButton.create("ENTER", _on_enter, OxButton.Kind.PRIMARY)
	_enter.disabled = true
	footer.add_child(_enter)
	_flow.cancelled.connect(_stop)
	add_child(_flow)


func _process(_delta: float) -> void:
	if _probe != null:
		_probe.poll()


func _exit_tree() -> void:
	_stop()


func handle_back() -> bool:
	if _flow.is_waiting():
		_flow.abort()
		return true
	if super():
		return true
	Lobby.scanned = null
	return false


func _add_field(key: String, value: String, change: Callable) -> OxTextField:
	body.add_child(OxLabel.create(key))
	var field := OxTextField.create(value, FIELD_LIMIT)
	field.accessibility_name = key
	field.text_changed.connect(
		func(text: String) -> void:
			change.call(text)
			_enter.disabled = _address.is_empty() or _user.is_empty() or _password.is_empty()
	)
	field.text_submitted.connect(func(_text: String) -> void: _on_enter())
	body.add_child(field)
	return field


func _set_address(text: String) -> void:
	_address = ServerAddress.clean(text)


func _on_enter() -> void:
	if _enter.disabled or _probe != null:
		return
	_flow.wait("ACCESS_CHECKING")
	_probe = ServerProbe.ask(
		ServerAddress.socket_url(_address),
		{"user": _user, "password": _password},
		Lobby.app_version()
	)
	_probe.answered.connect(_on_answered)


func _on_answered(reason: StringName) -> void:
	_probe = null
	if reason != &"":
		_flow.explain(reason, true)
		return
	ServerLogin.use(_address, _user, _password, _keep)
	Router.open_online()


func _stop() -> void:
	if _probe != null:
		_probe.cancel()
	_probe = null
