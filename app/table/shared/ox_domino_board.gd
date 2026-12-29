class_name OxDominoBoard
extends Control

const RANKS := 13
const COLUMNS := 4
const COLUMN_GAP := 10.0
const WIDEST := 76.0
const TALLEST := 26.0
const SHORTEST := 15.0
const OPEN := 1.6
const ENDS := 3
const PIXEL := 2.0

var _low := PackedInt32Array([-1, -1, -1, -1])
var _high := PackedInt32Array([-1, -1, -1, -1])
var _gap := -1
var _last := -1
var _moving := -1
var _moving_area := Rect2()


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_board(ends: Array, last: int, without: int) -> void:
	_low = ends[0]
	_high = ends[1]
	_last = last
	_gap = without
	queue_redraw()


func place(ends: Array, card: int, without: int, from: Rect2) -> void:
	var start := Rect2(from.position - global_position, from.size)
	_moving = card
	_moving_area = start
	z_index = 1
	show_board(ends, card, without)
	var target := _area_of(CardCode.suit(card), CardCode.rank(card) - 1)
	await OxMotion.animate(self, _move_card.bind(start, target))
	_moving = -1
	z_index = 0
	queue_redraw()


func _move_card(done: float, start: Rect2, target: Rect2) -> void:
	_moving_area = Rect2(
		start.position.lerp(target.position, done), start.size.lerp(target.size, done)
	)
	queue_redraw()


func _is_short() -> bool:
	return size.y / (RANKS - 1.0 + OPEN) < SHORTEST


func _rows() -> int:
	return ENDS if _is_short() else RANKS


func _step() -> float:
	return minf(TALLEST, floorf(size.y / (_rows() - 1.0 + OPEN)))


func _row_of(suit: int, place: int) -> int:
	if not _is_short():
		return RANKS - 1 - place
	if _low[suit] < 0 or _low[suit] == _high[suit]:
		return 1
	return 0 if place >= _high[suit] else ENDS - 1


func _cell(suit: int, place: int) -> Rect2:
	var step := _step()
	var width := minf(WIDEST, floorf((size.x - COLUMN_GAP * (COLUMNS - 1)) / COLUMNS))
	var all := width * COLUMNS + COLUMN_GAP * (COLUMNS - 1)
	var height := step * (_rows() - 1.0 + OPEN)
	var corner := Vector2(
		(size.x - all) / 2.0 + suit * (width + COLUMN_GAP),
		(size.y - height) / 2.0 + _row_of(suit, place) * step
	)
	return Rect2(corner.round(), Vector2(width, step))


func _draw() -> void:
	for suit in COLUMNS:
		if _low[suit] < 0:
			_draw_start(suit)
			continue
		if _is_short():
			_draw_ends(suit)
			continue
		for place in range(_high[suit], _low[suit] - 1, -1):
			if CardCode.make(suit, place + 1) != _gap:
				_draw_card(suit, place)
	if _moving >= 0:
		_draw_card_in(_moving_area, CardCode.suit(_moving), CardCode.rank(_moving) - 1)


func _draw_ends(suit: int) -> void:
	_draw_card(suit, _high[suit])
	if _low[suit] == _high[suit]:
		return
	_draw_card(suit, _low[suit])
	var middle := (_cell(suit, _high[suit]).end + _cell(suit, _low[suit]).position) / 2.0
	var color := get_theme_color(&"mute", ThemeBuilder.TYPE)
	for offset in 3:
		var dot := middle + Vector2((offset - 1) * PIXEL * 4.0 - PIXEL, PIXEL)
		draw_rect(Rect2(dot.round(), Vector2(PIXEL, PIXEL) * 1.5), color)


func _draw_start(suit: int) -> void:
	var area := _open(_cell(suit, TrebolDomino.CENTER))
	var color := get_theme_color(&"mute", ThemeBuilder.TYPE)
	OxCard.draw_stepped(self, area, PIXEL, 1, color)
	OxCard.draw_stepped(
		self, area.grow(-PIXEL), PIXEL, 1, get_theme_color(&"bg", ThemeBuilder.TYPE)
	)
	_draw_text(area, suit, TrebolDomino.CENTER, color)


func _area_of(suit: int, place: int) -> Rect2:
	var area := _cell(suit, place)
	if place == _low[suit]:
		return _open(area)
	area.size.y += PIXEL * 2.0
	return area


func _draw_card(suit: int, place: int) -> void:
	if CardCode.make(suit, place + 1) != _moving:
		_draw_card_in(_area_of(suit, place), suit, place)


func _draw_card_in(area: Rect2, suit: int, place: int) -> void:
	var is_last := CardCode.make(suit, place + 1) == _last
	OxCard.draw_stepped(self, area, PIXEL, 1, Tokens.CARD[&"best" if is_last else &"edge"])
	var inset := PIXEL * (1.5 if is_last else 1.0)
	OxCard.draw_stepped(self, area.grow(-inset), PIXEL, 1, Tokens.CARD[&"face"])
	_draw_text(area, suit, place, OxCard.color_of(suit))


func _open(cell: Rect2) -> Rect2:
	return Rect2(cell.position, Vector2(cell.size.x, floorf(cell.size.y * OPEN)))


func _draw_text(area: Rect2, suit: int, place: int, color: Color) -> void:
	var font := get_theme_default_font()
	var step := _step()
	var text_size := roundi(step * 0.95)
	var middle := area.position.y + step / 2.0 + PIXEL
	var base := middle + (font.get_ascent(text_size) - font.get_descent(text_size)) / 2.0
	draw_string(
		font,
		Vector2(area.position.x + PIXEL * 4.0, base),
		OxCard.label_of(place + 1),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		text_size,
		color
	)
	var side := roundf(step * 0.62)
	var icon := Vector2(area.end.x - PIXEL * 4.0 - side, middle - side / 2.0)
	OxIcon.draw_shape(self, OxCard.shape_of(suit), Rect2(icon, Vector2(side, side)), color)
