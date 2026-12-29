class_name CariocaBrain
extends SearchJob

const DISTANCE_WEIGHT := 10.0
const ADDABLE_PENALTY := 5
const HOLD_LEFTOVER := 6
const EASY := {
	"careless": 0.3,
	"ignore_pile": 0.4,
	"points": 0.0,
	"danger": 0.0,
	"feed": 0.0,
	"watched": 0,
	"live": false,
	"noise": 8.0,
	"connect": 0.0,
	"outs": 0.0,
	"hold": 0,
}
const MEDIUM := {
	"careless": 0.0,
	"ignore_pile": 0.0,
	"points": 0.15,
	"danger": 0.2,
	"feed": 3.0,
	"watched": 1,
	"live": false,
	"noise": 0.5,
	"connect": 0.0,
	"outs": 0.0,
	"hold": 0,
}
const HARD := {
	"careless": 0.0,
	"ignore_pile": 0.0,
	"points": 0.15,
	"danger": 0.6,
	"feed": 3.0,
	"watched": 4,
	"live": true,
	"noise": 0.2,
	"connect": 1.0,
	"outs": 1.5,
	"hold": 3,
}

var _profile: Dictionary
var _facts: CariocaFacts
var _legal: Array[Dictionary]
var _meter: CariocaDistance
var _live := PackedByteArray()
var _shapes := PackedInt32Array()
var _noise := PackedFloat64Array()
var _tightest := 0


static func create(
	profile: Dictionary, view: Dictionary, legal: Array[Dictionary], rng: Rng
) -> CariocaBrain:
	var brain := CariocaBrain.new()
	brain.rounds = 1
	brain._profile = profile
	brain._legal = legal
	brain._read(view)
	var sure := brain._decide(rng)
	if not sure.is_empty():
		brain.actions = [sure]
		return brain
	brain._list_discards(rng)
	return brain


func pick() -> Dictionary:
	if actions.size() == 1:
		return actions[0]
	run(0, 1)
	return SearchJob.best_action([self])


func fork() -> SearchJob:
	var other := CariocaBrain.new()
	other.rounds = rounds
	other._profile = _profile
	other._read(_facts.view)
	other.actions = actions
	other._shapes = _shapes
	other._noise = _noise
	other._tightest = _tightest
	return other


func run(first: int, step: int) -> void:
	totals.resize(actions.size())
	for option in range(first, actions.size(), step):
		totals[option] = evaluate(option, true)
	finished_rounds = int(first == 0)


func begin_round(_rng: Rng) -> void:
	pass


func evaluate(option: int, _must_finish: bool) -> float:
	var card: int = actions[option]["card"]
	var weight: float = _profile["points"] + _profile["danger"] * _facts.danger()
	var cost := _shapes[option] * DISTANCE_WEIGHT / CariocaDistance.UNIT
	cost -= CariocaRules.points(card) * weight
	cost += _facts.risk(card, _profile["watched"] as int) * _profile["feed"]
	cost += _facts.connections(card) * _profile["connect"]
	cost += _noise[option]
	if _profile["outs"] > 0.0 and not _facts.has_laid() and _shapes[option] == _tightest:
		var rest := CariocaRules.without(_facts.hand, [card])
		cost -= _facts.outs(_meter, rest, _live) * _profile["outs"]
	return -cost


func _read(view: Dictionary) -> void:
	_facts = CariocaFacts.read(view)
	if _profile["live"]:
		_live = _facts.live_counts()
	_meter = CariocaDistance.create(_facts.contract, _live)


func _decide(rng: Rng) -> Dictionary:
	if not _facts.view["drawn"]:
		return _pick_draw(rng)
	if _legal[0]["type"] == &"lay_down" and not _should_hold(_legal[0]):
		return _legal[0]
	var add := _best_add()
	if not add.is_empty():
		return add
	if rng.next() < _profile["careless"]:
		return _careless(rng)
	return {}


func _pick_draw(rng: Rng) -> Dictionary:
	if _legal.size() == 1 or not _wants_pile(rng):
		return _legal[0]
	return _legal[1]


func _wants_pile(rng: Rng) -> bool:
	if rng.next() < _profile["ignore_pile"]:
		return false
	var top: int = _facts.view["discards"][-1]
	if _facts.has_laid():
		return CariocaMelds.accepts(_facts.melds, top)
	var now := _meter.of(_facts.hand)
	var full := _facts.hand + PackedInt32Array([top])
	for card in CariocaFacts.distinct(_facts.hand):
		if _meter.of(CariocaRules.without(full, [card])) < now:
			return true
	return false


func _should_hold(lay_down: Dictionary) -> bool:
	if _profile["hold"] == 0 or _facts.laid.count(1) > 0:
		return false
	if _facts.view["draws"][_facts.seat] > _profile["hold"]:
		return false
	var used := 0
	for plan: Dictionary in lay_down["melds"]:
		used += (plan["cards"] as PackedInt32Array).size()
	return _facts.hand.size() - used >= HOLD_LEFTOVER


func _best_add() -> Dictionary:
	var best := {}
	var best_points := -1
	var best_room := -1
	for action in _legal:
		if action["type"] != &"add":
			continue
		var value := CariocaRules.points(action["card"] as int)
		if value < best_points:
			continue
		var room := _follow_ups(action)
		if value == best_points and room <= best_room:
			continue
		best = action
		best_points = value
		best_room = room
	return best


func _follow_ups(action: Dictionary) -> int:
	var card: int = action["card"]
	var meld := _facts.melds[action["meld"] as int]
	var grown := CariocaMelds.extended(meld, card, action["end"] as int)
	return CariocaMelds.add_options(CariocaRules.without(_facts.hand, [card]), [grown]).size()


func _discards() -> Array[Dictionary]:
	return _legal.filter(func(action: Dictionary) -> bool: return action["type"] == &"discard")


func _careless(rng: Rng) -> Dictionary:
	var discards := _discards()
	var plain := discards.filter(
		func(action: Dictionary) -> bool: return not FrenchDeck.is_joker(action["card"] as int)
	)
	var pool := discards if plain.is_empty() else plain
	return pool[rng.below(pool.size())]


func _list_discards(rng: Rng) -> void:
	var seen := {}
	_tightest = CariocaDistance.FAR
	for action in _discards():
		var card: int = action["card"]
		if seen.has(CariocaRules.face(card)):
			continue
		seen[CariocaRules.face(card)] = true
		actions.append(action)
		var shape := _shape(card)
		_shapes.append(shape)
		_tightest = mini(_tightest, shape)
		_noise.append(rng.next() * _profile["noise"])


func _shape(card: int) -> int:
	if _facts.has_laid():
		var fits := CariocaMelds.accepts(_facts.melds, card)
		return ADDABLE_PENALTY * CariocaDistance.UNIT if fits else 0
	return _meter.of(CariocaRules.without(_facts.hand, [card]))
