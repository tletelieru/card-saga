class_name OxMotion
extends RefCounted

const QUICK := 0.12
const NORMAL := 0.22
const SLOW := 0.4

static var reduced := false


static func seconds(duration: float) -> float:
	return 0.0 if reduced else duration


static func fade_in(node: CanvasItem, duration: float = NORMAL) -> void:
	if reduced:
		node.modulate.a = 1.0
		return
	node.modulate.a = 0.0
	_tween(node).tween_property(node, ^"modulate:a", 1.0, duration)


static func fade_out(node: CanvasItem, duration: float = NORMAL) -> void:
	if reduced:
		node.modulate.a = 0.0
		return
	var tween := _tween(node)
	tween.tween_property(node, ^"modulate:a", 0.0, duration)
	await tween.finished


static func pause(node: Node, duration: float) -> void:
	await node.get_tree().create_timer(duration).timeout


static func move(node: Control, target: Vector2, duration: float = NORMAL) -> void:
	if reduced or duration <= 0.0:
		node.position = target
		return
	var tween := _tween(node)
	tween.tween_property(node, ^"position", target, duration)
	await tween.finished


static func _tween(node: Node) -> Tween:
	return node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
