class_name OxOpponentHand
extends Control

const BACK := Vector2(22, 32)
const MOST_SHOWN := 7
const STEP := 7.0
const NO_CARD := -1
const TEXT_SIZE := 15
const SUIT_SIDE := 12.0

var count := 0:
	set(value):
		count = value
		queue_redraw()

var expected := 0
var open_card := NO_CARD:
	set(value):
		open_card = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(BACK.x, BACK.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func slot(index: int, total: int) -> Rect2:
	var shown := clampi(maxi(total, expected), 1, MOST_SHOWN)
	var step := STEP
	if shown > 1:
		step = minf(step, (size.x - BACK.x) / (shown - 1))
	var x := roundf((size.x - BACK.x - step * (shown - 1)) / 2.0)
	return Rect2(Vector2(roundf(x + step * mini(index, shown - 1)), 0.0), BACK)


func _draw() -> void:
	var shown := mini(count, MOST_SHOWN)
	if shown == 0:
		return
	var accent := get_theme_color(&"accent", ThemeBuilder.TYPE)
	for index in shown:
		var area := slot(index, count)
		OxCard.draw_stepped(self, area, 2.0, 1, Tokens.CARD[&"edge"])
		OxCard.draw_stepped(self, area.grow(-2.0), 2.0, 1, Tokens.CARD[&"face"])
		if open_card != NO_CARD and index == shown - 1:
			_draw_open(area)
		else:
			OxCard.draw_stripes(self, area.grow(-4.0), accent)


func _draw_open(area: Rect2) -> void:
	var suit := CardCode.suit(open_card)
	var color := OxCard.color_of(suit)
	var font := get_theme_default_font()
	var line := area.position + Vector2(0.0, font.get_ascent(TEXT_SIZE) + 1.0)
	var text := OxCard.label_of(CardCode.rank(open_card))
	draw_string(font, line, text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, TEXT_SIZE, color)
	var corner := area.end - Vector2((area.size.x + SUIT_SIDE) / 2.0, SUIT_SIDE + 3.0)
	OxCard.draw_suit(self, suit, Rect2(corner, Vector2.ONE * SUIT_SIDE))
