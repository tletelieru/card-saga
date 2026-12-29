class_name BriscaKnowledge
extends RefCounted

const STRONGEST := 10
const ATTEMPTS := 6
const SUITS := 4

var seat: int
var players: int
var trump: int
var hand: PackedInt32Array
var counts: PackedInt32Array
var _trump_card: int
var _holder := -1
var _pool := PackedInt32Array()
var _need := PackedInt32Array()
var _caps := PackedInt32Array()


static func from_view(view: Dictionary, counting: bool) -> BriscaKnowledge:
	var known := BriscaKnowledge.new()
	known._read(view, counting)
	return known


func deal(rng: Rng) -> Array[PackedInt32Array]:
	var hands: Array[PackedInt32Array] = []
	for attempt in ATTEMPTS:
		hands = _deal_with(_caps, rng)
		if not hands.is_empty():
			break
	if hands.is_empty():
		hands = _deal_with(PackedInt32Array(), rng)
	if _holder >= 0:
		hands[_holder].append(_trump_card)
	hands[seat] = hand.duplicate()
	return hands


func _read(view: Dictionary, counting: bool) -> void:
	seat = view["seat"]
	players = view["players"]
	hand = BriscaRules.to_indexes(view["hand"] as PackedInt32Array)
	counts = view["hand_counts"]
	_trump_card = BriscaRules.to_index(view["trump"] as int)
	trump = _trump_card / BriscaRules.PER_SUIT
	if counting:
		_caps.resize(players * SUITS)
		_caps.fill(STRONGEST)
	var seen := hand.duplicate()
	var piles: Array[Dictionary] = []
	piles.assign(view["tricks"] as Array)
	piles.append({"leader": view["leader"], "cards": view["current"]})
	var played := PackedInt32Array()
	for pile in piles:
		var cards := BriscaRules.to_indexes(pile["cards"] as PackedInt32Array)
		played.append_array(cards)
		if counting:
			_learn(pile["leader"] as int, cards)
	seen.append_array(played)
	var dealer: int = view["dealer"]
	if not played.has(_trump_card) and dealer != seat:
		_holder = dealer
	for index in BriscaRules.deck(players):
		if not seen.has(index) and not (_holder >= 0 and index == _trump_card):
			_pool.append(index)
	for other in players:
		var need := 0 if other == seat else counts[other]
		_need.append(need - 1 if other == _holder else need)


func _learn(leader: int, cards: PackedInt32Array) -> void:
	for position in range(1, cards.size()):
		var other := (leader + position) % players
		var before := cards.slice(0, position)
		var best := before[BriscaRules.best_of(before, trump)]
		var power := BriscaRules.STRENGTH[best % BriscaRules.PER_SUIT]
		var lead := cards[0] / BriscaRules.PER_SUIT
		var suit := cards[position] / BriscaRules.PER_SUIT
		var best_suit := best / BriscaRules.PER_SUIT
		var beaten := BriscaRules.beats(cards[position], best, trump)
		if suit == lead:
			if best_suit == lead and not beaten:
				_lower(other, lead, power)
			continue
		_lower(other, lead, 0)
		if suit == trump:
			if best_suit == trump and not beaten:
				_lower(other, trump, power)
			continue
		_lower(other, trump, power if best_suit == trump else 0)


func _lower(other: int, suit: int, value: int) -> void:
	var slot := other * SUITS + suit
	_caps[slot] = mini(_caps[slot], value)


func _fits(index: int, other: int, caps: PackedInt32Array) -> bool:
	if caps.is_empty():
		return true
	var power := BriscaRules.STRENGTH[index % BriscaRules.PER_SUIT]
	return power <= caps[other * SUITS + index / BriscaRules.PER_SUIT]


func _deal_with(caps: PackedInt32Array, rng: Rng) -> Array[PackedInt32Array]:
	var left := _need.duplicate()
	var hands: Array[PackedInt32Array] = []
	for other in players:
		hands.append(PackedInt32Array())
	var mixed := rng.shuffle(_pool)
	var choices := PackedInt32Array()
	for index in mixed:
		var count := 0
		for other in players:
			if _need[other] > 0 and _fits(index, other, caps):
				count += 1
		choices.append(count)
	for wanted in players + 1:
		for position in mixed.size():
			if choices[position] != wanted:
				continue
			var index := mixed[position]
			var open := PackedInt32Array()
			var total := 0
			for other in players:
				if left[other] > 0 and _fits(index, other, caps):
					open.append(other)
					total += left[other]
			if open.is_empty():
				return []
			var chosen := _pick(open, left, rng.next() * total)
			hands[chosen].append(index)
			left[chosen] -= 1
	return hands


func _pick(open: PackedInt32Array, left: PackedInt32Array, roll: float) -> int:
	for other in open:
		roll -= left[other]
		if roll < 0.0:
			return other
	return open[-1]
