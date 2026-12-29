class_name EscobaRules
extends RefCounted

const TARGET := 15
const MATCH_POINTS := 15
const HAND_SIZE := 3
const TABLE_SIZE := 4
const LARGEST := 10
const PLAYING := 0
const ROUND_OVER := 1
const MATCH_OVER := 2


static func value(card: int) -> int:
	var rank := CardCode.rank(card)
	return rank if rank < 8 else rank - 2


static func values(cards: PackedInt32Array) -> PackedInt32Array:
	var found := PackedInt32Array()
	for card in cards:
		found.append(value(card))
	return found


static func sum(cards: PackedInt32Array) -> int:
	var total := 0
	for card in cards:
		total += value(card)
	return total


static func without(cards: PackedInt32Array, removed: PackedInt32Array) -> PackedInt32Array:
	var kept := PackedInt32Array()
	for card in cards:
		if not removed.has(card):
			kept.append(card)
	return kept


static func captures(card: int, table: PackedInt32Array) -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	for positions in subsets(TARGET - value(card), values(table)):
		var cards := PackedInt32Array()
		for position in positions:
			cards.append(table[position])
		found.append(cards)
	return found


static func subsets(needed: int, numbers: PackedInt32Array) -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	_walk(0, needed, numbers, PackedInt32Array(), found)
	return found


static func same_cards(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	if a.size() != b.size():
		return false
	var first := a.duplicate()
	var second := b.duplicate()
	first.sort()
	second.sort()
	return first == second


static func side_count(players: int) -> int:
	return 2 if players == 4 else players


static func side_of(seat: int, players: int) -> int:
	return seat % 2 if players == 4 else seat


static func _walk(
	start: int,
	remaining: int,
	numbers: PackedInt32Array,
	picked: PackedInt32Array,
	found: Array[PackedInt32Array]
) -> void:
	if remaining == 0:
		found.append(picked)
		return
	for index in range(start, numbers.size()):
		if numbers[index] <= remaining:
			var next := picked.duplicate()
			next.append(index)
			_walk(index + 1, remaining - numbers[index], numbers, next, found)
