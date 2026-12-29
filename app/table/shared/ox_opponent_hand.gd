class_name OxOpponentHand
extends Control

const BACK := Vector2(22, 32)
const MOST_SHOWN := 7

var count := 0:
	set(value):
		count = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(BACK.x, BACK.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var shown := mini(count, MOST_SHOWN)
	if shown == 0:
		return
	var accent := get_theme_color(&"accent", ThemeBuilder.TYPE)
	var step := 7.0
	if shown > 1:
		step = minf(step, (size.x - BACK.x) / (shown - 1))
	var x := roundf((size.x - BACK.x - step * (shown - 1)) / 2.0)
	for index in shown:
		var area := Rect2(Vector2(roundf(x + step * index), 0.0), BACK)
		OxCard.draw_stepped(self, area, 2.0, 1, Tokens.CARD[&"edge"])
		OxCard.draw_stepped(self, area.grow(-2.0), 2.0, 1, Tokens.CARD[&"face"])
		OxCard.draw_stripes(self, area.grow(-4.0), accent)
