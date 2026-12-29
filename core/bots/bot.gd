@abstract class_name Bot
extends RefCounted

@abstract func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, budget_ms: int
) -> Dictionary


func job(_view: Dictionary, _legal: Array[Dictionary], _seed_value: int) -> SearchJob:
	return null


func react(_view: Dictionary, _actions: Array[Dictionary], _seed_value: int) -> Dictionary:
	return {}
