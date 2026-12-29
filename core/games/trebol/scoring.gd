class_name TrebolScoring
extends RefCounted


static func empty_tally() -> Dictionary:
	return {"tricks": 0, "hearts": 0, "queens": 0, "seven": 0, "last": 0}


static func tally_tricks(
	tricks: Array[Dictionary], players: int, complete: bool
) -> Array[Dictionary]:
	var tallies: Array[Dictionary] = []
	for seat in players:
		tallies.append(empty_tally())
	for trick in tricks:
		var tally := tallies[trick["winner"]]
		tally["tricks"] += 1
		for index in FrenchDeck.indexes_of(trick["cards"] as PackedInt32Array):
			tally["hearts"] += int(index / FrenchDeck.PER_SUIT == FrenchDeck.Suit.HEARTS)
			tally["queens"] += int(index % FrenchDeck.PER_SUIT == TrebolRules.QUEEN)
			tally["seven"] += int(index == TrebolRules.SEVEN_OF_CLUBS)
	if complete:
		tallies[tricks[-1]["winner"]]["last"] = 1
	return tallies


static func tally_points(tally: Dictionary, contract: int) -> int:
	var points: int = (
		tally["tricks"] * TrebolRules.TRICK
		+ tally["hearts"] * TrebolRules.HEARTS[contract]
		+ tally["queens"] * TrebolRules.QUEENS[contract]
		+ tally["seven"] * TrebolRules.SEVEN[contract]
		+ tally["last"] * TrebolRules.LAST_TRICK
	)
	return points * TrebolRules.SIGNS[contract]


static func domino_points(left: PackedInt32Array) -> PackedInt32Array:
	var winner := left.find(0)
	var points := PackedInt32Array()
	for seat in left.size():
		if winner < 0:
			points.append(0)
		elif seat == winner:
			points.append(TrebolRules.DOMINO_WIN)
		else:
			points.append(-TrebolRules.DOMINO_CARD * left[seat])
	return points


static func round_points(state: TrebolState) -> PackedInt32Array:
	var left := PackedInt32Array()
	for hand in state.hands:
		left.append(hand.size())
	if state.is_domino():
		return domino_points(left)
	var complete: bool = not state.tricks.is_empty() and Array(left).max() == 0
	var points := PackedInt32Array()
	for tally in tally_tricks(state.tricks, state.players, complete):
		points.append(tally_points(tally, state.round_index))
	return points


static func totals(results: Array[PackedInt32Array], players: int) -> PackedInt32Array:
	var total := PackedInt32Array()
	total.resize(players)
	for points in results:
		for seat in players:
			total[seat] += points[seat]
	return total


static func match_score(results: Array[PackedInt32Array], players: int) -> Dictionary:
	var total := totals(results, players)
	var best := Array(total).max() as int
	var winners := PackedInt32Array()
	var breakdown: Array[Dictionary] = []
	for seat in players:
		if total[seat] == best:
			winners.append(seat)
		var parts := {}
		for index in results.size():
			parts[String(TrebolRules.CONTRACTS[index])] = results[index][seat]
		breakdown.append(parts)
	return {"points": total, "winners": winners, "breakdown": breakdown, "tiebreak": false}
