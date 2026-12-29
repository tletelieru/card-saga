class_name CariocaRules
extends RefCounted

enum Kind { TRIO, RUN }
enum End { LOW, HIGH }

const PLAYING := 0
const ROUND_OVER := 1
const MATCH_OVER := 2
const HAND_SIZE := 12
const TRIO := 3
const TRIO_JOKERS := 1
const JOKER_POINTS := 30
const ACE_POINTS := 20
const FACE_POINTS := 10
const FACE_FROM := 11
const MOST_DRAWS := 600
const FACE_BITS := (1 << CardCode.COPY_SHIFT) - 1


static func face(card: int) -> int:
	return card & FACE_BITS


static func points(card: int) -> int:
	if FrenchDeck.is_joker(card):
		return JOKER_POINTS
	var rank := CardCode.rank(card)
	if rank == FrenchDeck.ACE:
		return ACE_POINTS
	return FACE_POINTS if rank >= FACE_FROM else rank


static func hand_points(hand: PackedInt32Array) -> int:
	var total := 0
	for card in hand:
		total += points(card)
	return total


static func cyclic(rank: int) -> int:
	return posmod(rank - 1, FrenchDeck.PER_SUIT) + 1


static func without(cards: PackedInt32Array, gone: PackedInt32Array) -> PackedInt32Array:
	var rest := PackedInt32Array()
	for card in cards:
		if not gone.has(card):
			rest.append(card)
	return rest
