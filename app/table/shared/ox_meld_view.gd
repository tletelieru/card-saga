class_name OxMeldView
extends Control

const STEP := 17.0


static func create(cards: PackedInt32Array, dimmed: bool = false) -> OxMeldView:
	var meld := OxMeldView.new()
	for index in cards.size():
		var card := OxCard.create(cards[index], OxCard.SMALL)
		card.position.x = STEP * index
		card.dimmed = dimmed
		meld.add_child(card)
	meld.custom_minimum_size = Vector2(
		OxCard.SMALL.x + STEP * maxi(cards.size() - 1, 0), OxCard.SMALL.y
	)
	return meld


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
