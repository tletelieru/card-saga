class_name OxOneFace
extends RefCounted

const HUE_KEYS: Array[String] = ["HUE_RED", "HUE_YELLOW", "HUE_GREEN", "HUE_BLUE"]
const MARKS: Array[StringName] = [&"mark_red", &"mark_yellow", &"mark_green", &"mark_blue"]
const ICONS: Dictionary[int, StringName] = {OneDeck.SKIP: &"skip", OneDeck.REVERSE: &"reverse"}
const LABELS: Dictionary[int, String] = {
	OneDeck.DRAW_TWO: "+2", OneDeck.DRAW_FOUR: "+4", OneDeck.WILD: ""
}
const UNDERLINED: Array[int] = [6, 9]


static func hue_name(hue: int) -> String:
	return TranslationServer.translate(HUE_KEYS[hue])


static func describe(card: int) -> String:
	var rank := CardCode.rank(card)
	if OneDeck.is_wild(card):
		return TranslationServer.translate(
			"CARD_WILD_FOUR" if rank == OneDeck.DRAW_FOUR else "CARD_WILD"
		)
	var face := _label(rank)
	if rank == OneDeck.SKIP or rank == OneDeck.REVERSE:
		face = TranslationServer.translate("FACE_SKIP" if rank == OneDeck.SKIP else "FACE_REVERSE")
	return TranslationServer.translate("CARD_HUED").format(
		{"face": face, "color": hue_name(CardCode.suit(card))}
	)


static func draw(canvas: Control, card: int, area: Rect2, pixel: float) -> void:
	var rank := CardCode.rank(card)
	var wild := OneDeck.is_wild(card)
	var hue := 0 if wild else CardCode.suit(card)
	OxCard.draw_stepped(canvas, area, pixel, 1, Tokens.ONE_WILD if wild else Tokens.ONE_HUES[hue])
	var ink := Tokens.ONE_INKS[0 if wild else hue]
	var middle := Vector2(canvas.size.x / 2.0, canvas.size.y * 0.58)
	if wild:
		_draw_quarters(canvas, Vector2(canvas.size.x / 2.0, canvas.size.y * 0.62), pixel)
	else:
		_draw_mark(canvas, hue, area, pixel, ink)
		_draw_middle(canvas, rank, middle, ink)
	_draw_corner(canvas, rank, area.position + Vector2.ONE * pixel * 0.7, ink)


static func draw_swatch(
	canvas: Control, hue: int, area: Rect2, pixel: float, high: float = 0.5
) -> void:
	OxCard.draw_stepped(canvas, area, pixel, 1, Tokens.ONE_HUES[hue])
	var side := floorf(minf(area.size.x, area.size.y) * 0.5)
	var middle := area.position + area.size * Vector2(0.5, high)
	var place := Rect2(middle - Vector2.ONE * side / 2.0, Vector2.ONE * side)
	OxIcon.draw_shape(canvas, MARKS[hue], place, Tokens.ONE_INKS[hue])


static func _label(rank: int) -> String:
	return LABELS.get(rank, str(rank))


static func _draw_quarters(canvas: Control, middle: Vector2, pixel: float) -> void:
	var half := floorf(canvas.size.x * 0.3)
	for hue in OneDeck.HUES:
		var corner := middle.floor() - Vector2(half * float(hue % 2 == 0), half * float(hue < 2))
		canvas.draw_rect(Rect2(corner, Vector2.ONE * (half - pixel / 2.0)), Tokens.ONE_HUES[hue])


static func _draw_mark(canvas: Control, hue: int, area: Rect2, pixel: float, ink: Color) -> void:
	var side := maxf(7.0, floorf(canvas.size.x * 0.2))
	var place := Vector2(area.end.x - side - pixel, area.position.y + pixel)
	OxIcon.draw_shape(canvas, MARKS[hue], Rect2(place, Vector2.ONE * side), ink)


static func _draw_middle(canvas: Control, rank: int, middle: Vector2, ink: Color) -> void:
	if ICONS.has(rank):
		var side := floorf(canvas.size.x * 0.5)
		OxIcon.draw_shape(
			canvas,
			ICONS[rank],
			Rect2(middle - Vector2.ONE * side / 2.0 + Vector2(0, side * 0.1), Vector2.ONE * side),
			ink
		)
		return
	var text_size := roundi(canvas.size.x * 0.68)
	var font := canvas.get_theme_default_font()
	var width := font.get_string_size(_label(rank), HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	var from := Vector2(middle.x - width / 2.0, middle.y + font.get_ascent(text_size) * 0.42)
	_draw_text(canvas, rank, from, text_size, ink)


static func _draw_corner(canvas: Control, rank: int, corner: Vector2, ink: Color) -> void:
	if ICONS.has(rank):
		var side := floorf(canvas.size.x * 0.26)
		OxIcon.draw_shape(
			canvas, ICONS[rank], Rect2(corner + Vector2(1, 1), Vector2.ONE * side), ink
		)
		return
	var text_size := roundi(canvas.size.x * 0.4)
	var ascent := canvas.get_theme_default_font().get_ascent(text_size)
	_draw_text(canvas, rank, corner + Vector2(1.0, ascent * 0.88), text_size, ink)


static func _draw_text(
	canvas: Control, rank: int, from: Vector2, text_size: int, ink: Color
) -> void:
	var font := canvas.get_theme_default_font()
	var text := _label(rank)
	canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)
	if rank in UNDERLINED:
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		var thick := maxf(1.0, roundf(text_size * 0.07))
		canvas.draw_rect(Rect2(from + Vector2(0.0, thick), Vector2(width, thick)), ink)
