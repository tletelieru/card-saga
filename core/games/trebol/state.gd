class_name TrebolState
extends GameState

const PASS := -1

var players: int
var rng: int
var dealer: int
var round_index := 0
var status := TrebolRules.PLAYING
var hands: Array[PackedInt32Array] = []
var turn: int
var leader: int
var current := PackedInt32Array()
var tricks: Array[Dictionary] = []
var board: TrebolDomino
var moves: Array[Dictionary] = []
var results: Array[PackedInt32Array] = []


static func from_data(data: Dictionary) -> TrebolState:
	var state := TrebolState.new()
	state.players = data["players"]
	state.rng = data["rng"]
	state.dealer = data["dealer"]
	state.round_index = data["round_index"]
	state.status = data["status"]
	state.hands.assign(data["hands"] as Array)
	state.turn = data["turn"]
	state.leader = data["leader"]
	state.current = data["current"]
	state.tricks.assign(data["tricks"] as Array)
	state.board = TrebolDomino.from_ends(state.players, data["board"] as Array)
	state.moves.assign(data["moves"] as Array)
	state.results.assign(data["results"] as Array)
	return state


func to_data() -> Dictionary:
	return {
		"players": players,
		"rng": rng,
		"dealer": dealer,
		"round_index": round_index,
		"status": status,
		"hands": hands.duplicate(),
		"turn": turn,
		"leader": leader,
		"current": current,
		"tricks": tricks.duplicate(),
		"board": board.ends(),
		"moves": moves.duplicate(),
		"results": results.duplicate(),
	}


func is_over() -> bool:
	return status == TrebolRules.MATCH_OVER


func is_round_over() -> bool:
	return status == TrebolRules.ROUND_OVER


func is_domino() -> bool:
	return round_index == TrebolRules.DOMINO


func copy() -> TrebolState:
	return from_data(to_data())
