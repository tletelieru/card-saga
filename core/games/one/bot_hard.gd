class_name OneHardBot
extends Bot

const CATCH_RATE := 1.0
const LATE_MS := 300


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	return OnePolicy.create(view, true).pick(legal, rng, CATCH_RATE)


func react(_view: Dictionary, actions: Array[Dictionary], _seed_value: int) -> Dictionary:
	return OnePolicy.late_call(actions, LATE_MS)
