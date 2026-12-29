class_name OxAvatar
extends PanelContainer

const SIDE := 34.0


static func create(player_name: String, is_bot: bool = false) -> OxAvatar:
	var avatar := OxAvatar.new()
	if is_bot:
		avatar.add_child(OxIcon.create(&"bot", 20.0, &"surface"))
		return avatar
	var initial := OxLabel.create(player_name.strip_edges().left(1).to_upper(), &"OxOnAccent")
	initial.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.add_child(initial)
	return avatar


func _init() -> void:
	theme_type_variation = &"OxAvatarBox"
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
