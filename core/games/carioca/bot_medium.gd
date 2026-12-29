class_name CariocaMediumBot
extends Bot


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return CariocaBrain.create(CariocaBrain.MEDIUM, view, legal, Rng.new(seed_value)).pick()
