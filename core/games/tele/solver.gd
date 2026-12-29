class_name TeleSolver
extends RefCounted

const SLOTS := 52
const SUITS := FrenchDeck.SUITS
const RANKS := FrenchDeck.PER_SUIT
const MIN_MELD := 3
const LONGEST := 5
const WEIGHT := 64
const IMPOSSIBLE := -1000000
const CACHE_LIMIT := 60000
const LANE := 5
const LANES := 10
const NEVER := 15
const ONES := 0x210842108421
const LOW := ONES * NEVER
const GUARDS := ONES << 4
const ALL := (1 << LANE * LANES) - 1
const NOTHING_LEFT := LOW ^ NEVER

static var _keys := _make_keys()
static var _by_thread: Dictionary[int, TeleSolver] = {}
static var _lock := Mutex.new()

var _counts := PackedByteArray()
var _key := 0
var _needs: Dictionary[int, int] = {}
var _values: Dictionary[int, int] = {}


static func _make_keys() -> PackedInt64Array:
	var rng := Rng.new(20261229)
	var keys := PackedInt64Array()
	for slot in SLOTS:
		var high := rng.below(1 << 30)
		keys.append((high << 30 | rng.below(1 << 30)) << 4)
	return keys


static func mine() -> TeleSolver:
	var thread := OS.get_thread_caller_id()
	_lock.lock()
	if not _by_thread.has(thread):
		_by_thread[thread] = TeleSolver.new()
	var solver := _by_thread[thread]
	_lock.unlock()
	return solver


func _init() -> void:
	_counts.resize(SLOTS)


static func slot_of(card: int) -> int:
	return (CardCode.rank(card) - 1) * SUITS + CardCode.suit(card)


func distance(cards: PackedInt32Array, trump: int) -> int:
	var wilds := _load(cards, trump)
	var extra := maxi(cards.size() - TeleRules.HAND_SIZE, 0)
	var needs := _least_needs(0)
	var best := NEVER
	for dropped in range(extra, LANES):
		var need := needs >> LANE * dropped & NEVER
		best = mini(best, maxi(dropped - extra, need - wilds))
	return best


func can_partition(cards: PackedInt32Array, trump: int) -> bool:
	var wilds := _load(cards, trump)
	return _least_needs(0) & NEVER <= wilds


func points(cards: PackedInt32Array, trump: int, complete: bool = false) -> int:
	return maxi(_best_value(0, _load(cards, trump), complete), 0) / WEIGHT


func partition(cards: PackedInt32Array, trump: int, complete: bool) -> Dictionary:
	var wilds := _load(cards, trump)
	var groups: Array[Dictionary] = []
	_collect(wilds, complete, groups)
	return _build(cards, trump, groups)


func covers(hand: PackedInt32Array, trump: int) -> PackedInt32Array:
	var verdicts: Dictionary[int, bool] = {}
	var found := PackedInt32Array()
	for card in hand:
		var face := -1 if TeleRules.is_wild(card, trump) else TeleRules.face(card)
		if not verdicts.has(face):
			verdicts[face] = can_partition(TeleRules.without(hand, card), trump)
		if verdicts[face]:
			found.append(card)
	return found


func _load(cards: PackedInt32Array, trump: int) -> int:
	if _needs.size() > CACHE_LIMIT:
		_needs.clear()
	if _values.size() > CACHE_LIMIT:
		_values.clear()
	_counts.fill(0)
	_key = 0
	var wilds := 0
	for card in cards:
		if TeleRules.is_wild(card, trump):
			wilds += 1
		else:
			_put(slot_of(card), 1)
	return wilds


func _put(slot: int, amount: int) -> void:
	_counts[slot] += amount
	_key += _keys[slot] * amount


func _least_needs(from: int) -> int:
	while from < SLOTS and _counts[from] == 0:
		from += 1
	if from == SLOTS:
		return NOTHING_LEFT
	var key := _key
	var known: int = _needs.get(key, -1)
	if known >= 0:
		return known
	_put(from, -1)
	var best := (_least_needs(from) << LANE | NEVER) & ALL
	best = _with_trios(from, from, 1, best)
	best = _with_runs(from, best)
	_put(from, 1)
	_needs[key] = best
	return best


func _with_trios(from: int, slot: int, size: int, best: int) -> int:
	best = _closest(best, _least_needs(from), maxi(MIN_MELD - size, 0))
	if size == LONGEST:
		return best
	for other in range(slot, (from / SUITS + 1) * SUITS):
		if _counts[other] == 0:
			continue
		_put(other, -1)
		best = _with_trios(from, other, size + 1, best)
		_put(other, 1)
	return best


func _with_runs(from: int, best: int) -> int:
	var suit := from % SUITS
	var rank := from / SUITS
	var below: Array[int] = []
	var below_gaps := 0
	for back in LONGEST:
		if back > 0:
			var low := posmod(rank - back, RANKS) * SUITS + suit
			if _counts[low] == 0:
				below_gaps += 1
				continue
			_put(low, -1)
			below.append(low)
		var taken: Array[int] = []
		var gaps := below_gaps
		for ahead in LONGEST - back:
			if ahead > 0:
				var high := (rank + ahead) % RANKS * SUITS + suit
				if _counts[high] == 0:
					gaps += 1
					continue
				_put(high, -1)
				taken.append(high)
			var length := back + ahead + 1
			if length > 1:
				best = _closest(best, _least_needs(from), gaps + maxi(MIN_MELD - length, 0))
		for slot in taken:
			_put(slot, 1)
	for slot in below:
		_put(slot, 1)
	return best


static func _closest(best: int, needs: int, more: int) -> int:
	var other := needs + ONES * more
	var over := other & GUARDS
	other = (other | over - (over >> 4)) & LOW
	var larger := (best | GUARDS) - other & GUARDS
	var mask := larger - (larger >> 4)
	return other & mask | best & ~mask


func _best_value(from: int, wilds: int, complete: bool) -> int:
	while from < SLOTS and _counts[from] == 0:
		from += 1
	if from == SLOTS:
		return 0
	var key := _key + wilds * 2 + int(complete)
	var known: int = _values.get(key, -1)
	if known != -1:
		return known
	var best := IMPOSSIBLE
	for group in _groups(from, wilds, complete):
		best = maxi(best, _value_with(from, wilds, complete, group))
	_values[key] = best
	return best


func _value_with(from: int, wilds: int, complete: bool, group: Dictionary) -> int:
	var slots: PackedInt32Array = group["slots"]
	for slot in slots:
		_put(slot, -1)
	var value := 0
	var rest := _best_value(from, wilds - group["wilds"], complete)
	if group["size"] > 0:
		value = maxi(group["size"] - TeleRules.FREE_SIZE, 0) * WEIGHT + group["size"]
	for slot in slots:
		_put(slot, 1)
	return IMPOSSIBLE if rest == IMPOSSIBLE else value + rest


func _groups(from: int, wilds: int, complete: bool) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not complete:
		found.append({"slots": PackedInt32Array([from]), "size": 0, "wilds": 0})
	_put(from, -1)
	_add_trios(from, from, PackedInt32Array([from]), wilds, found)
	_put(from, 1)
	_add_runs(from, wilds, found)
	return found


func _add_trios(
	from: int, slot: int, slots: PackedInt32Array, wilds: int, found: Array[Dictionary]
) -> void:
	for used in range(maxi(MIN_MELD - slots.size(), 0), wilds + 1):
		var trio := {"slots": slots, "size": slots.size() + used, "wilds": used, "start": -1}
		found.append(trio)
	for other in range(slot, (from / SUITS + 1) * SUITS):
		if _counts[other] == 0:
			continue
		_put(other, -1)
		var more := slots.duplicate()
		more.append(other)
		_add_trios(from, other, more, wilds, found)
		_put(other, 1)


func _add_runs(from: int, wilds: int, found: Array[Dictionary]) -> void:
	var suit := from % SUITS
	var rank := from / SUITS
	var below := PackedInt32Array()
	var below_gaps := 0
	for back in RANKS:
		if back > 0:
			var low := posmod(rank - back, RANKS) * SUITS + suit
			if _counts[low] == 0:
				below_gaps += 1
				if below_gaps > wilds:
					break
				continue
			below.append(low)
		var slots := below.duplicate()
		slots.append(from)
		var gaps := below_gaps
		for ahead in RANKS - back:
			if ahead > 0:
				var high := (rank + ahead) % RANKS * SUITS + suit
				if _counts[high] == 0:
					gaps += 1
					if gaps > wilds:
						break
					continue
				slots.append(high)
			var length := back + ahead + 1
			if length == 1:
				continue
			for used in range(gaps + maxi(MIN_MELD - length, 0), wilds + 1):
				(
					found
					. append(
						{
							"slots": slots.duplicate(),
							"size": length + used - gaps,
							"wilds": used,
							"start": posmod(rank - back, RANKS),
							"length": length,
						}
					)
				)


func _collect(wilds: int, complete: bool, groups: Array[Dictionary]) -> void:
	var from := 0
	while from < SLOTS:
		if _counts[from] == 0:
			from += 1
			continue
		var target := _best_value(from, wilds, complete)
		if target == IMPOSSIBLE:
			return
		for group in _groups(from, wilds, complete):
			if _value_with(from, wilds, complete, group) != target:
				continue
			for slot: int in group["slots"]:
				_put(slot, -1)
			wilds -= group["wilds"]
			if group["size"] > 0:
				groups.append(group)
			break


func _build(cards: PackedInt32Array, trump: int, groups: Array[Dictionary]) -> Dictionary:
	var pools: Dictionary[int, PackedInt32Array] = {}
	var wilds := PackedInt32Array()
	for card in cards:
		if TeleRules.is_wild(card, trump):
			wilds.append(card)
			continue
		var slot := slot_of(card)
		pools[slot] = pools.get(slot, PackedInt32Array())
		pools[slot].append(card)
	var melds: Array[PackedInt32Array] = []
	var total := 0
	for group in groups:
		var meld := PackedInt32Array()
		var slots: PackedInt32Array = group["slots"]
		var order := slots
		if group["start"] >= 0:
			order = PackedInt32Array()
			for step in group["length"] as int:
				var rank: int = (group["start"] + step) % RANKS
				order.append(rank * SUITS + slots[0] % SUITS)
		for slot in order:
			if slots.has(slot):
				meld.append(_take(pools[slot]))
			else:
				meld.append(_take(wilds))
		while meld.size() < group["size"]:
			meld.append(_take(wilds))
		total += maxi(meld.size() - TeleRules.FREE_SIZE, 0)
		melds.append(meld)
	var loose := PackedInt32Array()
	for slot in pools:
		loose.append_array(pools[slot])
	loose.append_array(wilds)
	return {"melds": melds, "loose": loose, "points": total}


static func _take(pool: PackedInt32Array) -> int:
	var card := pool[-1]
	pool.remove_at(pool.size() - 1)
	return card
