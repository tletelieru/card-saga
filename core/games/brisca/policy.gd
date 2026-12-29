class_name BriscaPolicy
extends RefCounted

const NOISE := 0.01
const WORTH_TRUMPING := 10
const WORTH_WINNING := 4
const MASTER_LEAD := 30


static func cost(index: int, trump: int) -> float:
	var rank := index % BriscaRules.PER_SUIT
	var power := BriscaRules.STRENGTH[rank]
	var trump_cost := 20 + power if index / BriscaRules.PER_SUIT == trump else 0
	return BriscaRules.POINTS[rank] * 2 + trump_cost + power / 10.0


static func cheapest(cards: PackedInt32Array, trump: int, rng: Rng) -> int:
	var best := cards[0]
	var top := -INF
	for index in cards:
		var value := -cost(index, trump) + rng.next() * NOISE
		if value > top:
			top = value
			best = index
	return best


static func richest(cards: PackedInt32Array, rng: Rng) -> int:
	var best := cards[0]
	var top := -INF
	for index in cards:
		var rank := index % BriscaRules.PER_SUIT
		var value := BriscaRules.POINTS[rank] * 2 - BriscaRules.STRENGTH[rank] / 10.0
		value += rng.next() * NOISE
		if value > top:
			top = value
			best = index
	return best


static func table_points(current: PackedInt32Array) -> int:
	var total := 0
	for index in current:
		total += BriscaRules.POINTS[index % BriscaRules.PER_SUIT]
	return total


static func easy(
	cards: PackedInt32Array, current: PackedInt32Array, trump: int, players: int, rng: Rng
) -> int:
	if current.is_empty():
		return cheapest(cards, trump, rng)
	var best := current[BriscaRules.best_of(current, trump)]
	var on_table := table_points(current)
	var best_is_trump := best / BriscaRules.PER_SUIT == trump
	var same_suit := PackedInt32Array()
	var trumps := PackedInt32Array()
	for index in cards:
		if not BriscaRules.beats(index, best, trump):
			continue
		if index / BriscaRules.PER_SUIT != trump or best_is_trump:
			same_suit.append(index)
		else:
			trumps.append(index)
	if not same_suit.is_empty() and (current.size() == players - 1 or on_table > 0):
		return richest(same_suit, rng)
	if not trumps.is_empty() and on_table >= WORTH_TRUMPING:
		return cheapest(trumps, trump, rng)
	return cheapest(cards, trump, rng)


static func counting(
	cards: PackedInt32Array,
	current: PackedInt32Array,
	trump: int,
	hands: Array[PackedInt32Array],
	turn: int,
	rng: Rng
) -> int:
	if current.is_empty():
		return _lead(cards, trump, hands, turn, rng)
	var best := current[BriscaRules.best_of(current, trump)]
	var on_table := table_points(current)
	var last := current.size() == hands.size() - 1
	var best_is_trump := best / BriscaRules.PER_SUIT == trump
	var plain := PackedInt32Array()
	var trumps := PackedInt32Array()
	var risky := PackedInt32Array()
	for index in cards:
		if not BriscaRules.beats(index, best, trump):
			continue
		var is_trump := index / BriscaRules.PER_SUIT == trump
		if (not is_trump or best_is_trump) and (last or is_master(index, trump, hands, turn)):
			plain.append(index)
		if is_trump and not best_is_trump:
			trumps.append(index)
		if not is_trump and BriscaRules.POINTS[index % BriscaRules.PER_SUIT] == 0:
			risky.append(index)
	if not plain.is_empty():
		return richest(plain, rng)
	if not trumps.is_empty() and on_table >= WORTH_TRUMPING:
		return cheapest(trumps, trump, rng)
	if not risky.is_empty() and on_table >= WORTH_WINNING:
		return cheapest(risky, trump, rng)
	return cheapest(cards, trump, rng)


static func is_master(index: int, trump: int, hands: Array[PackedInt32Array], turn: int) -> bool:
	var suit := index / BriscaRules.PER_SUIT
	var power := BriscaRules.STRENGTH[index % BriscaRules.PER_SUIT]
	var trumps_out := false
	for seat in hands.size():
		if seat == turn:
			continue
		for other in hands[seat]:
			var other_suit := other / BriscaRules.PER_SUIT
			if other_suit == suit and BriscaRules.STRENGTH[other % BriscaRules.PER_SUIT] > power:
				return false
			if other_suit == trump:
				trumps_out = true
	return suit == trump or not trumps_out


static func _lead(
	cards: PackedInt32Array, trump: int, hands: Array[PackedInt32Array], turn: int, rng: Rng
) -> int:
	var best := cards[0]
	var top := -INF
	for index in cards:
		var worth := BriscaRules.POINTS[index % BriscaRules.PER_SUIT]
		var value := -cost(index, trump)
		if (
			index / BriscaRules.PER_SUIT != trump
			and worth > 0
			and is_master(index, trump, hands, turn)
		):
			value = MASTER_LEAD + worth
		value += rng.next() * NOISE
		if value > top:
			top = value
			best = index
	return best
