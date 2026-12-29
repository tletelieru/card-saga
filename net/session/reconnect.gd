class_name Reconnect
extends RefCounted

const WAITS_MS: Array[int] = [0, 1000, 2000, 4000, 5000]
const GIVE_UP_MS := 600000

var attempt := 0
var _wait := 0
var _elapsed := 0


func begin() -> void:
	attempt = 0
	_elapsed = 0
	_wait = 0


func hurry() -> void:
	_wait = 0


func missed() -> void:
	_wait = WAITS_MS[mini(attempt, WAITS_MS.size() - 1)]


func tick(delta_ms: int) -> bool:
	_elapsed += delta_ms
	_wait -= delta_ms
	if _wait > 0:
		return false
	attempt += 1
	return true


func is_hopeless() -> bool:
	return _elapsed >= GIVE_UP_MS
