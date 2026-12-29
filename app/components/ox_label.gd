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
