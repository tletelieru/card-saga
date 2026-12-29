class_name EscobaHardBot
extends Bot


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, budget_ms: int
) -> Dictionary:
	var search := job(view, legal, seed_value)
	if search.actions.size() == 1:
		return search.actions[0]
	if budget_ms > 0:
		search.deadline_usec = Time.get_ticks_usec() + budget_ms * 1000
	search.run(0, 1)
	return SearchJob.best_action([search])


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return EscobaSearch.create(view, legal, seed_value)


func react(_view: Dictionary, actions: Array[Dictionary], seed_value: int) -> Dictionary:
	return EscobaSoplada.react(actions, Rng.new(seed_value), 0.97, 300.0, 900.0)
