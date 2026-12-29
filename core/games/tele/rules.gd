class_name TeleRules
extends RefCounted

const PLAYING := 0
const ROUND_OVER := 1
const MATCH_OVER := 2
const HAND_SIZE := 12
const MATCH_POINTS := 25
const OUT_POINTS := 3
const FREE_SIZE := 4
const COPY_BIT := 1 << CardCode.COPY_SHIFT


static func is_wild(card: int, trump: int) -> bool:
	return (
		CardCode.rank(card) == CardCode.rank(trump) % FrenchDeck.PER_SUIT + 1
		and FrenchDeck.is_red(card) == FrenchDeck.is_red(trump)
	)


static func mirror_of(trump: int) -> int:
	return trump ^ COPY_BIT


static func wild_rank(trump: int) -> int:
	return CardCode.rank(trump) % FrenchDeck.PER_SUIT + 1


static func face(card: int) -> int:
	return card & ~COPY_BIT


static func count_wilds(cards: PackedInt32Array, trump: int) -> int:
	var total := 0
	for card in cards:
		total += int(is_wild(card, trump))
	return total


static func without(cards: PackedInt32Array, card: int) -> PackedInt32Array:
	var rest := cards.duplicate()
	var index := rest.find(card)
	if index >= 0:
		rest.remove_at(index)
	return rest
