class_name OneDeck
extends RefCounted

enum Hue { RED, YELLOW, GREEN, BLUE }

const HUES := 4
const WILD_SUIT := 4
const SKIP := 10
const REVERSE := 11
const DRAW_TWO := 12
const WILD := 13
const DRAW_FOUR := 14
const WILD_COPIES := 4
const SIZE := 108


static func create() -> PackedInt32Array:
	var cards := PackedInt32Array()
	for hue in HUES:
		cards.append(CardCode.make(hue, 0))
		for copy in 2:
			for rank in range(1, DRAW_TWO + 1):
				cards.append(CardCode.make(hue, rank, copy))
	for rank: int in [WILD, DRAW_FOUR]:
		for copy in WILD_COPIES:
			cards.append(CardCode.make(WILD_SUIT, rank, copy))
	return cards


static func is_wild(card: int) -> bool:
	return CardCode.suit(card) == WILD_SUIT


static func penalty(card: int) -> int:
	match CardCode.rank(card):
		DRAW_TWO:
			return 2
		DRAW_FOUR:
			return 4
	return 0
