class_name EscobaSoplada
extends RefCounted

const REAL_DELAY_MS := 700


static func blow(
	actions: Array[Dictionary], rng: Rng, notice: float, fastest: float, slowest: float
) -> Dictionary:
	var best := {}
	for action in actions:
		if action["type"] == &"soplar" and (best.is_empty() or _size(action) > _size(best)):
			best = action
	if best.is_empty() or rng.next() >= notice:
		return {}
	return {"action": best, "delay_ms": fastest + rng.next() * (slowest - fastest)}


static func react(
	actions: Array[Dictionary], rng: Rng, notice: float, fastest: float, slowest: float
) -> Dictionary:
	for action in actions:
		if action["type"] == &"real_table":
			return {"action": action, "delay_ms": float(REAL_DELAY_MS)}
	return blow(actions, rng, notice, fastest, slowest)


static func turn_only(actions: Array[Dictionary]) -> Array[Dictionary]:
	return actions.filter(
		func(action: Dictionary) -> bool: return action["type"] in [&"play", &"real_hand"]
	)


static func missed(
	view: Dictionary, actions: Array[Dictionary], rate: float, rng: Rng
) -> Dictionary:
	var blind := actions.filter(
		func(action: Dictionary) -> bool: return leaves_soplada(view, action)
	)
	if blind.is_empty() or rng.next() >= rate:
		return {}
	return blind[rng.below(blind.size())]


static func leaves_soplada(view: Dictionary, action: Dictionary) -> bool:
	if action["type"] != &"play" or not (action["capture"] as PackedInt32Array).is_empty():
		return false
	return not (
		EscobaRules.captures(action["card"] as int, view["table"] as PackedInt32Array).is_empty()
	)


static func _size(action: Dictionary) -> int:
	return (action["cards"] as PackedInt32Array).size()
