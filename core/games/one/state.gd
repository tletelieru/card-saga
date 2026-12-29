class_name OneState
extends GameState

const NOBODY := -1
const RECENT_MOVES := 8

var players: int
var rules: Dictionary = {}
var rng: int
var dealer: int
var round_index := 0
var status := OneRules.PLAYING
var turn: int
var direction := 1
var hands: Array[PackedInt32Array] = []
var deck := PackedInt32Array()
var discards := PackedInt32Array()
var hue := 0
var choosing := false
var pending := 0
var called := NOBODY
var exposed := NOBODY
var just_one := false
var passes := 0
var voids := PackedInt32Array()
var picked := PackedInt32Array()
var said := PackedInt32Array()
var moves: Array[Dictionary] = []
var move_count := 0
var results: Array[Dictionary] = []


static func from_data(data: Dictionary) -> OneState:
	var state := OneState.new()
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
		"rules": rules,
		"rng": rng,
		"dealer": dealer,
		"round_index": round_index,
		"status": status,
		"turn": turn,
		"direction": direction,
		"hands": hands.duplicate(),
		"deck": deck,
		"discards": discards,
		"hue": hue,
		"choosing": choosing,
		"pending": pending,
		"called": called,
		"exposed": exposed,
		"just_one": just_one,
		"passes": passes,
		"voids": voids.duplicate(),
		"picked": picked.duplicate(),
		"said": said.duplicate(),
		"moves": moves.duplicate(),
		"move_count": move_count,
		"results": results.duplicate(),
	}


func is_over() -> bool:
	return status == OneRules.MATCH_OVER


func is_round_over() -> bool:
	return status == OneRules.ROUND_OVER


func copy() -> OneState:
	return from_data(to_data())


func top() -> int:
	return discards[-1]


func drawable() -> int:
	return deck.size() + maxi(0, discards.size() - 1)


func seat_after(seat: int, steps: int = 1) -> int:
	return OneRules.seat_after(seat, steps, direction, players)


func note(move: Dictionary) -> void:
	move_count += 1
	moves = moves.slice(-(RECENT_MOVES - 1))
	moves.append(move)
