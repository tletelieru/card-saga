class_name OxCardFlight
extends RefCounted


static func fly(
	layer: Control, card: OxCard, from: Rect2, to: Rect2, duration: float = OxMotion.TRAVEL
) -> void:
	var full := from.size if from.size.x > to.size.x else to.size
	card.custom_minimum_size = full
	card.size = full
	layer.add_child(card)
	start_at(card, from)
	card.z_index = 1
	await OxMotion.shrink(card, _local(layer, to), duration)
	card.z_index = 0


static func start_at(card: OxCard, from: Rect2) -> void:
	card.scale = from.size / card.size
	card.global_position = from.position


static func gather(layer: Control, cards: Array[OxCard], to: Rect2, onto_pile: bool) -> void:
	for card in cards:
		card.z_index = 1
		OxMotion.shrink(card, _local(layer, to))
		if not onto_pile:
			OxMotion.fade_out(card, OxMotion.TRAVEL)
	await OxMotion.pause(layer, OxMotion.seconds(OxMotion.TRAVEL / 2.0))
	if onto_pile:
		for card: Variant in cards:
			if is_instance_valid(card):
				(card as OxCard).face_up = false
	if not is_instance_valid(layer):
		return
	await OxMotion.pause(layer, OxMotion.seconds(OxMotion.TRAVEL / 2.0))
	for card: Variant in cards:
		if is_instance_valid(card):
			(card as OxCard).queue_free()


static func _local(layer: Control, area: Rect2) -> Rect2:
	return Rect2(area.position - layer.global_position, area.size)
