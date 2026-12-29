class_name TeleHardBot
extends SearchBot


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return TeleSearch.create(view, legal, seed_value, 1, 0.5)
