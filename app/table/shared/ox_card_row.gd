class_name OxCardRow
extends HFlowContainer


static func create(cards: PackedInt32Array, card_size: Vector2 = OxCard.SMALL) -> OxCardRow:
	var row := OxCardRow.new()
	for card in cards:
		row.add_child(OxCard.create(card, card_size))
	return row


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"h_separation", 4)
	add_theme_constant_override(&"v_separation", 4)
