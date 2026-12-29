class_name OneScoring
extends RefCounted


static func totals(results: Array[Dictionary], players: int) -> PackedInt32Array:
	var total := PackedInt32Array()
	total.resize(players)
	for result in results:
		total[result["winner"]] += result["points"]
	return total


static func match_score(state: OneState) -> Dictionary:
	var total := totals(state.results, state.players)
	var most := Array(total).max() as int
	var winners := PackedInt32Array()
	var breakdown: Array[Dictionary] = []
	for seat in state.players:
		if most > 0 and total[seat] == most:
			winners.append(seat)
		var won := state.results.filter(
			func(result: Dictionary) -> bool: return result["winner"] == seat
		)
		breakdown.append({"rounds": won.size()})
	return {"points": total, "winners": winners, "breakdown": breakdown, "tiebreak": false}


static func blocked_winner(hands: Array[PackedInt32Array]) -> int:
	var best := 0
	for seat in range(1, hands.size()):
		var gap := OneRules.hand_points(hands[seat]) - OneRules.hand_points(hands[best])
		if gap < 0 or (gap == 0 and hands[seat].size() < hands[best].size()):
			best = seat
	return best
