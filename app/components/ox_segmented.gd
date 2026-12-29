class_name OxSegmented
extends PanelContainer

signal selection_changed(index: int)

var selected := 0:
	set(value):
		selected = value
		if value < _buttons.size():
			_buttons[value].set_pressed_no_signal(true)
		_paint_icons()
var disabled := false:
	set(value):
		disabled = value
		for button in _buttons:
			button.disabled = value
var _buttons: Array[Button] = []
var _row := HBoxContainer.new()
var _icons: Array[OxIcon] = []


static func create(options: Array[String], start: int, action: Callable) -> OxSegmented:
	var segmented := OxSegmented.new()
	segmented.set_options(options)
	segmented.selected = start
	segmented.selection_changed.connect(action)
	return segmented


func _init() -> void:
	theme_type_variation = &"OxRaised"
	_row.add_theme_constant_override(&"separation", 4)
	add_child(_row)


func use_growing_icon(shape: StringName, sides: Array[float]) -> OxSegmented:
	for index in _buttons.size():
		var button := _buttons[index]
		button.tooltip_text = button.text
		button.accessibility_name = button.text
		button.text = ""
		var icon := OxIcon.create(shape, sides[index])
		button.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		_icons.append(icon)
	_paint_icons()
	return self


func _paint_icons() -> void:
	for index in _icons.size():
		_icons[index].tone = &"on_accent" if index == selected else &"ink"


func set_options(options: Array[String]) -> void:
	for button in _buttons:
		button.queue_free()
	_buttons.clear()
	var group := ButtonGroup.new()
	for option in options:
		var button := Button.new()
		button.text = option
		button.toggle_mode = true
		button.button_group = group
		button.theme_type_variation = &"OxSegment"
		button.custom_minimum_size.y = Tokens.TOUCH - 8
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_pressed.bind(_buttons.size()))
		_buttons.append(button)
		_row.add_child(button)


func disable_option(index: int) -> void:
	_buttons[index].disabled = true


func _on_pressed(index: int) -> void:
	if index == selected:
		return
	selected = index
	selection_changed.emit(index)
