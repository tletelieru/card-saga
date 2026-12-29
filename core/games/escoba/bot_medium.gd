class_name EscobaMediumBot
extends Bot


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	return EscobaSoplada.turn_only(legal)[EscobaPlayout.from_view(view).pick(rng)]


func react(_view: Dictionary, actions: Array[Dictionary], seed_value: int) -> Dictionary:
	return EscobaSoplada.react(actions, Rng.new(seed_value), 0.7, 800.0, 1600.0)
