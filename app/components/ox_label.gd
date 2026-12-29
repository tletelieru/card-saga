class_name OxLabel
extends Label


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
