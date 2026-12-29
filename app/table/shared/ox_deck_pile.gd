class_name OxDeckPile
extends OxPile

const MOST_SHOWN := 5
const CARDS_PER_LAYER := 12

var label_key := "DECK_LEFT"
var count := 0:
	set(value):
		count = value
		set_label(tr(label_key).format({"number": count}))
		_fill()


func _fill() -> void:
	var backs: Array[OxCard] = []
	for layer in mini(ceili(float(count) / CARDS_PER_LAYER), MOST_SHOWN):
		backs.append(OxCard.back(_card_size))
	_show_cards(backs)


func _offset(index: int) -> Vector2:
	var step := OxCard.pixel_of(_card_size) * 2.0
	return Vector2(-step * (index - (_shown.size() - 1) / 2.0), 0.0)
