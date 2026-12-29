class_name CariocaDistance
extends RefCounted

const UNIT := 5
const RARE := 7
const GONE := 20
const COPIES := 2
const FAR := 1 << 30
const SUITS := FrenchDeck.SUITS
const RANKS := FrenchDeck.PER_SUIT
const ALL := (1 << RANKS) - 1
const WINDOWS := 3
const TRIO_STEPS: Array[Vector2i] = [
	Vector2i(1, UNIT),
	Vector2i(1, RARE),
	Vector2i(2, UNIT),
	Vector2i(2, RARE),
	Vector2i(3, UNIT),
	Vector2i(1, GONE),
	Vector2i(3, RARE),
	Vector2i(2, GONE),
	Vector2i(3, GONE),
]

static var _sizes := _count_bits()

var _contract: CariocaContracts
var _masks := PackedInt32Array()
var _gone := PackedInt32Array([0, 0, 0, 0])
var _rare := PackedInt32Array([0, 0, 0, 0])
var _cheap_gone := 0
var _cheap_rare := 0
var _ones := PackedInt32Array([0, 0, 0, 0])
var _twos := PackedInt32Array([0, 0, 0, 0])
var _jokers := 0
var _windows := PackedInt32Array()
var _best := FAR


static func create(contract: CariocaContracts, live := PackedByteArray()) -> CariocaDistance:
	var meter := CariocaDistance.new()
	meter._contract = contract
	var starts := 1 if contract.length == RANKS else RANKS
	for start in starts:
		var mask := 0
		for step in contract.length:
			mask |= 1 << (start + step) % RANKS
		meter._masks.append(mask)
	if not live.is_empty():
		meter._weigh(live)
	return meter


static func _count_bits() -> PackedByteArray:
	var sizes := PackedByteArray()
	sizes.resize(ALL + 1)
	for mask in range(1, ALL + 1):
		sizes[mask] = sizes[mask >> 1] + (mask & 1)
	return sizes


func _weigh(live: PackedByteArray) -> void:
	_cheap_gone = ALL
	var none_full := ALL
	for suit in SUITS:
		for rank in RANKS:
			var left := live[rank * SUITS + suit]
			if left == 0:
				_gone[suit] |= 1 << rank
			elif left < COPIES:
				_rare[suit] |= 1 << rank
		_cheap_gone &= _gone[suit]
		none_full &= _gone[suit] | _rare[suit]
	_cheap_rare = none_full & ~_cheap_gone


func of(hand: PackedInt32Array) -> int:
	_ones.fill(0)
	_twos.fill(0)
	_jokers = 0
	for card in hand:
		var suit := card >> CardCode.SUIT_SHIFT & CardCode.SUIT_MASK
		if suit == FrenchDeck.JOKER:
			_jokers += 1
			continue
		var bit := 1 << (card & CardCode.RANK_MASK) - 1
		if _ones[suit] & bit:
			_twos[suit] |= bit
		else:
			_ones[suit] |= bit
	_best = FAR
	if _contract.mixed:
		var missing := ALL & ~(_ones[0] | _ones[1] | _ones[2] | _ones[3])
		var gone := _sizes[missing & _cheap_gone]
		var rare := _sizes[missing & _cheap_rare]
		_finish(gone, rare, _sizes[missing] - gone - rare)
		return _best
	if _contract.runs > 0:
		_list_windows()
	_pick(0, _contract.runs, 0, 0, 0)
	return _best


func _list_windows() -> void:
	_windows.clear()
	var present := PackedByteArray()
	present.resize(_masks.size())
	for suit in SUITS:
		var held := _ones[suit]
		var most := 0
		for index in _masks.size():
			var size := _sizes[held & _masks[index]]
			present[index] = size
			most = maxi(most, size)
		var taken := 0
		for index in _masks.size():
			if present[index] >= most - 1:
				_add_window(suit, _masks[index])
				taken += 1
		var level := most - 2
		while taken < WINDOWS and level >= 0:
			for index in _masks.size():
				if present[index] == level and taken < WINDOWS:
					_add_window(suit, _masks[index])
					taken += 1
			level -= 1
	_windows.sort()


func _add_window(suit: int, mask: int) -> void:
	var missing := mask & ~_ones[suit]
	var cost := (
		_sizes[missing] * UNIT
		+ _sizes[missing & _gone[suit]] * (GONE - UNIT)
		+ _sizes[missing & _rare[suit]] * (RARE - UNIT)
	)
	_windows.append(cost << RANKS + 2 | suit << RANKS | mask)


func _pick(from: int, left: int, gone: int, rare: int, full: int) -> void:
	if left == 0:
		_finish(gone, rare, full)
		return
	var spent := gone * GONE + rare * RARE + full * UNIT - _jokers * GONE
	for index in range(from, _windows.size()):
		var window := _windows[index]
		if spent + left * (window >> RANKS + 2) >= _best:
			return
		var mask := window & ALL
		var suit := window >> RANKS & 3
		var ones := _ones[suit]
		var twos := _twos[suit]
		var missing := mask & ~ones
		var more_gone := _sizes[missing & _gone[suit]]
		var more_rare := _sizes[missing & _rare[suit]]
		_ones[suit] = ones & ~mask | twos & mask
		_twos[suit] = twos & ~mask
		_pick(
			index,
			left - 1,
			gone + more_gone,
			rare + more_rare,
			full + _sizes[missing] - more_gone - more_rare
		)
		_ones[suit] = ones
		_twos[suit] = twos


func _finish(gone: int, rare: int, full: int) -> void:
	var total := gone * GONE + rare * RARE + full * UNIT
	if _contract.trios > 0:
		var one := 0
		var two := 0
		var three := 0
		for suit in SUITS:
			var mask := _ones[suit]
			three |= two & mask
			two |= one & mask
			one |= mask
			mask = _twos[suit]
			three |= two & mask
			two |= one & mask
			one |= mask
		var left := _contract.trios - _sizes[three]
		if left > 0:
			var short: Array[int] = [0, two & ~three, one & ~two, ALL & ~one]
			for step in TRIO_STEPS:
				var ranks := short[step.x]
				if step.y == GONE:
					ranks &= _cheap_gone
				elif step.y == RARE:
					ranks &= _cheap_rare
				else:
					ranks &= ~(_cheap_gone | _cheap_rare)
				var taken := mini(_sizes[ranks], left)
				if taken == 0:
					continue
				total += step.x * step.y * taken
				if step.y == GONE:
					gone += taken
				elif step.y == RARE:
					rare += taken
				else:
					full += taken
				left -= taken
				if left == 0:
					break
	var jokers := _jokers
	var saved := mini(jokers, gone)
	total -= saved * GONE
	jokers -= saved
	saved = mini(jokers, rare)
	total -= saved * RARE
	total -= mini(jokers - saved, full) * UNIT
	_best = mini(_best, total)
