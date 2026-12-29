class_name TrebolMediumBot
extends SearchBot


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return TrebolSearch.create(view, legal, seed_value, TrebolSearch.NOBODY)
