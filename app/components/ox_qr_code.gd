class_name OxQrCode
extends Control

const QUIET := 3
const INK := Color("#111111")
const PAPER := Color("#ffffff")

var text := "":
	set(value):
		if value == text:
			return
		text = value
		_code = QrEncoder.encode(value)
		queue_redraw()
var _code: QrEncoder


static func create(side: float) -> OxQrCode:
	var code := OxQrCode.new()
	code.custom_minimum_size = Vector2(side, side)
	code.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	code.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return code


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	if _code == null:
		return
	var cells := _code.size + QUIET * 2
	var cell := size.x / cells
	for y in _code.size:
		for x in _code.size:
			if _code.is_dark(x, y):
				var from := (Vector2(x + QUIET, y + QUIET) * cell).round()
				var to := (Vector2(x + QUIET + 1, y + QUIET + 1) * cell).round()
				draw_rect(Rect2(from, to - from), INK)
