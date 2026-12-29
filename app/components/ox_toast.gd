class_name OxToast
extends PanelContainer

const SECONDS := 2.2


static func show_in(host: Control, key: String, seconds: float = SECONDS) -> OxToast:
	var toast := OxToast.new()
	var label := OxLabel.create(key, &"", true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_child(label)
	toast.theme_type_variation = &"OxRaised"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(toast)
	toast.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, Tokens.PAGE_MARGIN
	)
	toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	OxMotion.fade_in(toast, OxMotion.QUICK)
	toast._expire(seconds)
	return toast


func _expire(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if is_inside_tree():
		await OxMotion.fade_out(self)
		queue_free()
