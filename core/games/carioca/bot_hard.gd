class_name CariocaHardBot
extends SearchBot


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return CariocaBrain.create(CariocaBrain.HARD, view, legal, Rng.new(seed_value))
