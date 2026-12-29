class_name FrenchDeck
extends RefCounted

enum Suit { CLUBS, DIAMONDS, HEARTS, SPADES }

const SUITS := 4
const PER_SUIT := 13
const SIZE := 52
const ACE := 1
const HIGH_ACE := 14
const JOKER := 4
const JOKERS := 4


static func index_of(card: int) -> int:
	var rank := CardCode.rank(card)
	return CardCode.suit(card) * PER_SUIT + (HIGH_ACE if rank == ACE else rank) - 2


static func card_at(index: int) -> int:
	var rank := index % PER_SUIT + 2
	return CardCode.make(index / PER_SUIT, ACE if rank == HIGH_ACE else rank)


static func cards_at(indexes: PackedInt32Array) -> PackedInt32Array:
	var cards := PackedInt32Array()
	for index in indexes:
		cards.append(card_at(index))
	return cards


static func indexes_of(cards: PackedInt32Array) -> PackedInt32Array:
	var indexes := PackedInt32Array()
	for card in cards:
		indexes.append(index_of(card))
	return indexes


static func double_deck() -> PackedInt32Array:
	var cards := PackedInt32Array()
	for copy in 2:
		for suit in SUITS:
			for rank in range(1, PER_SUIT + 1):
				cards.append(CardCode.make(suit, rank, copy))
	return cards


static func is_red(card: int) -> bool:
	var suit := CardCode.suit(card)
	return suit == Suit.DIAMONDS or suit == Suit.HEARTS


static func cyclic_gap(first: int, second: int) -> int:
	var gap := absi(CardCode.rank(first) - CardCode.rank(second))
	return mini(gap, PER_SUIT - gap)


static func with_jokers() -> PackedInt32Array:
	var cards := double_deck()
	for copy in JOKERS:
		cards.append(CardCode.make(JOKER, 0, copy))
	return cards


static func is_joker(card: int) -> bool:
	return CardCode.suit(card) == JOKER
