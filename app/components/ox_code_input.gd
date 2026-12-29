class_name OxCodeInput
extends LineEdit

signal completed(code: String)

const ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


static func create(length: int = 4) -> OxCodeInput:
	var input := OxCodeInput.new()
	input.max_length = length
	return input


static func clean(raw: String) -> String:
	var code := ""
	for letter in raw.to_upper():
		if ALPHABET.contains(letter):
			code += letter
	return code


func _init() -> void:
	theme_type_variation = &"OxCode"
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_changed.connect(_on_text_changed)


func _on_text_changed(raw: String) -> void:
	var code := clean(raw)
	if code != raw:
		text = code
		caret_column = code.length()
	if code.length() == max_length:
		completed.emit(code)
