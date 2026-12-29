extends OxScreen

const ADDRESS_LENGTH := 15
const REASONS: Array[StringName] = [
	&"version", &"full", &"not_found", &"started", &"rate_limited", &"unreachable"
]

var _finder := LanDiscovery.new()
var _tables := VBoxContainer.new()
var _searching := OxLabel.create("SEARCHING", &"OxMuted", true)
var _code := ""
var _address := ""
var _queue: Array[Dictionary] = []
var _busy: OxDialog


func _build() -> void:
	set_top_bar(OxTopBar.create("LOCAL_TITLE", true))
	body.add_child(OxButton.create("CREATE_TABLE", _on_create, OxButton.Kind.PRIMARY))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var scan := OxButton.create("SCAN_QR", Router.go.bind(&"scan"))
	scan.disabled = not AndroidDevice.is_here()
	for button: OxButton in [scan, OxButton.create("USE_CODE", _ask_code.bind({}))]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	body.add_child(row)
	body.add_child(OxLabel.create("TABLES_FOUND", &"OxMuted"))
	_tables.add_theme_constant_override(&"separation", Tokens.GAP)
	body.add_child(_tables)
	body.add_child(_searching)
	var note := OxPanel.create()
	note.content.add_child(OxLabel.create("LOCAL_NOTE", &"OxMuted", true))
	footer.add_child(note)
	AndroidDevice.hear_broadcasts(true)
	if _finder.listen() != OK:
		_searching.text = "SEARCH_FAILED"
	_finder.changed.connect(_fill)
	Lobby.failed.connect(_on_failed)
	Lobby.room_changed.connect(_on_joined)
	if Lobby.scanned != null:
		_follow(Lobby.scanned)
		Lobby.scanned = null


func _exit_tree() -> void:
	_finder.stop()
	AndroidDevice.hear_broadcasts(false)


func _process(_delta: float) -> void:
	_finder.poll(Time.get_ticks_msec())


func handle_back() -> bool:
	if _busy != null:
		_cancel()
		return true
	return super()


func _fill() -> void:
	for child in _tables.get_children():
		_tables.remove_child(child)
		child.queue_free()
	if _finder.found.is_empty():
		return
	var box := OxPanel.create()
	for table: Dictionary in _finder.found.values():
		if box.content.get_child_count() > 0:
			box.content.add_child(HSeparator.new())
		box.content.add_child(_row(table))
	_tables.add_child(box)


func _row(table: Dictionary) -> OxListRow:
	var owner_name: String = table["name"]
	var enter := OxButton.create("ENTER", _ask_code.bind(table), OxButton.Kind.SMALL)
	var known := GameRegistry.has(StringName(table["game"] as String))
	enter.disabled = not known or table["taken"] >= table["seats"]
	var game_name := tr("GAME_%s" % String(table["game"]).to_upper()) if known else "?"
	var detail := tr("TABLE_DETAIL").format(
		{"game": game_name, "taken": table["taken"], "seats": table["seats"]}
	)
	var title := tr("TABLE_OF").format({"name": owner_name})
	return OxListRow.create(OxAvatar.create(owner_name), title, detail, enter)


func _on_create() -> void:
	Router.go(&"connect")


func _ask_code(table: Dictionary) -> void:
	_code = ""
	_address = ""
	var enter := OxButton.create("ENTER", Callable(), OxButton.Kind.PRIMARY)
	enter.name = "enter"
	enter.disabled = true
	var cancel := OxButton.create("CANCEL")
	cancel.name = "cancel"
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	content.add_child(OxLabel.create("CODE_HINT", &"OxMuted", true))
	var field := OxCodeInput.create(RoomCode.LENGTH)
	field.text_changed.connect(
		func(_raw: String) -> void:
			_code = field.text
			enter.disabled = _code.length() < RoomCode.LENGTH
	)
	content.add_child(field)
	if table.is_empty():
		content.add_child(OxLabel.create("ADDRESS_HINT", &"OxMuted", true))
		var address := OxTextField.create("", ADDRESS_LENGTH, "ADDRESS_EXAMPLE")
		address.text_changed.connect(func(raw: String) -> void: _address = raw.strip_edges())
		content.add_child(address)
	var dialog := OxDialog.with_content("CODE_TITLE", content, [enter, cancel])
	dialog.action.connect(
		func(id: StringName) -> void:
			if id == &"enter":
				_enter(table)
	)
	add_child(dialog)
	field.grab_focus.call_deferred()


func _enter(table: Dictionary) -> void:
	_queue.clear()
	if not table.is_empty():
		_queue.append(table)
	elif not _address.is_empty():
		if not _address.is_valid_ip_address():
			OxToast.show_in(self, "ADDRESS_WRONG")
			return
		_queue.append({"address": _address, "port": WebSocketHost.FIRST_PORT})
	else:
		_queue.assign(_finder.found.values())
	if _queue.is_empty():
		OxToast.show_in(self, "NO_TABLES")
		return
	_wait_for_table()
	_try_next()


func _follow(link: JoinLink) -> void:
	_wait_for_table()
	Lobby.join(link.hosts, link.port, link.code)


func _wait_for_table() -> void:
	var cancel := OxButton.create("CANCEL")
	cancel.name = "cancel"
	_busy = OxDialog.create("CONNECTING", "CONNECTING_BODY", [cancel])
	_busy.action.connect(func(_id: StringName) -> void: _cancel())
	add_child(_busy)


func _try_next() -> void:
	var table: Dictionary = _queue.pop_front()
	Lobby.join([table["address"] as String], table["port"] as int, _code)


func _cancel() -> void:
	_queue.clear()
	Lobby.leave()
	_stop_waiting()


func _stop_waiting() -> void:
	if is_instance_valid(_busy):
		_busy.queue_free()
	_busy = null


func _on_failed(reason: StringName) -> void:
	if not _queue.is_empty():
		_try_next()
		return
	_stop_waiting()
	var known := reason if reason in REASONS else &"unreachable"
	var close := OxButton.create("CLOSE")
	close.name = "close"
	var key := String(known).to_upper()
	add_child(OxDialog.create("FAILED_%s" % key, "FAILED_%s_BODY" % key, [close]))


func _on_joined() -> void:
	_stop_waiting()
	Router.open_lobby()
