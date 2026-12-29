@abstract class_name GameState
extends RefCounted

@abstract func to_data() -> Dictionary

@abstract func is_over() -> bool


func is_round_over() -> bool:
	return false
