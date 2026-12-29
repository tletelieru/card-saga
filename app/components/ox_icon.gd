class_name OxIcon
extends Control

@export var shape: StringName = &"gear":
	set(value):
		shape = value
		queue_redraw()
@export var tone: StringName = &"ink":
	set(value):
		tone = value
		queue_redraw()
@export var side := 22.0:
	set(value):
		side = value
		custom_minimum_size = Vector2(side, side)
		queue_redraw()
@export var game: StringName = &"":
	set(value):
		game = value
		queue_redraw()


static func create(
	icon_shape: StringName, icon_side: float = 22.0, icon_tone: StringName = &"ink"
) -> OxIcon:
	var icon := OxIcon.new()
	icon.shape = icon_shape
	icon.side = icon_side
	icon.tone = icon_tone
	return icon


func _init() -> void:
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var color := get_theme_color(tone, ThemeBuilder.TYPE)
	if game != &"":
		color = GamePalettes.accent(game, Settings.is_dark())
	draw_shape(self, shape, Rect2(Vector2.ZERO, size), color)


static func draw_shape(
	canvas: CanvasItem, icon_shape: StringName, area: Rect2, color: Color
) -> void:
	var grid := OxIconShapes.grid(icon_shape)
	var cell := minf(area.size.x / grid.x, area.size.y / grid.y)
	var origin := area.position + (area.size - Vector2(grid) * cell) / 2.0
	for run in OxIconShapes.runs(icon_shape):
		var corner := (origin + Vector2(run.position) * cell).floor()
		var end := (origin + Vector2(run.end) * cell).floor()
		canvas.draw_rect(Rect2(corner, end - corner), color)
