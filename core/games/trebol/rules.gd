class_name TrebolRules
extends RefCounted

const PLAYING := 0
const ROUND_OVER := 1
const MATCH_OVER := 2
const CONTRACTS: Array[StringName] = [
	&"trebol", &"corazones", &"quinas", &"todo", &"nada", &"domino"
]
const DOMINO := 5
const SIGNS: PackedInt32Array = [-1, 1, -1, 1, -1]
const HEARTS: PackedInt32Array = [0, 10, 0, 10, 10]
const QUEENS: PackedInt32Array = [0, 0, 50, 50, 50]
const SEVEN: PackedInt32Array = [150, 0, 0, 150, 150]
const TRICK := 10
const LAST_TRICK := 50
const DOMINO_WIN := 300
const DOMINO_CARD := 10
const QUEEN := 10
const SEVEN_OF_CLUBS := 5
const REMOVED_WITH_THREE := 13
const PACKETS_FOR_THREE: PackedInt32Array = [7, 10]
const PACKETS_FOR_FOUR: PackedInt32Array = [6, 7]


static func packets(players: int) -> PackedInt32Array:
	return PACKETS_FOR_THREE if players == 3 else PACKETS_FOR_FOUR


static func deck(players: int) -> PackedInt32Array:
	var cards := PackedInt32Array()
	for index in FrenchDeck.SIZE:
		if players != 3 or index != REMOVED_WITH_THREE:
			cards.append(index)
	return cards


static func card_points(index: int, contract: int) -> int:
	var points := 0
	if index / FrenchDeck.PER_SUIT == FrenchDeck.Suit.HEARTS:
		points += HEARTS[contract]
	if index % FrenchDeck.PER_SUIT == QUEEN:
		points += QUEENS[contract]
	if index == SEVEN_OF_CLUBS:
		points += SEVEN[contract]
	return points


static func playable(hand: PackedInt32Array, current: PackedInt32Array) -> PackedInt32Array:
	if current.is_empty():
		return hand
	var lead := current[0] / FrenchDeck.PER_SUIT
	var same := PackedInt32Array()
	for index in hand:
		if index / FrenchDeck.PER_SUIT == lead:
			same.append(index)
	return hand if same.is_empty() else same


static func best_of(current: PackedInt32Array) -> int:
	var lead := current[0] / FrenchDeck.PER_SUIT
	var best := 0
	for other in range(1, current.size()):
		if current[other] / FrenchDeck.PER_SUIT == lead and current[other] > current[best]:
			best = other
	return best
