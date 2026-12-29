class_name TrebolHardBot
extends SearchBot


func job(view: Dictionary, legal: Array[Dictionary], seed_value: int) -> SearchJob:
	return TrebolSearch.create(view, legal, seed_value, target_of(view))


static func target_of(view: Dictionary) -> int:
	var target := TrebolSearch.NOBODY
	var points: PackedInt32Array = view["score"]["points"]
	for seat: int in view.get("people", PackedInt32Array()):
		if seat == view["seat"]:
			continue
		if target == TrebolSearch.NOBODY or points[seat] > points[target]:
			target = seat
	return target
