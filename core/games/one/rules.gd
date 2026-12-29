class_name OneRules
extends RefCounted

const PLAYING := 0
const ROUND_OVER := 1
const MATCH_OVER := 2
const HAND_SIZE := 7
const FORGOT_PENALTY := 1
const ACTION_POINTS := 20
const WILD_POINTS := 50
const STACKING := "stacking"
const DRAW_TO_PLAY := "draw_to_play"
const TARGET := "target"


static func options() -> Array[Dictionary]:
	return [
		{"id": TARGET, "values": [500, 200]},
		{"id": STACKING, "values": [true, false]},
		{"id": DRAW_TO_PLAY, "values": [false, true]},
	]


static func seat_after(seat: int, steps: int, direction: int, players: int) -> int:
	return posmod(seat + direction * steps, players)


static func matches(card: int, top: int, hue: int) -> bool:
	if OneDeck.is_wild(card) or CardCode.suit(card) == hue:
		return true
	return not OneDeck.is_wild(top) and CardCode.rank(top) == CardCode.rank(card)


static func can_stack(card: int, top: int, hue: int) -> bool:
	match CardCode.rank(card):
		OneDeck.DRAW_FOUR:
			return true
		OneDeck.DRAW_TWO:
			return CardCode.rank(top) == OneDeck.DRAW_TWO or CardCode.suit(card) == hue
	return false


static func points(card: int) -> int:
	if OneDeck.is_wild(card):
		return WILD_POINTS
	var rank := CardCode.rank(card)
	return rank if rank < OneDeck.SKIP else ACTION_POINTS


static func hand_points(hand: PackedInt32Array) -> int:
	var total := 0
	for card in hand:
		total += points(card)
	return total


static func without(hand: PackedInt32Array, card: int) -> PackedInt32Array:
	var rest := hand.duplicate()
	rest.remove_at(rest.find(card))
	return rest
