class_name OxPileRow
extends HBoxContainer

var _piles: Array[OxPile] = []


static func create(piles: Array[OxPile]) -> OxPileRow:
	var row := OxPileRow.new()
	row._piles = piles
	for pile in piles:
		row.add_child(pile)
	return row


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	resized.connect(_fit)


func lift(chosen: OxPile) -> void:
	for pile in _piles:
		pile.lifted = pile == chosen


func _fit() -> void:
	for pile in _piles:
		pile.fit(size.y)


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO
