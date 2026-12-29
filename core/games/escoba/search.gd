class_name EscobaSearch
extends SearchJob

const DEALS := 24

var _base: EscobaPlayout
var _options := PackedInt32Array()
var _side: int
var _world: EscobaPlayout
var _rng: Rng


static func create(view: Dictionary, legal: Array[Dictionary], job_seed: int) -> EscobaSearch:
	var job := EscobaSearch.new()
	job.rounds = DEALS
	job.seed_value = job_seed
	job._base = EscobaPlayout.from_view(view)
	job._side = EscobaRules.side_of(view["seat"] as int, view["players"] as int)
	var turn := EscobaSoplada.turn_only(legal)
	if turn[0]["type"] == &"real_hand":
		job.actions = [turn[0]]
		return job
	for index in turn.size():
		if not EscobaSoplada.leaves_soplada(view, turn[index]):
			job.actions.append(turn[index])
			job._options.append(index)
	if job.actions.is_empty():
		job.actions = turn
		job._options = PackedInt32Array(range(turn.size()))
	return job


func fork() -> SearchJob:
	var other := EscobaSearch.new()
	other.actions = actions.duplicate(true)
	other.rounds = rounds
	other.seed_value = seed_value
	other.deadline_usec = deadline_usec
	other._base = _base.copy()
	other._options = _options.duplicate()
	other._side = _side
	return other


func begin_round(rng: Rng) -> void:
	_rng = rng
	_world = _base.sample(rng)


func evaluate(option: int, _must_finish: bool) -> float:
	var playout := _world.copy()
	playout.list_options()
	playout.apply(_options[option])
	var points := playout.finish(_rng)
	var rival := -INF
	for side in points.size():
		if side != _side:
			rival = maxf(rival, points[side])
	return points[_side] - rival
