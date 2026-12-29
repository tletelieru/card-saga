class_name CariocaScoring
extends RefCounted


static func totals(results: Array[Dictionary], players: int) -> PackedInt32Array:
	var total := PackedInt32Array()
	total.resize(players)
	for result in results:
		for seat in players:
			total[seat] += result["points"][seat]
	return total


static func match_score(state: CariocaState) -> Dictionary:
	var total := totals(state.results, state.players)
	var least := Array(total).min() as int
	var winners := PackedInt32Array()
	var breakdown: Array[Dictionary] = []
	for seat in state.players:
		if total[seat] == least:
			winners.append(seat)
		var outs := state.results.filter(
			func(result: Dictionary) -> bool: return result["out"] == seat
		)
		breakdown.append({"closed": outs.size()})
	return {
		"points": total,
		"winners": winners,
		"breakdown": breakdown,
		"tiebreak": false,
		"low_wins": true,
	}
