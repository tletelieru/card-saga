class_name OxPile
extends BaseButton

const SIZES: Array[Vector2] = [OxCard.NORMAL, Vector2(45, 64), OxCard.SMALL]
const MARGIN := 14.0
const LIFT := 10.0
const WIDTH := 92.0

var lifted := false:
	set(value):
		lifted = value
		_place()
var _card_size := OxCard.NORMAL
var _label := OxLabel.literal("", &"OxMuted").centered().one_line()
var _shown: Array[OxCard] = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	resized.connect(_place)


func fit(height: float) -> void:
	for card_size in SIZES:
		_card_size = card_size
		if _needed().y <= height:
			break
	custom_minimum_size = _needed()
	_fill()


func set_label(text: String) -> void:
	_label.text = text
	accessibility_name = text


func top_rect() -> Rect2:
	var corner := _middle() - _card_size / 2.0 + _offset(maxi(_shown.size() - 1, 0))
	return Rect2(global_position + corner.round(), _card_size)


func _fill() -> void:
	pass


func _offset(_index: int) -> Vector2:
	return Vector2.ZERO


func _show_cards(cards: Array[OxCard]) -> void:
	for card in _shown:
		card.queue_free()
	_shown = cards
	for card in cards:
		add_child(card)
	_place()


func _needed() -> Vector2:
	return Vector2(maxf(WIDTH, _card_size.x), _card_size.y + MARGIN * 2.0 + _line())


func _line() -> float:
	var font := _label.get_theme_font(&"font")
	return ceilf(font.get_height(_label.get_theme_font_size(&"font_size")))


func _middle() -> Vector2:
	return Vector2(size.x / 2.0, MARGIN + _card_size.y / 2.0)


func _place() -> void:
	queue_redraw()
	_label.position = Vector2(0.0, size.y - _line())
	_label.size = Vector2(size.x, _line())
	for index in _shown.size():
		var card := _shown[index]
		card.pivot_offset = card.size / 2.0
		card.position = (_middle() - card.size / 2.0 + _offset(index)).round()
		var top := index == _shown.size() - 1
		card.selected = top and lifted
		if top and lifted:
			card.position.y -= LIFT


func _draw() -> void:
	if _shown.is_empty():
		OxCard.draw_slot(self, Rect2(_middle() - _card_size / 2.0, _card_size))
