@abstract class_name GameModule
extends RefCounted

const LEVELS: Array[StringName] = [&"easy", &"medium", &"hard"]

@abstract func id() -> StringName

@abstract func seat_options() -> PackedInt32Array

@abstract func create_match(config: MatchConfig, seed_value: int) -> GameState

@abstract func load_state(data: Dictionary) -> GameState

@abstract func acting_seats(state: GameState) -> PackedInt32Array

@abstract func legal_actions(state: GameState, seat: int) -> Array[Dictionary]

@abstract func is_legal(state: GameState, action: Dictionary) -> bool

@abstract func apply_action(state: GameState, action: Dictionary) -> GameState

@abstract func view_for(state: GameState, seat: int) -> Dictionary

@abstract func score(state: GameState) -> Dictionary

@abstract func create_bot(level: StringName) -> Bot


func next_round(state: GameState) -> GameState:
	return state


func options() -> Array[Dictionary]:
	return []


func clean_options(given: Dictionary) -> Dictionary:
	var clean := {}
	for option in options():
		var values: Array = option["values"]
		var value: Variant = given.get(option["id"])
		clean[option["id"]] = value if values.any(is_same.bind(value)) else values[0]
	return clean


func teams(players: int) -> PackedInt32Array:
	return PackedInt32Array(range(players))


func progress(_view: Dictionary) -> Dictionary:
	return {}


func reaction_types() -> Array[StringName]:
	return []


func reactions(_state: GameState, _seat: int) -> Array[Dictionary]:
	return []


func reaction_window_ms(_state: GameState) -> int:
	return 0


func easy_reaction_pace() -> float:
	return 1.0
