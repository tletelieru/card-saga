@abstract class_name SearchJob
extends RefCounted

var actions: Array[Dictionary] = []
var rounds: int
var seed_value: int
var deadline_usec := 0
var totals := PackedFloat64Array()
var finished_rounds := 0

@abstract func fork() -> SearchJob

@abstract func begin_round(rng: Rng) -> void

@abstract func evaluate(option: int, must_finish: bool) -> float


func run(first: int, step: int) -> void:
	totals.resize(actions.size())
	var gains := PackedFloat64Array()
	gains.resize(actions.size())
	for index in range(first, rounds, step):
		var must_finish := index == first
		if not must_finish and late():
			return
		begin_round(round_rng(index))
		for option in actions.size():
			var gain := evaluate(option, must_finish)
			if is_nan(gain):
				return
			gains[option] = gain
		add(gains)


func add(gains: PackedFloat64Array) -> void:
	for option in gains.size():
		totals[option] += gains[option]
	finished_rounds += 1


func round_rng(index: int) -> Rng:
	return Rng.new(hash([seed_value, index]))


func late() -> bool:
	return deadline_usec > 0 and Time.get_ticks_usec() > deadline_usec


static func best_action(parts: Array[SearchJob]) -> Dictionary:
	var best := 0
	var best_total := -INF
	for option in parts[0].actions.size():
		var total := 0.0
		for part in parts:
			total += part.totals[option]
		if total > best_total:
			best_total = total
			best = option
	return parts[0].actions[best]
