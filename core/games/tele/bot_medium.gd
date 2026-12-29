class_name TeleMediumBot
extends SearchBot


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return TeleSearch.create(view, legal, seed_value, 0, 2.0)
