class_name SpanishDeck
extends RefCounted

enum Suit { OROS, COPAS, ESPADAS, BASTOS }

const RANKS: PackedInt32Array = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12]


static func create() -> PackedInt32Array:
	var deck := PackedInt32Array()
	for suit in 4:
		for rank in RANKS:
			deck.append(CardCode.make(suit, rank))
	return deck
