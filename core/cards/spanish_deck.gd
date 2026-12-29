class_name SpanishDeck
extends RefCounted

enum Suit { OROS, COPAS, ESPADAS, BASTOS }

const RANKS: PackedInt32Array = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12]
const PER_SUIT := 10
const SIZE := 40


static func create() -> PackedInt32Array:
	var deck := PackedInt32Array()
	for index in SIZE:
		deck.append(card_at(index))
	return deck


static func index_of(card: int) -> int:
	var rank := CardCode.rank(card)
	return CardCode.suit(card) * PER_SUIT + (rank - 1 if rank < 8 else rank - 3)


static func card_at(index: int) -> int:
	return CardCode.make(index / PER_SUIT, RANKS[index % PER_SUIT])


static func indexes_of(cards: PackedInt32Array) -> PackedInt32Array:
	var indexes := PackedInt32Array()
	for card in cards:
		indexes.append(index_of(card))
	return indexes
