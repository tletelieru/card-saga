class_name OxPanel
extends PanelContainer

var content := VBoxContainer.new()


static func create(raised: bool = false) -> OxPanel:
	var panel := OxPanel.new()
	if raised:
		panel.theme_type_variation = &"OxRaised"
	return panel


func _init() -> void:
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	add_child(content)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
