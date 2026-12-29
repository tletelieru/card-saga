class_name OxEmptyState
extends VBoxContainer


static func create(
	icon: StringName, title: String, body: String, actions: Array[OxButton] = []
) -> OxEmptyState:
	var state := OxEmptyState.new()
	state.add_child(OxIcon.create(icon, 90.0, &"mute"))
	for text: Array in [[title, &"OxTitle"], [body, &"OxMuted"]]:
		var label := OxLabel.create(text[0] as String, text[1] as StringName, true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state.add_child(label)
	for button in actions:
		state.add_child(button)
	return state


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", Tokens.GAP)
