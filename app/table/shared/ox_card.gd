class_name OxCard
extends BaseButton

signal drag_started
signal dropped

enum Deck { SPANISH, FRENCH, ONE }

const SMALL := Vector2(34, 48)
const NORMAL := Vector2(56, 80)
const DRAG_FROM := 8.0
const RAISE := 12.0
const DIMMED := 0.45
const RANKS: Dictionary[int, String] = {
	1: "RANK_ACE", 10: "RANK_JACK", 11: "RANK_KNIGHT", 12: "RANK_KING"
}
const LETTERS: Dictionary[int, String] = {1: "A", 11: "J", 12: "Q", 13: "K"}
const SPANISH: Array[StringName] = [&"oros", &"copas", &"espadas", &"bastos"]
const FRENCH: Array[StringName] = [&"clubs", &"diamonds", &"hearts", &"spades"]
const DECKS: Dictionary[StringName, Deck] = {
	&"trebol": Deck.FRENCH, &"carioca": Deck.FRENCH, &"tele": Deck.FRENCH, &"one": Deck.ONE
}

static var deck := Deck.SPANISH

var card := 0:
	set(value):
		card = value
		accessibility_name = describe(value) if face_up else ""
		queue_redraw()
var face_up := true:
	set(value):
		face_up = value
		queue_redraw()
var selected := false:
	set(value):
		selected = value
		queue_redraw()
var best := false:
	set(value):
		best = value
		queue_redraw()
var dimmed := false:
	set(value):
		dimmed = value
		queue_redraw()
var dragging := false
var draggable := true
var _pressed_at := Vector2.INF
var _deck := deck


static func create(
	card_code: int, card_size: Vector2 = NORMAL, interactive: bool = false
) -> OxCard:
	var node := OxCard.new()
	node.card = card_code
	node.custom_minimum_size = card_size
	node.size = card_size
	if not interactive:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
	return node


static func back(card_size: Vector2 = NORMAL) -> OxCard:
	var node := create(0, card_size)
	node.face_up = false
	return node


static func use_deck_of(game: StringName) -> void:
	deck = DECKS.get(game, Deck.SPANISH)


static func is_joker(card_code: int) -> bool:
	return deck != Deck.ONE and FrenchDeck.is_joker(card_code)


static func suit_key(suit: int) -> String:
	return "SUIT_%s" % String(shape_of(suit)).to_upper()


static func shape_of(suit: int) -> StringName:
	return FRENCH[suit] if deck == Deck.FRENCH else SPANISH[suit]


static func color_of(suit: int) -> Color:
	return Tokens.FRENCH_SUITS[suit] if deck == Deck.FRENCH else Tokens.SPANISH_SUITS[suit]


static func label_of(rank: int) -> String:
	return LETTERS.get(rank, str(rank)) if deck == Deck.FRENCH else str(rank)


static func describe(card_code: int) -> String:
	if deck == Deck.ONE:
		return OxOneFace.describe(card_code)
	if is_joker(card_code):
		return TranslationServer.translate("CARD_JOKER")
	var rank := CardCode.rank(card_code)
	var names := LETTERS if deck == Deck.FRENCH else RANKS
	var name_key: String = names.get(rank, str(rank))
	return (
		TranslationServer
		. translate("CARD_NAME")
		. format(
			{
				"rank": TranslationServer.translate(name_key),
				"suit": TranslationServer.translate(suit_key(CardCode.suit(card_code))),
			}
		)
	)


func _init() -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			_pressed_at = button.position
		else:
			_pressed_at = Vector2.INF
			if dragging:
				dropped.emit()
				set_deferred(&"dragging", false)
	elif event is InputEventMouseMotion and _pressed_at.is_finite():
		var moved := (event as InputEventMouseMotion).position - _pressed_at
		if draggable and not dragging and moved.length() > DRAG_FROM:
			dragging = true
			drag_started.emit()
		if dragging:
			position += moved


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	var pixel := pixel_of(size)
	var full := Rect2(Vector2.ZERO, size)
	draw_stepped(self, full, pixel, 2, _edge_color())
	var framed := selected or best
	var inside := full.grow(-pixel * (1.5 if framed else 1.0))
	draw_stepped(self, inside, pixel, 1, Tokens.CARD[&"face"])
	if face_up:
		_draw_face(pixel, inside)
	else:
		draw_stripes(self, full.grow(-pixel * 2.0), get_theme_color(&"accent", ThemeBuilder.TYPE))
	if dimmed:
		draw_stepped(self, inside, pixel, 1, Color(Tokens.CARD[&"edge"], DIMMED))


static func pixel_of(card_size: Vector2) -> float:
	return 2.0 if card_size.x <= SMALL.x else 3.0


static func draw_stepped(
	canvas: CanvasItem, area: Rect2, pixel: float, steps: int, color: Color
) -> void:
	for step in steps + 1:
		var inset := (steps - step) * pixel
		var top := step * pixel
		var next := pixel if step < steps else area.size.y - top * 2.0
		var from := area.position + Vector2(inset, top)
		var width := area.size.x - inset * 2.0
		canvas.draw_rect(Rect2(from, Vector2(width, next)), color)
		if step < steps:
			from.y = area.end.y - top - pixel
			canvas.draw_rect(Rect2(from, Vector2(width, next)), color)


func _edge_color() -> Color:
	if has_focus(true) or selected:
		return get_theme_color(&"accent", ThemeBuilder.TYPE)
	return Tokens.CARD[&"best"] if best else Tokens.CARD[&"edge"]


func _draw_face(pixel: float, inside: Rect2) -> void:
	if _deck == Deck.ONE:
		OxOneFace.draw(self, card, inside.grow(-pixel * 0.7), pixel)
		return
	if FrenchDeck.is_joker(card):
		_draw_joker(pixel)
		return
	var suit := CardCode.suit(card)
	var color := color_of(suit)
	var font := get_theme_default_font()
	var text_size := roundi(size.x * 0.46)
	var corner := Vector2(pixel * 2.0 + 1.0, pixel * 1.5 + font.get_ascent(text_size) * 0.92)
	draw_string(
		font, corner, label_of(CardCode.rank(card)), HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color
	)
	var side := floorf(size.x * 0.5)
	var middle := Vector2(size.x / 2.0, size.y * 0.62)
	OxIcon.draw_shape(
		self, shape_of(suit), Rect2(middle - Vector2.ONE * side / 2.0, Vector2.ONE * side), color
	)


func _draw_joker(pixel: float) -> void:
	var middle := Vector2(size.x / 2.0, size.y * 0.62)
	for part: Array in [
		[Vector2.ONE * pixel * 2.0, 0.3], [middle - size.x * Vector2.ONE * 0.3, 0.6]
	]:
		var side: float = floorf(size.x * part[1])
		OxIcon.draw_shape(
			self, &"star", Rect2(part[0] as Vector2, Vector2.ONE * side), Tokens.JOKER
		)


static func draw_suit(canvas: CanvasItem, suit: int, area: Rect2) -> void:
	OxIcon.draw_shape(canvas, shape_of(suit), area, color_of(suit))


static func draw_slot(canvas: Control, area: Rect2) -> void:
	var slot := area.grow(-1.5)
	var color := canvas.get_theme_color(&"mute", ThemeBuilder.TYPE)
	var corners: Array[Vector2] = [
		slot.position,
		Vector2(slot.end.x, slot.position.y),
		slot.end,
		Vector2(slot.position.x, slot.end.y)
	]
	for index in 4:
		var next := corners[(index + 1) % 4]
		var toward := (next - corners[index]).normalized() * 6.0
		canvas.draw_dashed_line(corners[index] + toward, next - toward, color, 3.0, 6.0)


static func draw_stripes(canvas: CanvasItem, area: Rect2, accent: Color) -> void:
	var cell := 2.0
	var columns := floori(area.size.x / cell)
	var rows := floori(area.size.y / cell)
	for y in rows:
		var start := -1
		for x in columns + 1:
			var filled := x < columns and posmod(x + y, 7) < 4
			if filled and start < 0:
				start = x
			elif not filled and start >= 0:
				var from := area.position + Vector2(start, y) * cell
				canvas.draw_rect(Rect2(from, Vector2((x - start) * cell, cell)), accent)
				start = -1
