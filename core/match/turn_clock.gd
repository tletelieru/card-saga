class_name TurnClock
extends RefCounted

const NO_LIMIT := -1

var limit_ms := 0
var _left := NO_LIMIT
var _paused := false


func start() -> void:
	_left = limit_ms if limit_ms > 0 else NO_LIMIT
	_paused = false


func stop() -> void:
	_left = NO_LIMIT
	_paused = false


func hold(paused: bool) -> void:
	_paused = paused


func tick(delta_ms: int) -> bool:
	if _left <= 0 or _paused:
		return false
	_left = maxi(_left - delta_ms, 0)
	return _left == 0


func left_ms() -> int:
	return _left


func is_held() -> bool:
	return _paused
