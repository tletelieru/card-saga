class_name TeleScoring
extends RefCounted

const PARTS: Array[String] = ["out", "sets", "mirror", "wilds"]


static func score_hand(
	solver: TeleSolver, hand: PackedInt32Array, trump: int, is_out: bool
) -> Dictionary:
	var split := solver.partition(hand, trump, is_out)
	var parts := {
		"out": TeleRules.OUT_POINTS if is_out else 0,
		"sets": split["points"],
		"mirror": hand.count(TeleRules.mirror_of(trump)),
		"wilds": TeleRules.count_wilds(hand, trump),
	}
	return {"melds": split["melds"], "loose": split["loose"], "parts": parts}


static func total_of(parts: Dictionary) -> int:
	var total := 0
	for part in PARTS:
		total += parts[part]
	return total


static func out_points(solver: TeleSolver, hand: PackedInt32Array, trump: int) -> int:
	return (
		TeleRules.OUT_POINTS
		+ solver.points(hand, trump, true)
		+ hand.count(TeleRules.mirror_of(trump))
		+ TeleRules.count_wilds(hand, trump)
	)


static func totals(results: Array[Dictionary], players: int) -> PackedInt32Array:
	var total := PackedInt32Array()
	total.resize(players)
	for result in results:
		for seat in players:
			total[seat] += result["points"][seat]
	return total


static func leaders(total: PackedInt32Array) -> PackedInt32Array:
	var best := Array(total).max() as int
	var found := PackedInt32Array()
	for seat in total.size():
		if total[seat] == best:
			found.append(seat)
	return found


static func winner_of(total: PackedInt32Array, out: int) -> int:
	if Array(total).max() < TeleRules.MATCH_POINTS:
		return TeleState.NOBODY
	var top := leaders(total)
	if top.size() == 1:
		return top[0]
	return out if top.has(out) else TeleState.NOBODY


static func match_score(state: TeleState) -> Dictionary:
	var total := totals(state.results, state.players)
	var top := leaders(total)
	var breakdown: Array[Dictionary] = []
	for seat in state.players:
		var parts := {}
		for part in PARTS:
			parts[part] = 0
			for result in state.results:
				parts[part] += result["parts"][seat][part]
		breakdown.append(parts)
	var decided := state.winner != TeleState.NOBODY
	var score := {
		"points": total,
		"winners": PackedInt32Array([state.winner]) if decided else top,
		"breakdown": breakdown,
		"tiebreak": false,
	}
	if decided and top.size() > 1:
		score["note"] = "TIE_OUT"
	return score
