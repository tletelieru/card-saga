class_name OxPanel
extends PanelContainer

const FRAME := 3.0

var highlighted := false:
	set(value):
		highlighted = value
		queue_redraw()
var content := VBoxContainer.new()


static func create(raised: bool = false) -> OxPanel:
	var panel := OxPanel.new()
	if raised:
		panel.theme_type_variation = &"OxRaised"
	return panel


func _draw() -> void:
	if not highlighted:
		return
	var color := get_theme_color(&"gold", ThemeBuilder.TYPE)
	var corner := float(Tokens.PIXEL)
	for y: float in [0.0, size.y - FRAME]:
		draw_rect(Rect2(corner, y, size.x - corner * 2.0, FRAME), color)
	for x: float in [0.0, size.x - FRAME]:
		draw_rect(Rect2(x, corner, FRAME, size.y - corner * 2.0), color)


func _init() -> void:
	content.add_theme_constant_override(&"separation", Tokens.GAP)
	add_child(content)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
