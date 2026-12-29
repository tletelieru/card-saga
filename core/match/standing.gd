class_name Standing
extends RefCounted


static func teams(score: Dictionary) -> PackedInt32Array:
	var seats := (score["points"] as PackedInt32Array).size()
	return score.get("teams", PackedInt32Array(range(seats)))


static func place(score: Dictionary, seat: int) -> int:
	var winners: PackedInt32Array = score["winners"]
	if winners.has(seat):
		return 1
	var points: PackedInt32Array = score["points"]
	var team := teams(score)
	var low: bool = score.get("low_wins", false)
	var ahead := {}
	for other in points.size():
		var better := points[other] < points[seat] if low else points[other] > points[seat]
		if team[other] != team[seat] and (better or winners.has(other)):
			ahead[team[other]] = true
	return ahead.size() + 1


static func is_tied(score: Dictionary) -> bool:
	var team := teams(score)
	var winning := {}
	for seat: int in score["winners"]:
		winning[team[seat]] = true
	return winning.size() > 1
