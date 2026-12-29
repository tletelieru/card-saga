class_name CariocaFinder
extends RefCounted

const LIMIT := 400
const MOST := 3
const WILD := -1
const SUITS := FrenchDeck.SUITS
const RANKS := FrenchDeck.PER_SUIT

var _contract: CariocaContracts
var _counts := PackedInt32Array()
var _jokers := 0
var _runs: Array[PackedInt32Array] = []
var _trios: Array[PackedInt32Array] = []
var _found: Array[Array] = []


static func find(
	hand: PackedInt32Array, contract: CariocaContracts, most: int = MOST
) -> Array[Array]:
	return CariocaFinder.new()._search(hand, contract, most)


static func _slot(rank: int, suit: int) -> int:
	return (rank - 1) * SUITS + suit


func _search(hand: PackedInt32Array, contract: CariocaContracts, most: int) -> Array[Array]:
	_contract = contract
	_counts.resize(RANKS * SUITS)
	for card in hand:
		if FrenchDeck.is_joker(card):
			_jokers += 1
		else:
			_counts[_slot(CardCode.rank(card), CardCode.suit(card))] += 1
	if contract.runs > 0:
		_list_runs()
		if _runs.is_empty():
			return []
	if contract.trios > 0:
		_list_trios()
		if _trios.size() < contract.trios:
			return []
	_pick_runs(0, [])
	return _best(hand, most)


func _best(hand: PackedInt32Array, most: int) -> Array[Array]:
	var order := PackedInt32Array()
	for index in _found.size():
		order.append(-_used_points(_found[index]) * LIMIT * 2 + index)
	order.sort()
	var seen := {}
	var plans: Array[Array] = []
	for key in order:
		var pieces := _found[posmod(key, LIMIT * 2)]
		var names := pieces.map(func(piece: PackedInt32Array) -> String: return str(piece))
		names.sort()
		if seen.has(names):
			continue
		seen[names] = true
		plans.append(_with_cards(hand, pieces))
		if plans.size() == most:
			break
	return plans


func _used_points(pieces: Array) -> int:
	var total := 0
	for piece: PackedInt32Array in pieces:
		for slot in piece:
			if slot == WILD:
				total += CariocaRules.JOKER_POINTS
			else:
				total += CariocaRules.points(CardCode.make(slot % SUITS, slot / SUITS + 1))
	return total


func _with_cards(hand: PackedInt32Array, pieces: Array) -> Array:
	var left := Array(hand)
	left.reverse()
	var plans: Array[Dictionary] = []
	for index in pieces.size():
		var cards := PackedInt32Array()
		for slot in pieces[index] as PackedInt32Array:
			var wanted := CardCode.make(FrenchDeck.JOKER, 0)
			if slot != WILD:
				wanted = CardCode.make(slot % SUITS, slot / SUITS + 1)
			for card: int in left:
				if CariocaRules.face(card) == wanted:
					cards.append(card)
					left.erase(card)
					break
		var run := index < _contract.runs
		var kind := CariocaRules.Kind.RUN if run else CariocaRules.Kind.TRIO
		plans.append({"kind": kind, "cards": cards})
	return plans


func _list_trios() -> void:
	for rank in range(1, RANKS + 1):
		var slots := PackedInt32Array()
		for suit in SUITS:
			if _counts[_slot(rank, suit)] > 0:
				slots.append(_slot(rank, suit))
		for jokers in mini(CariocaRules.TRIO_JOKERS, _jokers) + 1:
			_grow_trio(slots, 0, CariocaRules.TRIO - jokers, PackedInt32Array(), jokers)


func _grow_trio(
	slots: PackedInt32Array, from: int, missing: int, taken: PackedInt32Array, jokers: int
) -> void:
	if missing == 0:
		var trio := taken.duplicate()
		for joker in jokers:
			trio.append(WILD)
		_trios.append(trio)
		return
	if from == slots.size():
		return
	for used in range(mini(_counts[slots[from]], missing), -1, -1):
		var more := taken.duplicate()
		for time in used:
			more.append(slots[from])
		_grow_trio(slots, from + 1, missing - used, more, jokers)


func _list_runs() -> void:
	if _contract.mixed:
		_list_runs_of(Array(range(SUITS)))
		return
	for suit in SUITS:
		_list_runs_of([suit])


func _list_runs_of(suits: Array) -> void:
	for start in RANKS:
		var base := PackedInt32Array()
		var present := PackedInt32Array()
		for index in _contract.length:
			var slot := _held((start + index) % RANKS + 1, suits)
			base.append(slot)
			if slot != WILD:
				present.append(index)
		var missing := base.size() - present.size()
		if present.is_empty() or missing > _jokers:
			continue
		var swaps := _jokers - missing
		if _contract.length > CariocaContracts.LIST[0][2]:
			swaps = mini(swaps, 1)
		for swap in _subsets(present, swaps):
			var slots := base.duplicate()
			for index in swap:
				slots[index] = WILD
			if slots.count(WILD) < slots.size() and not _has_wild_pair(slots):
				_runs.append(slots)


func _held(rank: int, suits: Array) -> int:
	var best := WILD
	var most := 0
	for suit: int in suits:
		var slot := _slot(rank, suit)
		if _counts[slot] > most:
			most = _counts[slot]
			best = slot
	return best


static func _has_wild_pair(slots: PackedInt32Array) -> bool:
	for index in range(1, slots.size()):
		if slots[index] == WILD and slots[index - 1] == WILD:
			return true
	return false


static func _subsets(items: PackedInt32Array, largest: int) -> Array[PackedInt32Array]:
	var all: Array[PackedInt32Array] = [PackedInt32Array()]
	for item in items:
		for index in all.size():
			if all[index].size() < largest:
				all.append(all[index] + PackedInt32Array([item]))
	return all


func _take(piece: PackedInt32Array) -> bool:
	for index in piece.size():
		var slot := piece[index]
		var left := _jokers if slot == WILD else _counts[slot]
		if left == 0:
			_give(piece.slice(0, index))
			return false
		if slot == WILD:
			_jokers -= 1
		else:
			_counts[slot] -= 1
	return true


func _give(piece: PackedInt32Array) -> void:
	for slot in piece:
		if slot == WILD:
			_jokers += 1
		else:
			_counts[slot] += 1


func _pick_runs(from: int, chosen: Array[PackedInt32Array]) -> void:
	if _found.size() >= LIMIT:
		return
	if chosen.size() == _contract.runs:
		_pick_trios(0, chosen, [])
		return
	for index in range(from, _runs.size()):
		if _take(_runs[index]):
			_pick_runs(index, chosen + ([_runs[index]] as Array[PackedInt32Array]))
			_give(_runs[index])


func _pick_trios(from: int, chosen: Array[PackedInt32Array], ranks: Array[int]) -> void:
	if _found.size() >= LIMIT:
		return
	if ranks.size() == _contract.trios:
		_found.append(chosen)
		return
	for index in range(from, _trios.size()):
		var rank := _trios[index][0] / SUITS
		if ranks.has(rank) or not _take(_trios[index]):
			continue
		_pick_trios(
			index,
			chosen + ([_trios[index]] as Array[PackedInt32Array]),
			ranks + ([rank] as Array[int])
		)
		_give(_trios[index])
