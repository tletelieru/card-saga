class_name TeleState
extends GameState

const NOBODY := -1
const RECENT_MOVES := 8

var players: int
var rng: int
var dealer: int
var first: int
var round_index := 0
var status := TeleRules.PLAYING
var trump: int
var trump_on_table := true
var mirror := NOBODY
var mirror_offer := NOBODY
var hands: Array[PackedInt32Array] = []
var stock := PackedInt32Array()
var discards := PackedInt32Array()
var turn: int
var drawn := false
var draws := 0
var taken: Array[PackedInt32Array] = []
var dropped: Array[PackedInt32Array] = []
var moves: Array[Dictionary] = []
var move_count := 0
var out := NOBODY
var cover := NOBODY
var reveal: Array[Dictionary] = []
var results: Array[Dictionary] = []
var winner := NOBODY


static func from_data(data: Dictionary) -> TeleState:
	var state := TeleState.new()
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
		"first": first,
		"round_index": round_index,
		"status": status,
		"trump": trump,
		"trump_on_table": trump_on_table,
		"mirror": mirror,
		"mirror_offer": mirror_offer,
		"hands": hands.duplicate(),
		"stock": stock,
		"discards": discards,
		"turn": turn,
		"drawn": drawn,
		"draws": draws,
		"taken": taken.duplicate(),
		"dropped": dropped.duplicate(),
		"moves": moves.duplicate(),
		"move_count": move_count,
		"out": out,
		"cover": cover,
		"reveal": reveal.duplicate(),
		"results": results.duplicate(),
		"winner": winner,
	}


func is_over() -> bool:
	return status == TeleRules.MATCH_OVER


func is_round_over() -> bool:
	return status == TeleRules.ROUND_OVER


func copy() -> TeleState:
	return from_data(to_data())


func give(seat: int, card: int) -> void:
	hands[seat] = hands[seat].duplicate()
	hands[seat].append(card)


func remove(seat: int, card: int) -> void:
	hands[seat] = TeleRules.without(hands[seat], card)


func note(move: Dictionary) -> void:
	move_count += 1
	moves = moves.slice(-(RECENT_MOVES - 1))
	moves.append(move)
