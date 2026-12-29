class_name TrebolPolicy
extends RefCounted

const NOISE := 0.5
const SUIT_CARDS := 1 << FrenchDeck.PER_SUIT

static var _bits := _count_bits()


static func masks(cards: PackedInt32Array) -> PackedInt32Array:
	var suits := PackedInt32Array([0, 0, 0, 0])
	for index in cards:
		suits[index / FrenchDeck.PER_SUIT] |= 1 << index % FrenchDeck.PER_SUIT
	return suits


static func above(index: int, hidden: PackedInt32Array) -> int:
	return _bits[hidden[index / FrenchDeck.PER_SUIT] >> (index % FrenchDeck.PER_SUIT + 1)]


static func trick(
	options: PackedInt32Array,
	hidden: PackedInt32Array,
	current: PackedInt32Array,
	contract: int,
	players: int,
	rng: Rng
) -> int:
	var lead := -1
	var top := -1
	var gathered := 0
	if not current.is_empty():
		lead = current[0] / FrenchDeck.PER_SUIT
		top = current[TrebolRules.best_of(current)] % FrenchDeck.PER_SUIT
		for index in current:
			gathered += TrebolRules.card_points(index, contract)
	var collecting := TrebolRules.SIGNS[contract] > 0
	var last := current.size() == players - 1
	var best := options[0]
	var best_score := -INF
	for index in options:
		var suit := index / FrenchDeck.PER_SUIT
		var power := index % FrenchDeck.PER_SUIT
		var rank := power + 2
		var points := TrebolRules.card_points(index, contract)
		var score := 0.0
		if collecting:
			var master := hidden[suit] >> (power + 1) == 0
			if lead < 0:
				score = 100 + points + rank if master else 20 - points * 2 - rank
			elif suit != lead:
				score = 50 - points * 3 - rank
			elif power < top:
				score = 50 - points * 2 - rank
			elif last:
				score = 200 - rank
			elif master:
				score = 190 + points
			else:
				score = 60 + gathered / 5.0 + rank - points * 2
		elif lead < 0:
			var lower := _bits[hidden[suit] & (1 << power) - 1]
			score = (_bits[hidden[suit] >> (power + 1)] - lower) * 10 - points
		elif suit != lead:
			score = 200 + points * 2 + rank
		elif power < top:
			score = 100 + points / 5.0 + rank
		else:
			score = 50 - points + (rank if last else -rank)
		score += rng.next() * NOISE
		if score > best_score:
			best = index
			best_score = score
	return best


static func domino(
	options: PackedInt32Array, hand: PackedInt32Array, players: int, rng: Rng
) -> int:
	var held := PackedInt32Array([0, 0, 0, 0])
	for index in hand:
		held[index / FrenchDeck.PER_SUIT] |= 1 << TrebolDomino.position_of(index)
	var best := options[0]
	var best_score := -INF
	for index in options:
		var suit := index / FrenchDeck.PER_SUIT
		var position := TrebolDomino.position_of(index)
		var score := 0.0
		if position == TrebolDomino.CENTER:
			score = _bits[held[suit]] * 2 - 4
		else:
			var beyond := held[suit] >> (position + 1)
			var next := position + 1
			if position < TrebolDomino.CENTER:
				beyond = held[suit] & (1 << position) - 1
				next = TrebolDomino.below(suit, position, players)
			score = 5 + _bits[beyond] * 3
			if next >= 0 and held[suit] >> next & 1:
				score += 2
		score += rng.next() * NOISE
		if score > best_score:
			best = index
			best_score = score
	return best


static func _count_bits() -> PackedByteArray:
	var counts := PackedByteArray()
	counts.resize(SUIT_CARDS)
	for mask in range(1, SUIT_CARDS):
		counts[mask] = counts[mask >> 1] + (mask & 1)
	return counts
