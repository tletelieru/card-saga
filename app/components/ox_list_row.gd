class_name OxListRow
extends HBoxContainer


static func create(
	leading: Control, title: String, subtitle: String = "", trailing: Control = null
) -> OxListRow:
	var row := OxListRow.new()
	if leading != null:
		row.add_child(leading)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override(&"separation", 0)
	texts.add_child(OxLabel.create(title, &"", true))
	if not subtitle.is_empty():
		texts.add_child(OxLabel.create(subtitle, &"OxMuted", true))
	row.add_child(texts)
	if trailing != null:
		trailing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		trailing.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(trailing)
	return row


func _init() -> void:
	custom_minimum_size.y = Tokens.TOUCH
	add_theme_constant_override(&"separation", Tokens.GAP)
