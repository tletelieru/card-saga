class_name OxDeckPile
extends OxPile

const STEP := 3.0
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
	return Vector2(STEP, -STEP) * (index - (_shown.size() - 1) / 2.0)
