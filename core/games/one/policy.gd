class_name OnePolicy
extends RefCounted

const THREAT_CARDS := 2
const NOISE := 0.5
const VOID_BONUS := 8.0
const PICKED_PENALTY := 15.0
const ATTACK: Dictionary[int, float] = {
	OneDeck.DRAW_FOUR: 60.0, OneDeck.DRAW_TWO: 50.0, OneDeck.SKIP: 40.0, OneDeck.REVERSE: 30.0
}

var _view: Dictionary
var _hand: PackedInt32Array
var _reads_table: bool
var _next: int
var _previous: int


static func create(view: Dictionary, reads_table: bool) -> OnePolicy:
	var policy := OnePolicy.new()
	policy._view = view
	policy._hand = view["hand"]
	policy._reads_table = reads_table
	var seat: int = view["seat"]
	var direction: int = view["direction"]
	var players: int = view["players"]
	policy._next = OneRules.seat_after(seat, 1, direction, players)
	policy._previous = OneRules.seat_after(seat, -1, direction, players)
	return policy


func pick(legal: Array[Dictionary], rng: Rng, catch_rate: float) -> Dictionary:
	var caught := first(legal, OneModule.CATCH)
	if not caught.is_empty() and rng.next() < catch_rate:
		return caught
	var said := first(legal, OneModule.CALL)
	if not said.is_empty():
		return said
	if not first(legal, OneModule.CHOOSE).is_empty():
		var hue := _best_hue(_hand)
		for action in legal:
			if action["type"] == OneModule.CHOOSE and action["color"] == hue:
				return action
	var best := {}
	var best_score := -INF
	for action in legal:
		if action["type"] != OneModule.PLAY:
			continue
		var card: int = action["card"]
		var rest := OneRules.without(_hand, card)
		if OneDeck.is_wild(card) and action["color"] != _best_hue(rest):
			continue
		var value := _score(card, _hue_after(action), rest) + rng.next() * NOISE
		if value > best_score:
			best = action
			best_score = value
	return fallback(legal) if best.is_empty() else best


static func first(legal: Array[Dictionary], kind: StringName) -> Dictionary:
	for action in legal:
		if action["type"] == kind:
			return action
	return {}


static func fallback(legal: Array[Dictionary]) -> Dictionary:
	for kind: StringName in [OneModule.DRAW, OneModule.PASS]:
		var action := first(legal, kind)
		if not action.is_empty():
			return action
	return legal[0]


static func late_call(actions: Array[Dictionary], delay_ms: int) -> Dictionary:
	if actions[0]["type"] != OneModule.CALL:
		return {}
	return {"delay_ms": delay_ms, "action": actions[0]}


func _hue_after(action: Dictionary) -> int:
	return action.get("color", CardCode.suit(action["card"] as int))


func _score(card: int, hue: int, rest: PackedInt32Array) -> float:
	var value := _counts(rest)[hue] * 5.0
	value += 0.0 if OneDeck.is_wild(card) else OneRules.points(card) / 2.0
	value += _attack(card)
	value += _keep(card)
	return value + _edge(hue)


func _attack(card: int) -> float:
	var counts: PackedInt32Array = _view["hand_counts"]
	if counts[_next] > THREAT_CARDS:
		return 0.0
	var rank := CardCode.rank(card)
	if rank == OneDeck.REVERSE and _view["players"] > 2:
		return -40.0 if counts[_previous] <= THREAT_CARDS else 30.0
	return ATTACK.get(rank, 0.0)


func _keep(card: int) -> float:
	if not OneDeck.is_wild(card):
		return 0.0
	for held in _hand:
		if not OneDeck.is_wild(held):
			return -35.0 if CardCode.rank(card) == OneDeck.DRAW_FOUR else -30.0
	return 0.0


func _edge(hue: int) -> float:
	if not _reads_table:
		return 0.0
	var edge := 0.0
	if _view["voids"][_next] & 1 << hue:
		edge += VOID_BONUS
	if _view["picked"][_next] == hue:
		edge -= PICKED_PENALTY
	return edge


func _counts(hand: PackedInt32Array) -> PackedFloat64Array:
	var counts := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	for card in hand:
		if not OneDeck.is_wild(card):
			counts[CardCode.suit(card)] += 1.0 + OneRules.points(card) / 100.0
	return counts


func _best_hue(hand: PackedInt32Array) -> int:
	var counts := _counts(hand)
	var best := 0
	for hue in OneDeck.HUES:
		if counts[hue] + _edge(hue) / 10.0 > counts[best] + _edge(best) / 10.0:
			best = hue
	return best
