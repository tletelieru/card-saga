class_name OxMotion
extends RefCounted

const QUICK := 0.12
const NORMAL := 0.22
const SLOW := 0.4
const TRAVEL := 0.48
const SETTLE := 0.3
const SHAKES := 6
const SHAKE_SECONDS := 0.07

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
	var tween := _tween(node).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, ^"position", target, duration)
	await tween.finished


static func travel(node: Control, target: Vector2, duration: float = TRAVEL) -> void:
	if reduced or duration <= 0.0:
		node.position = target
		node.scale = Vector2.ONE
		return
	var tween := _tween(node).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, ^"position", target, duration)
	tween.parallel().tween_property(node, ^"scale", Vector2.ONE, duration)
	await tween.finished


static func shrink(node: Control, target: Rect2, duration: float = TRAVEL) -> void:
	if reduced or duration <= 0.0:
		node.position = target.position
		node.scale = target.size / node.size
		return
	var tween := _tween(node).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, ^"position", target.position, duration)
	tween.parallel().tween_property(node, ^"scale", target.size / node.size, duration)
	await tween.finished


static func animate(node: Node, step: Callable, duration: float = TRAVEL) -> void:
	if reduced:
		step.call(1.0)
		return
	var tween := _tween(node).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(step, 0.0, 1.0, duration)
	await tween.finished


static func rise(node: Control, distance: float) -> void:
	if reduced:
		return
	node.offset_transform_enabled = true
	node.offset_transform_position = Vector2(0.0, distance)
	_tween(node).set_trans(Tween.TRANS_BACK).tween_property(
		node, ^"offset_transform_position", Vector2.ZERO, SLOW
	)


static func shake(node: Control, distance: float) -> void:
	if reduced:
		return
	node.offset_transform_enabled = true
	var tween := _tween(node)
	for step in SHAKES:
		var side := 1.0 if step % 2 == 0 else -1.0
		var reach := distance * (1.0 - float(step) / SHAKES)
		tween.tween_property(
			node, ^"offset_transform_position", Vector2(side * reach, 0.0), SHAKE_SECONDS
		)
	tween.tween_property(node, ^"offset_transform_position", Vector2.ZERO, SHAKE_SECONDS)


static func _tween(node: Node) -> Tween:
	return node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
