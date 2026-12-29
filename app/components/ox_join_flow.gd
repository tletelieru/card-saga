class_name OxJoinFlow
extends Control

signal cancelled

const REASONS: Array[StringName] = [
	&"version",
	&"full",
	&"not_found",
	&"started",
	&"rate_limited",
	&"unreachable",
	&"bad_login",
	&"busy",
	&"too_many_rooms",
]
const ONLINE: Array[StringName] = [&"not_found", &"unreachable", &"version"]

var _waiting: OxDialog


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func is_waiting() -> bool:
	return is_instance_valid(_waiting)


func wait(body: String) -> void:
	stop()
	var cancel := OxButton.create("CANCEL")
	cancel.name = "cancel"
	_waiting = OxDialog.create("CONNECTING", body, [cancel])
	_waiting.action.connect(func(_id: StringName) -> void: abort())
	add_child(_waiting)


func stop() -> void:
	if is_instance_valid(_waiting):
		_waiting.queue_free()
	_waiting = null


func abort() -> void:
	stop()
	cancelled.emit()


func explain(reason: StringName, online: bool = false) -> OxDialog:
	stop()
	var close := OxButton.create("CLOSE")
	close.name = "close"
	var key := key_of(reason, online)
	var dialog := OxDialog.create(key, "%s_BODY" % key, [close])
	add_child(dialog)
	return dialog


static func key_of(reason: StringName, online: bool) -> String:
	var known := reason if reason in REASONS else &"unreachable"
	var prefix := "FAILED_ONLINE_" if online and known in ONLINE else "FAILED_"
	return prefix + String(known).to_upper()
