class_name BriscaEasyBot
extends Bot


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	var options := BriscaSearch.with_golpe(legal)
	if options.size() == 1:
		return options[0]
	var cards := PackedInt32Array()
	for action in options:
		cards.append(BriscaRules.to_index(action["card"] as int))
	var current := BriscaRules.to_indexes(view["current"] as PackedInt32Array)
	var trump := CardCode.suit(view["trump"] as int)
	var chosen := BriscaPolicy.easy(cards, current, trump, view["players"] as int, rng)
	return options[cards.find(chosen)]
