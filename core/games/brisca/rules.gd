class_name BriscaRules
extends RefCounted

const POINTS: PackedInt32Array = [10, 0, 10, 0, 0, 0, 0, 0, 0, 0]
const STRENGTH: PackedInt32Array = [10, 1, 9, 2, 3, 4, 5, 6, 7, 8]
const TIE_POINTS: PackedInt32Array = [1, 0, 0, 0, 0, 0, 0, 2, 3, 4]
const PACKETS_FOR_THREE: PackedInt32Array = [6, 7]
const PACKETS_FOR_FOUR: PackedInt32Array = [5, 5]
const LAST_TRICK := 10
const CANTO := 20
const TRUMP_CANTO := 40
const CARDS := 40
const PER_SUIT := 10
const KNIGHT := 8
const KING := 9
const REMOVED_WITH_THREE := 31


static func packets(players: int) -> PackedInt32Array:
	return PACKETS_FOR_THREE if players == 3 else PACKETS_FOR_FOUR


static func to_index(card: int) -> int:
	var rank := CardCode.rank(card)
	return CardCode.suit(card) * PER_SUIT + (rank - 1 if rank < 8 else rank - 3)


static func to_card(index: int) -> int:
	return CardCode.make(index / PER_SUIT, SpanishDeck.RANKS[index % PER_SUIT])


static func to_indexes(cards: PackedInt32Array) -> PackedInt32Array:
	var indexes := PackedInt32Array()
	for card in cards:
		indexes.append(to_index(card))
	return indexes


static func deck(players: int) -> PackedInt32Array:
	var cards := PackedInt32Array()
	for index in CARDS:
		if players != 3 or index != REMOVED_WITH_THREE:
			cards.append(index)
	return cards


static func beats(challenger: int, best: int, trump: int) -> bool:
	if challenger / PER_SUIT == best / PER_SUIT:
		return STRENGTH[challenger % PER_SUIT] > STRENGTH[best % PER_SUIT]
	return challenger / PER_SUIT == trump


static func best_of(current: PackedInt32Array, trump: int) -> int:
	var best := 0
	for other in range(1, current.size()):
		if beats(current[other], current[best], trump):
			best = other
	return best


static func can_golpe(hand: PackedInt32Array, index: int) -> bool:
	var rank := index % PER_SUIT
	if rank == KNIGHT:
		return hand.has(index + 1)
	return rank == KING and hand.has(index - 1)


static func canto(index: int, trump: int) -> int:
	return TRUMP_CANTO if index / PER_SUIT == trump else CANTO


static func requirement(
	hand: PackedInt32Array, current: PackedInt32Array, trump: int
) -> StringName:
	if current.is_empty() or playable(hand, current, trump) == hand:
		return &"free"
	var lead := current[0] / PER_SUIT
	var best := current[best_of(current, trump)]
	var allowed := playable(hand, current, trump)
	if allowed[0] / PER_SUIT == lead:
		var can_beat := best / PER_SUIT == lead and beats(allowed[0], best, trump)
		return &"beat" if can_beat else &"follow"
	return &"overtrump" if best / PER_SUIT == trump else &"trump"


static func playable(
	hand: PackedInt32Array, current: PackedInt32Array, trump: int
) -> PackedInt32Array:
	if current.is_empty():
		return hand
	var lead := current[0] / PER_SUIT
	var best := current[best_of(current, trump)]
	var same := PackedInt32Array()
	var over := PackedInt32Array()
	for index in hand:
		if index / PER_SUIT == lead:
			same.append(index)
			if best / PER_SUIT == lead and beats(index, best, trump):
				over.append(index)
	if not same.is_empty():
		return same if over.is_empty() else over
	for index in hand:
		if index / PER_SUIT == trump:
			same.append(index)
			if beats(index, best, trump):
				over.append(index)
	if same.is_empty():
		return hand
	if best / PER_SUIT != trump:
		return same
	return hand if over.is_empty() else over
