class_name OxSplit
extends BoxContainer

const SHORT := 230.0
const NARROW_SHARE := 0.42
const TALL_SHARE := 150.0


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", Tokens.GAP)
	resized.connect(_arrange)


func _arrange() -> void:
	vertical = size.y >= SHORT
	var second := get_child(1) as Control
	if vertical:
		second.custom_minimum_size = Vector2(0.0, TALL_SHARE)
		second.size_flags_vertical = Control.SIZE_FILL
		second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		second.custom_minimum_size = Vector2(size.x * NARROW_SHARE, 0.0)
		second.size_flags_vertical = Control.SIZE_EXPAND_FILL
		second.size_flags_horizontal = Control.SIZE_FILL


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO
