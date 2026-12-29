class_name EscobaHardBot
extends SearchBot


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return EscobaSearch.create(view, legal, seed_value)


func react(_view: Dictionary, actions: Array[Dictionary], seed_value: int) -> Dictionary:
	return EscobaSoplada.react(actions, Rng.new(seed_value), 0.97, 300.0, 900.0)
