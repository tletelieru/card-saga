class_name OxOutcome
extends Control

const SECONDS := 3.0
const FADE_SECONDS := 0.7
const PIECES := 70
const GRID := float(Tokens.PIXEL)
const CONFETTI := Vector2(GRID * 2.0, GRID * 2.0)
const DROP := Vector2(GRID, GRID * 5.0)

var won := false
var elapsed := 0.0
var _pieces: Array[Vector4] = []


static func create(has_won: bool) -> OxOutcome:
	var outcome := OxOutcome.new()
	outcome.won = has_won
	return outcome


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in PIECES:
		_pieces.append(Vector4(randf(), randf(), randf_range(0.7, 1.3), randf() * TAU))


func _ready() -> void:
	if OxMotion.reduced:
		queue_free()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= SECONDS:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fade := clampf((SECONDS - elapsed) / FADE_SECONDS, 0.0, 1.0)
	var rain := Tokens.DARK[&"mute"]
	var gold := get_theme_color(&"gold", ThemeBuilder.TYPE)
	for index in _pieces.size():
		var piece := _pieces[index]
		var sway := sin(elapsed * 4.0 + piece.w) * GRID * 5.0 if won else 0.0
		var fall := elapsed * piece.z * size.y * (0.55 if won else 0.8)
		var start := -piece.y * size.y * 0.9
		var spot := Vector2(piece.x * size.x + sway, start + fall).snappedf(GRID)
		var color := rain
		if won:
			color = Tokens.ONE_HUES[index % 4] if index % 2 == 0 else gold
		color.a = fade
		draw_rect(Rect2(spot, CONFETTI if won else DROP), color)
