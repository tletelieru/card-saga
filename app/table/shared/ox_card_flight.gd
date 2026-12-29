class_name OxCardFlight
extends RefCounted


static func fly(
	layer: Control, card: OxCard, from: Vector2, to: Vector2, duration: float = OxMotion.NORMAL
) -> void:
	layer.add_child(card)
	card.position = _local(layer, card, from)
	await OxMotion.move(card, _local(layer, card, to), duration)


static func gather(layer: Control, cards: Array[OxCard], to: Vector2) -> void:
	for card in cards:
		OxMotion.move(card, _local(layer, card, to), OxMotion.NORMAL)
		OxMotion.fade_out(card, OxMotion.NORMAL)
	await OxMotion.pause(layer, OxMotion.seconds(OxMotion.NORMAL))
	for card: Variant in cards:
		if is_instance_valid(card):
			(card as OxCard).queue_free()


static func _local(layer: Control, card: OxCard, center: Vector2) -> Vector2:
	return center - layer.global_position - card.size / 2.0
