class_name CardCode
extends RefCounted

const RANK_MASK := 15
const SUIT_SHIFT := 4
const SUIT_MASK := 7
const COPY_SHIFT := 7


static func make(suit: int, rank: int, copy: int = 0) -> int:
	return copy << COPY_SHIFT | suit << SUIT_SHIFT | rank


static func suit(card: int) -> int:
	return card >> SUIT_SHIFT & SUIT_MASK


static func rank(card: int) -> int:
	return card & RANK_MASK


static func copy(card: int) -> int:
	return card >> COPY_SHIFT
