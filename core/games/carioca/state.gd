class_name CariocaState
extends GameState

const NOBODY := -1
const RECENT_MOVES := 8

var players: int
var rng: int
var dealer: int
var round_index := 0
var status := CariocaRules.PLAYING
var turn: int
var drawn := false
var hands: Array[PackedInt32Array] = []
var stock := PackedInt32Array()
var discards := PackedInt32Array()
var melds: Array[Dictionary] = []
var laid := PackedInt32Array()
var laid_now := false
var taken := NOBODY
var draws := PackedInt32Array()
var turns := PackedInt32Array()
var pickups: Array[PackedInt32Array] = []
var moves: Array[Dictionary] = []
var move_count := 0
var results: Array[Dictionary] = []


static func from_data(data: Dictionary) -> CariocaState:
	var state := CariocaState.new()
	for field: String in data:
		var value: Variant = data[field]
		if value is Array:
			(state.get(field) as Array).assign(value as Array)
		else:
			state.set(field, value)
	return state


func to_data() -> Dictionary:
	return {
		"players": players,
		"rng": rng,
		"dealer": dealer,
		"round_index": round_index,
		"status": status,
		"turn": turn,
		"drawn": drawn,
		"hands": hands.duplicate(),
		"stock": stock,
		"discards": discards,
		"melds": melds.duplicate(),
		"laid": laid.duplicate(),
		"laid_now": laid_now,
		"taken": taken,
		"draws": draws.duplicate(),
		"turns": turns.duplicate(),
		"pickups": pickups.duplicate(),
		"moves": moves.duplicate(),
		"move_count": move_count,
		"results": results.duplicate(),
	}


func is_over() -> bool:
	return status == CariocaRules.MATCH_OVER


func is_round_over() -> bool:
	return status == CariocaRules.ROUND_OVER


func contract() -> CariocaContracts:
	return CariocaContracts.of(round_index)


func copy() -> CariocaState:
	return from_data(to_data())


func give(seat: int, card: int) -> void:
	hands[seat] = hands[seat].duplicate()
	hands[seat].append(card)


func remove(seat: int, cards: PackedInt32Array) -> void:
	hands[seat] = CariocaRules.without(hands[seat], cards)


func note(move: Dictionary) -> void:
	move_count += 1
	moves = moves.slice(-(RECENT_MOVES - 1))
	moves.append(move)
