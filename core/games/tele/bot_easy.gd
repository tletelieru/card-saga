class_name TeleEasyBot
extends Bot

const MISTAKE_RATE := 0.3
const DOUBT := 0.9

var _solver := TeleSolver.new()


func choose(
	view: Dictionary, legal: Array[Dictionary], seed_value: int, _budget_ms: int
) -> Dictionary:
	return pick(view, legal, Rng.new(seed_value))


func pick(view: Dictionary, legal: Array[Dictionary], rng: Rng) -> Dictionary:
	var hand: PackedInt32Array = view["hand"]
	var trump: int = view["trump"]
	if not view["drawn"]:
		return _pick_draw(view, legal)
	var out := TeleSearch.best_cover(_solver, view, legal)
	if not out.is_empty():
		return out
	var options := TeleSearch.unique_discards(legal, trump)
	if rng.next() < MISTAKE_RATE:
		var loose := options.filter(
			func(action: Dictionary) -> bool:
				return not TeleRules.is_wild(action["card"] as int, trump)
		)
		if not loose.is_empty():
			return loose[rng.below(loose.size())]
	var best := options[0]
	var best_score := INF
	for action in options:
		var rest := TeleRules.without(hand, action["card"] as int)
		var away := _solver.distance(rest, trump) + rng.next() * DOUBT
		if away < best_score:
			best = action
			best_score = away
	return best


func _pick_draw(view: Dictionary, legal: Array[Dictionary]) -> Dictionary:
	var hand: PackedInt32Array = view["hand"]
	var trump: int = view["trump"]
	var now := _solver.distance(hand, trump)
	for action in legal:
		if action["source"] == TeleModule.DECK:
			continue
		var full := hand.duplicate()
		full.append(TeleSearch.known_card(view, action["source"] as StringName))
		for card in full:
			if _solver.distance(TeleRules.without(full, card), trump) < now:
				return action
	return legal[0]
