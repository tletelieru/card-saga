class_name OxCardFlight
extends RefCounted


static func fly(
	layer: Control, card: OxCard, from: Vector2, to: Vector2, duration: float = OxMotion.NORMAL
) -> void:
	layer.add_child(card)
	card.position = _local(layer, card, from)
	await OxMotion.move(card, _local(layer, card, to), duration)


static func _local(layer: Control, card: OxCard, center: Vector2) -> Vector2:
	return center - layer.global_position - card.size / 2.0
