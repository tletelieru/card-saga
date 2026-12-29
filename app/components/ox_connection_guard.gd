class_name OxConnectionGuard
extends Control

const REASONS: Dictionary[StringName, Array] = {
	&"creator_left": ["TABLE_CLOSED", "TABLE_CLOSED_BODY"],
	&"lost": ["TABLE_LOST", "TABLE_LOST_BODY"],
	&"unreachable": ["FAILED_UNREACHABLE", "TABLE_AWAY_BODY"],
}
const OTHER: Array[String] = ["TABLE_LOST", "TABLE_GONE_BODY"]

var _dialog: OxDialog
var _text: OxLabel
var _over := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	Lobby.status_changed.connect(_on_status_changed)
	Lobby.ended.connect(_on_ended)
	Lobby.failed.connect(_on_ended)
	_on_status_changed()


func _on_status_changed() -> void:
	if _over or not Lobby.is_active():
		return
	if Lobby.client.status != RoomClient.Status.LOST:
		_close()
		return
	var attempt := maxi(Lobby.client.reconnect.attempt, 1)
	var text := tr("RECONNECTING_BODY").format({"number": attempt})
	if is_instance_valid(_dialog):
		_text.text = text
		return
	_text = OxLabel.literal(text, &"OxMuted", true)
	_open(
		"RECONNECTING",
		_text,
		[
			_button("retry", "RETRY_NOW", OxButton.Kind.PRIMARY),
			_button("leave", "LEAVE_TABLE", OxButton.Kind.NORMAL)
		]
	)


func _on_ended(reason: StringName) -> void:
	_over = true
	_close()
	var texts: Array = REASONS.get(reason, OTHER)
	_open(
		texts[0] as String,
		OxLabel.create(texts[1] as String, &"OxMuted", true),
		[_button("home", "BACK_HOME", OxButton.Kind.PRIMARY)]
	)


func _button(id: String, key: String, kind: OxButton.Kind) -> OxButton:
	var button := OxButton.create(key, Callable(), kind)
	button.name = id
	return button


func _open(title: String, content: Control, buttons: Array[OxButton]) -> void:
	_dialog = OxDialog.with_content(title, content, buttons)
	_dialog.action.connect(_on_action)
	add_child(_dialog)


func _close() -> void:
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null


func _on_action(id: StringName) -> void:
	_dialog = null
	if id == &"retry":
		if Lobby.is_active():
			Lobby.client.retry_now()
			_on_status_changed.call_deferred()
		return
	Session.quit()
	Router.reset(&"home")
