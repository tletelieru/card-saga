class_name BriscaState
extends GameState

var players: int
var dealer: int
var trump: int
var turn: int
var leader: int
var over := false
var hands: Array[PackedInt32Array] = []
var current := PackedInt32Array()
var tricks: Array[Dictionary] = []
var cantos: Array[Dictionary] = []


static func from_data(data: Dictionary) -> BriscaState:
	var state := BriscaState.new()
	state.players = data["players"]
	state.dealer = data["dealer"]
	state.trump = data["trump"]
	state.turn = data["turn"]
	state.leader = data["leader"]
	state.over = data["over"]
	state.hands.assign(data["hands"] as Array)
	state.current = data["current"]
	state.tricks.assign(data["tricks"] as Array)
	state.cantos.assign(data["cantos"] as Array)
	return state


func to_data() -> Dictionary:
	return {
		"players": players,
		"dealer": dealer,
		"trump": trump,
		"turn": turn,
		"leader": leader,
		"over": over,
		"hands": hands.duplicate(),
		"current": current,
		"tricks": tricks.duplicate(),
		"cantos": cantos.duplicate(),
	}


func is_over() -> bool:
	return over


func copy() -> BriscaState:
	return from_data(to_data())
