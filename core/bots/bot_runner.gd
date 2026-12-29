class_name BotRunner
extends RefCounted

const MAX_THREADS := 4
const SLICE_USEC := 8000

var use_threads := OS.has_feature("threads")
var last_rounds := 0
var _action: Dictionary = {}
var _parts: Array[SearchJob] = []
var _group := -1
var _round := 0
var _option := 0
var _gains := PackedFloat64Array()


func start(
	bot: Bot, view: Dictionary, legal: Array[Dictionary], seed_value: int, budget_ms: int
) -> void:
	cancel()
	var job := bot.job(view, legal, seed_value)
	if job == null or job.actions.size() == 1:
		_action = bot.choose(view, legal, seed_value, budget_ms) if job == null else job.actions[0]
		return
	job.deadline_usec = Time.get_ticks_usec() + budget_ms * 1000
	job.totals.resize(job.actions.size())
	_parts = [job]
	if not use_threads:
		_gains.resize(job.actions.size())
		return
	var threads := clampi(OS.get_processor_count() - 1, 1, MAX_THREADS)
	for extra in threads - 1:
		_parts.append(job.fork())
	_group = WorkerThreadPool.add_group_task(_run_part.bind(_parts), threads, threads, true)


func poll() -> bool:
	if not _action.is_empty():
		return true
	if _parts.is_empty():
		return false
	if _group >= 0:
		if not WorkerThreadPool.is_group_task_completed(_group):
			return false
		_join()
		_finish()
		return true
	return _slice()


func take() -> Dictionary:
	var action := _action
	_action = {}
	return action


func cancel() -> void:
	for part in _parts:
		part.deadline_usec = 1
	_join()
	_parts.clear()
	_action = {}
	_round = 0
	_option = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_group)


static func _run_part(index: int, parts: Array[SearchJob]) -> void:
	parts[index].run(index, parts.size())


func _join() -> void:
	if _group < 0:
		return
	WorkerThreadPool.wait_for_group_task_completion(_group)
	_group = -1


func _finish() -> void:
	last_rounds = 0
	for part in _parts:
		last_rounds += part.finished_rounds
	_action = SearchJob.best_action(_parts)
	_parts.clear()


func _slice() -> bool:
	var job := _parts[0]
	var end := Time.get_ticks_usec() + SLICE_USEC
	while _round < job.rounds and Time.get_ticks_usec() < end:
		if _option == 0:
			if _round > 0 and job.late():
				break
			job.begin_round(job.round_rng(_round))
		var gain := job.evaluate(_option, _round == 0)
		if is_nan(gain):
			_round = job.rounds
			break
		_gains[_option] = gain
		_option += 1
		if _option == job.actions.size():
			job.add(_gains)
			_option = 0
			_round += 1
	if _round < job.rounds and not (_round > 0 and job.late()):
		return false
	_finish()
	_round = 0
	_option = 0
	return true
