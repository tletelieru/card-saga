class_name BriscaScoring
extends RefCounted


static func tally(
	tricks: Array[Dictionary], players: int, cantos: Array[Dictionary], finished: bool
) -> Dictionary:
	var breakdown: Array[Dictionary] = []
	var won := PackedInt32Array()
	var ties := PackedInt32Array()
	won.resize(players)
	ties.resize(players)
	for seat in players:
		breakdown.append({"aces": 0, "threes": 0, "cantos": 0, "last": 0})
	for trick in tricks:
		var winner: int = trick["winner"]
		won[winner] += 1
		for card: int in trick["cards"]:
			var rank := BriscaRules.to_index(card) % BriscaRules.PER_SUIT
			ties[winner] += BriscaRules.TIE_POINTS[rank]
			if rank == 0:
				breakdown[winner]["aces"] += BriscaRules.POINTS[rank]
			elif rank == 2:
				breakdown[winner]["threes"] += BriscaRules.POINTS[rank]
	if finished and not tricks.is_empty():
		breakdown[tricks[-1]["winner"] as int]["last"] = BriscaRules.LAST_TRICK
	for canto in cantos:
		breakdown[canto["seat"] as int]["cantos"] += canto["points"]
	var points := PackedInt32Array()
	for entry in breakdown:
		points.append(entry["aces"] + entry["threes"] + entry["cantos"] + entry["last"])
	var leaders := _best(points, PackedInt32Array(range(players)))
	var tiebreak := leaders.size() > 1
	return {
		"points": points,
		"tricks": won,
		"monos": ties,
		"breakdown": breakdown,
		"tiebreak": tiebreak,
		"winners": _best(ties, leaders) if tiebreak else leaders,
	}


static func _best(values: PackedInt32Array, seats: PackedInt32Array) -> PackedInt32Array:
	var best := PackedInt32Array()
	for seat in seats:
		if best.is_empty() or values[seat] > values[best[0]]:
			best = [seat]
		elif values[seat] == values[best[0]]:
			best.append(seat)
	return best
