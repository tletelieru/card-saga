class_name OneEasyBot
extends Bot

const CALL_RATE := 0.4
const CATCH_RATE := 0.4
const FORGET_RATE := 0.5
const LATE_MS := 1600


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	for part: Array in [[OneModule.CATCH, CATCH_RATE], [OneModule.CALL, CALL_RATE]]:
		var action := OnePolicy.first(legal, part[0] as StringName)
		if not action.is_empty() and rng.next() < part[1]:
			return action
	if view["choosing"]:
		return legal[legal.size() - OneDeck.HUES + rng.below(OneDeck.HUES)]
	var plays := legal.filter(
		func(action: Dictionary) -> bool: return action["type"] == OneModule.PLAY
	)
	for card in view["hand"] as PackedInt32Array:
		for action: Dictionary in plays:
			if action["card"] == card and not OneDeck.is_wild(card):
				return action
	if plays.is_empty():
		return OnePolicy.fallback(legal)
	return plays[rng.below(OneDeck.HUES)]


func react(_view: Dictionary, actions: Array[Dictionary], seed_value: int) -> Dictionary:
	if Rng.new(seed_value).next() < FORGET_RATE:
		return {}
	return OnePolicy.late_call(actions, LATE_MS)
