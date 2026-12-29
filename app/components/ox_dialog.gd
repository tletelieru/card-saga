class_name OxDialog
extends Panel

signal action(id: StringName)

const MAX_WIDTH := 400.0

const TITLE_AND_BUTTONS := 190.0

var locked := false
var _box := OxPanel.create()
var _body: Control
var _scroll := ScrollContainer.new()


static func create(title: String, body: String, actions: Array[OxButton]) -> OxDialog:
	return with_content(title, OxLabel.create(body, &"OxMuted", true), actions)


static func with_content(title: String, body: Control, actions: Array[OxButton]) -> OxDialog:
	var dialog := OxDialog.new()
	dialog._box.content.add_child(OxLabel.create(title, &"OxTitle", true))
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
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(_box)
	add_child(center)
	resized.connect(_fit)


func _ready() -> void:
	_body.minimum_size_changed.connect(_fit)
	_fit()
	OxMotion.fade_in(self, OxMotion.QUICK)
	var first := _box.find_next_valid_focus()
	if first != null:
		first.grab_focus()


func _fit() -> void:
	if _body == null:
		return
	_box.custom_minimum_size.x = minf(size.x - Tokens.PAGE_MARGIN * 2, MAX_WIDTH)
	_scroll.custom_minimum_size.y = minf(
		_body.get_combined_minimum_size().y, size.y - TITLE_AND_BUTTONS
	)


func _choose(id: StringName) -> void:
	action.emit(id)
	queue_free()
