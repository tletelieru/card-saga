class_name TrebolEasyBot
extends Bot


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	if legal[0]["type"] == &"pass":
		return legal[0]
	var options := PackedInt32Array()
	for action in legal:
		options.append(FrenchDeck.index_of(action["card"] as int))
	var players: int = view["players"]
	var contract: int = view["round"] - 1
	if contract == TrebolRules.DOMINO:
		var hand := FrenchDeck.indexes_of(view["hand"] as PackedInt32Array)
		return legal[options.find(TrebolPolicy.domino(options, hand, players, rng))]
	var hidden := TrebolPolicy.masks(TrebolKnowledge.unseen(view))
	var current := FrenchDeck.indexes_of(view["current"] as PackedInt32Array)
	var chosen := TrebolPolicy.trick(options, hidden, current, contract, players, rng)
	return legal[options.find(chosen)]
