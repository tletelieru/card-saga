class_name OxDiscardPile
extends OxPile

const MOST_SHOWN := 3
const TURN_DEGREES := 9.0

var covered := false
var cards := PackedInt32Array():
	set(value):
		cards = value
		_fill()


func _fill() -> void:
	var faces: Array[OxCard] = []
	var last := cards.slice(-MOST_SHOWN)
	for index in last.size():
		var hidden := covered and index == last.size() - 1
		var face := OxCard.back(_card_size) if hidden else OxCard.create(last[index], _card_size)
		face.rotation_degrees = (index - last.size() + 1) * TURN_DEGREES
		faces.append(face)
	_show_cards(faces)
	var unseen := cards.is_empty() or covered
	accessibility_description = "" if unseen else OxCard.describe(cards[-1])
