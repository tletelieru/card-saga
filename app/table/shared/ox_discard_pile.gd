class_name OxDiscardPile
extends OxPile

const MOST_SHOWN := 3
const TURN_DEGREES := 9.0

var cards := PackedInt32Array():
	set(value):
		cards = value
		_fill()


func _fill() -> void:
	var faces: Array[OxCard] = []
	var last := cards.slice(-MOST_SHOWN)
	for index in last.size():
		var face := OxCard.create(last[index], _card_size)
		face.rotation_degrees = (index - last.size() + 1) * TURN_DEGREES
		faces.append(face)
	_show_cards(faces)
	accessibility_description = "" if cards.is_empty() else OxCard.describe(cards[-1])
