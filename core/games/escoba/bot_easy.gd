class_name EscobaEasyBot
extends Bot

const MISS := 0.3
const MISSED_REAL := 0.4


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	var actions := EscobaSoplada.turn_only(legal)
	if actions[0]["type"] == &"real_hand" and rng.next() >= MISSED_REAL:
		return actions[0]
	var missed := EscobaSoplada.missed(view, actions, MISS, rng)
	if not missed.is_empty():
		return missed
	var best: Array[Dictionary] = []
	var biggest := -1
	for action in actions:
		if action["type"] != &"play":
			continue
		var size := (action["capture"] as PackedInt32Array).size()
		if size > biggest:
			biggest = size
			best.clear()
		if size == biggest:
			best.append(action)
	return best[rng.below(best.size())]


func react(_view: Dictionary, actions: Array[Dictionary], seed_value: int) -> Dictionary:
	var rng := Rng.new(seed_value)
	if actions[0]["type"] == &"real_table" and rng.next() < MISSED_REAL:
		return {}
	return EscobaSoplada.react(actions, rng, 0.35, 1400.0, 2300.0)
