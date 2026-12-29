class_name BriscaSearchBot
extends SearchBot

var deals: int
var counting: bool
var exact_cards: int


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return BriscaSearch.create(view, legal, seed_value, deals, counting, exact_cards)
