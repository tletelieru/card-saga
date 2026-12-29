class_name OxLabel
extends Label

var _shrinking := false


static func create(key: String, style: StringName = &"", wrap: bool = false) -> OxLabel:
	var label := OxLabel.new()
	label.text = key
	label.theme_type_variation = style
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func literal(value: String, style: StringName = &"", wrap: bool = false) -> OxLabel:
	var label := create(value, style, wrap)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


func centered() -> OxLabel:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return self


func one_line() -> OxLabel:
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	clip_text = true
	return self


func shrink_to_fit(value: String) -> void:
	text = value
	clip_text = true
	if not resized.is_connected(_shrink):
		resized.connect(_shrink)
	_shrink()


func _shrink() -> void:
	if _shrinking or size.x <= 0.0:
		return
	_shrinking = true
	remove_theme_font_size_override(&"font_size")
	var font := get_theme_font(&"font")
	var full := get_theme_font_size(&"font_size")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, full).x
	custom_minimum_size.y = ceilf(font.get_height(full))
	if width > size.x:
		add_theme_font_size_override(&"font_size", floori(full * size.x / width))
	_shrinking = false
