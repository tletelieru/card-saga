class_name EscobaState
extends GameState

const NOBODY := -1

var players: int
var rng: int
var dealer: int
var round_index := 0
var status := EscobaRules.PLAYING
var deck := PackedInt32Array()
var hands: Array[PackedInt32Array] = []
var table := PackedInt32Array()
var piles: Array[Dictionary] = []
var turn: int
var real_table_open := true
var deal := 1
var fresh := PackedInt32Array()
var last_capturer := NOBODY
var soplada: Dictionary = {}
var moves: Array[Dictionary] = []
var results: Array[Dictionary] = []


static func from_data(data: Dictionary) -> EscobaState:
	var state := EscobaState.new()
	state.players = data["players"]
	state.rng = data["rng"]
	state.dealer = data["dealer"]
	state.round_index = data["round_index"]
	state.status = data["status"]
	state.deck = data["deck"]
	state.hands.assign(data["hands"] as Array)
	state.table = data["table"]
	state.piles.assign(data["piles"] as Array)
	state.turn = data["turn"]
	state.real_table_open = data["real_table_open"]
	state.deal = data["deal"]
	state.fresh = data["fresh"]
	state.last_capturer = data["last_capturer"]
	state.soplada = data["soplada"]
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
		"deck": deck,
		"hands": hands.duplicate(),
		"table": table,
		"piles": piles.duplicate(),
		"turn": turn,
		"real_table_open": real_table_open,
		"deal": deal,
		"fresh": fresh.duplicate(),
		"last_capturer": last_capturer,
		"soplada": soplada,
		"moves": moves.duplicate(),
		"results": results.duplicate(),
	}


func is_over() -> bool:
	return status == EscobaRules.MATCH_OVER


func is_round_over() -> bool:
	return status == EscobaRules.ROUND_OVER


func copy() -> EscobaState:
	return from_data(to_data())


func give(seat: int, cards: PackedInt32Array, extra: String = "", shown: Variant = null) -> void:
	var pile := piles[seat].duplicate()
	var owned: PackedInt32Array = (pile["cards"] as PackedInt32Array).duplicate()
	owned.append_array(cards)
	pile["cards"] = owned
	if not extra.is_empty():
		var group: Variant = pile[extra].duplicate()
		group.append(shown)
		pile[extra] = group
	piles[seat] = pile
