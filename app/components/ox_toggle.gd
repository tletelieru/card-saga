class_name OxToggle
extends Button

const TRACK := Vector2(44, 24)
const KNOB := 16.0
const INSET := 4.0

var _title := OxLabel.create("", &"", true)
var _hint := OxLabel.create("", &"OxMuted", true)
var _track := Control.new()
var _content := MarginContainer.new()


static func create(title: String, hint: String, value: bool, action: Callable) -> OxToggle:
	var toggle := OxToggle.new()
	toggle._title.text = title
	toggle._hint.text = hint
	toggle._hint.visible = not hint.is_empty()
	toggle.accessibility_name = title
	toggle.set_pressed_no_signal(value)
	toggle.toggled.connect(action)
	return toggle


func _init() -> void:
	toggle_mode = true
	theme_type_variation = &"OxGhost"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.GAP)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override(&"separation", 0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(_title)
	texts.add_child(_hint)
	row.add_child(texts)
	_track.custom_minimum_size = TRACK
	_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_track.draw.connect(_draw_track)
	row.add_child(_track)
	_content.add_child(row)
	add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ignore_mouse(_content)
	_content.minimum_size_changed.connect(_fit)
	_fit()
	toggled.connect(func(_on: bool) -> void: _track.queue_redraw())


func _fit() -> void:
	custom_minimum_size.y = maxf(_content.get_combined_minimum_size().y, Tokens.TOUCH)


func _draw_track() -> void:
	var fill := get_theme_color(&"accent" if button_pressed else &"line", ThemeBuilder.TYPE)
	var knob := get_theme_color(&"on_accent" if button_pressed else &"mute", ThemeBuilder.TYPE)
	_track.draw_style_box(ThemeBuilder.pixel_box(fill, 0, 0), Rect2(Vector2.ZERO, TRACK))
	var x := TRACK.x - KNOB - INSET if button_pressed else INSET
	_track.draw_rect(Rect2(x, INSET, KNOB, KNOB), knob)


func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		if child is Control:
			_ignore_mouse(child as Control)
