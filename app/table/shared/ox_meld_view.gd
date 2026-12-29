class_name OxMeldView
extends Control

const STEP := 17.0


static func create(
	cards: PackedInt32Array,
	dimmed: bool = false,
	card_size: Vector2 = OxCard.SMALL,
	step: float = STEP
) -> OxMeldView:
	var meld := OxMeldView.new()
	for index in cards.size():
		var card := OxCard.create(cards[index], card_size)
		card.position.x = step * index
		card.dimmed = dimmed
		meld.add_child(card)
	meld.custom_minimum_size = Vector2(width_of(cards.size(), card_size, step), card_size.y)
	return meld


static func width_of(count: int, card_size: Vector2 = OxCard.SMALL, step: float = STEP) -> float:
	return card_size.x + step * maxi(count - 1, 0)


static func row(melds: Array[PackedInt32Array], loose: PackedInt32Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 6)
	flow.add_theme_constant_override(&"v_separation", 4)
	for cards in melds:
		flow.add_child(create(cards))
	if not loose.is_empty():
		flow.add_child(create(loose, true))
	return flow


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
