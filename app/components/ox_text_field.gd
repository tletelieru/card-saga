class_name OxTextField
extends LineEdit


static func create(value: String, limit: int, hint_key: String = "") -> OxTextField:
	var field := OxTextField.new()
	field.text = value
	field.max_length = limit
	field.placeholder_text = hint_key
	field.custom_minimum_size.y = Tokens.TOUCH
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return field
