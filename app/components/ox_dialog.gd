class_name OxDialog
extends Panel

signal action(id: StringName)

const MAX_WIDTH := 400.0
const LEAST_BODY := 80.0
const CROWN := 36.0
const RISE := 90.0
const SHAKE := 12.0

var locked := false
var _box := OxPanel.create()
var _body: Control
var _center := CenterContainer.new()
var _title := HBoxContainer.new()
var _scroll := ScrollContainer.new()


static func create(title: String, body: String, actions: Array[OxButton]) -> OxDialog:
	return with_content(title, OxLabel.create(body, &"OxMuted", true), actions)


static func with_content(title: String, body: Control, actions: Array[OxButton]) -> OxDialog:
	var dialog := OxDialog.new()
	dialog._title.add_child(OxLabel.create(title, &"OxTitle", true))
	dialog._box.content.add_child(dialog._title)
	dialog._body = body
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog._scroll.add_child(body)
	dialog._box.content.add_child(dialog._scroll)
	for button in actions:
		button.pressed.connect(dialog._choose.bind(StringName(button.name)))
		dialog._box.content.add_child(button)
	return dialog


func _init() -> void:
	theme_type_variation = &"OxScrim"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.add_child(_box)
	add_child(_center)
	resized.connect(_fit)


func show_outcome(won: bool) -> void:
	_title.add_child(OxIcon.create(&"crown", CROWN, &"gold" if won else &"mute"))
	var outcome := OxOutcome.create(won)
	add_child(outcome)
	if won:
		OxMotion.rise(_center, RISE)
	else:
		move_child(outcome, 0)
		OxMotion.shake(_center, SHAKE)


func _ready() -> void:
	_body.minimum_size_changed.connect(_fit)
	_box.minimum_size_changed.connect(_fit)
	_fit()
	OxMotion.fade_in(self, OxMotion.QUICK)
	var first := _box.find_next_valid_focus()
	if first != null:
		first.grab_focus()


func _fit() -> void:
	if _body == null:
		return
	_box.custom_minimum_size.x = minf(size.x - Tokens.PAGE_MARGIN * 2, MAX_WIDTH)
	var safe := OxScreen.safe_insets(size)
	var margin := maxf(safe.position.y, safe.size.y) + Tokens.PAGE_MARGIN
	var rest := _box.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	var room := maxf(size.y - margin * 2.0 - rest, LEAST_BODY)
	_scroll.custom_minimum_size.y = minf(_body.get_combined_minimum_size().y, room)


func _choose(id: StringName) -> void:
	action.emit(id)
	queue_free()
