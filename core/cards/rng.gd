class_name Rng
extends RefCounted

const MASK := 0xFFFFFFFF

var state: int


func _init(seed_value: int) -> void:
	state = seed_value & MASK


func next() -> float:
	state = (state + 0x6d2b79f5) & MASK
	var mixed := ((state ^ (state >> 15)) * (1 | state)) & MASK
	mixed = ((mixed + (((mixed ^ (mixed >> 7)) * (61 | mixed)) & MASK)) & MASK) ^ mixed
	return float((mixed ^ (mixed >> 14)) & MASK) / 4294967296.0


func below(limit: int) -> int:
	return int(next() * limit)


func shuffle(items: PackedInt32Array) -> PackedInt32Array:
	var mixed := items.duplicate()
	for last in range(mixed.size() - 1, 0, -1):
		var other := below(last + 1)
		var held := mixed[last]
		mixed[last] = mixed[other]
		mixed[other] = held
	return mixed
