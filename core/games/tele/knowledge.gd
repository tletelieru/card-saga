class_name TeleKnowledge
extends RefCounted

const COPIES := 2
const NEAR := 2

var trump: int
var unseen := PackedByteArray()
var _taken: Array[PackedInt32Array] = []
var _dropped: Array[PackedInt32Array] = []


static func read(view: Dictionary) -> TeleKnowledge:
	var known := TeleKnowledge.new()
	known.trump = view["trump"]
	known._taken.assign(view["taken"] as Array)
	known._dropped.assign(view["dropped"] as Array)
	known.unseen.resize(TeleSolver.SLOTS)
	known.unseen.fill(COPIES)
	known._see(view["hand"] as PackedInt32Array)
	known._see(view["discards"] as PackedInt32Array)
	if view["trump_on_table"]:
		known._see([known.trump])
	if view["mirror"] != TeleState.NOBODY:
		known._see([view["mirror"]])
	for seat in known._taken.size():
		if seat != view["seat"]:
			known._see(known._taken[seat])
	return known


func interest(seat: int, card: int) -> float:
	if TeleRules.is_wild(card, trump):
		return 3.0
	var wanted := 0
	for item in _taken[seat]:
		wanted += int(_is_near(item, card))
	var refused := 0
	for item in _dropped[seat]:
		refused += int(_is_near(item, card))
	return wanted * 2 - mini(refused, 2) * 0.5


static func _is_near(first: int, second: int) -> bool:
	if CardCode.rank(first) == CardCode.rank(second):
		return true
	return (
		CardCode.suit(first) == CardCode.suit(second)
		and FrenchDeck.cyclic_gap(first, second) <= NEAR
	)


func _see(cards: PackedInt32Array) -> void:
	for card in cards:
		var slot := TeleSolver.slot_of(card)
		unseen[slot] = maxi(unseen[slot] - 1, 0)
