class_name TeleSearch
extends SearchJob

const DISTANCE_WEIGHT := 100.0
const POINT_WEIGHT := 4.0
const HOLD_WEIGHT := 8.0
const LINK_WEIGHT := 0.6
const DEFENSE := 6.0
const OUTS_FROM := 2
const CANDIDATES := 5
const TAKE_MARGIN := 6.0
const CERTAIN := 1000000.0
const WILD_LINKS := 6

var _view: Dictionary
var _hand: PackedInt32Array
var _trump: int
var _known: TeleKnowledge
var _outs_margin: int
var _noise: float
var _solver := TeleSolver.new()
var _rng: Rng
var _ready := false


static func create(
	view: Dictionary, legal: Array[Dictionary], seed_number: int, outs_margin: int, noise: float
) -> TeleSearch:
	var search := TeleSearch.new()
	search._view = view
	search._hand = view["hand"]
	search._trump = view["trump"]
	search._outs_margin = outs_margin
	search._noise = noise
	search.seed_value = seed_number
	search.rounds = 1
	if not view["drawn"]:
		search.actions = legal
	else:
		var out := best_cover(search._solver, view, legal)
		if out.is_empty():
			search.actions = unique_discards(legal, search._trump)
		else:
			search.actions.append(out)
	return search


static func best_cover(
	solver: TeleSolver, view: Dictionary, legal: Array[Dictionary]
) -> Dictionary:
	var best := {}
	var best_points := -1
	for action in legal:
		if action["type"] != &"go_out":
			continue
		var rest := TeleRules.without(view["hand"] as PackedInt32Array, action["cover"] as int)
		var points := TeleScoring.out_points(solver, rest, view["trump"] as int)
		if points > best_points:
			best = action
			best_points = points
	return best


static func unique_discards(legal: Array[Dictionary], trump: int) -> Array[Dictionary]:
	var seen := {}
	var options: Array[Dictionary] = []
	for action in legal:
		if action["type"] != &"discard":
			continue
		var card: int = action["card"]
		var face := -1 if TeleRules.is_wild(card, trump) else TeleRules.face(card)
		if not seen.has(face):
			seen[face] = true
			options.append(action)
	return options


static func known_card(view: Dictionary, source: StringName) -> int:
	match source:
		TeleModule.DISCARD:
			return view["discards"][-1]
		TeleModule.TRUMP:
			return view["trump"]
	return view["mirror"]


func fork() -> SearchJob:
	var other := TeleSearch.new()
	other.actions = actions
	return other


func run(first: int, step: int) -> void:
	totals.resize(actions.size())
	if first == 0:
		super(first, step)


func begin_round(rng: Rng) -> void:
	_rng = rng
	_ready = false
	_known = TeleKnowledge.read(_view)


func evaluate(option: int, _must_finish: bool) -> float:
	if _view["drawn"]:
		return _evaluate_discard(option)
	return _evaluate_draw(option)


func _evaluate_discard(option: int) -> float:
	if option > 0:
		return 0.0
	var cards := PackedInt32Array()
	for action in actions:
		cards.append(action["card"] as int)
	var best := _best_discard(_hand, cards)
	totals[cards.find(best["card"] as int)] += CERTAIN
	return 0.0


func _evaluate_draw(option: int) -> float:
	var source: StringName = actions[option]["source"]
	if source == TeleModule.DECK:
		return TAKE_MARGIN - _cost(_hand)
	if _ready:
		return -CERTAIN
	var hand := _hand.duplicate()
	hand.append(known_card(_view, source))
	if _solver.distance(hand, _trump) == 0:
		_ready = true
		return CERTAIN
	return -(_best_discard(hand, _hand)["value"] as float)


func _best_discard(hand: PackedInt32Array, options: PackedInt32Array) -> Dictionary:
	var next: int = (_view["seat"] + 1) % _view["players"]
	var ranked: Array[Dictionary] = []
	var closest := TeleSolver.NEVER
	for card in options:
		var rest := TeleRules.without(hand, card)
		var away := _solver.distance(rest, _trump)
		var danger := _known.interest(next, card) * DEFENSE
		closest = mini(closest, away)
		(
			ranked
			. append(
				{
					"card": card,
					"rest": rest,
					"away": away,
					"order": ranked.size(),
					"value": _cost(rest) + danger + _rng.next() * _noise,
				}
			)
		)
	ranked.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return a.order < b.order if a.value == b.value else a.value < b.value
	)
	if _outs_margin == 0 or closest == 0 or closest > OUTS_FROM:
		return ranked[0]
	var contenders := ranked.filter(func(item: Dictionary) -> bool: return item.away == closest)
	var best: Dictionary = contenders[0]
	var best_outs := -1
	for item: Dictionary in contenders.slice(0, CANDIDATES):
		var outs := _live_outs(item["rest"] as PackedInt32Array, closest)
		if outs > best_outs + _outs_margin:
			best = item
			best_outs = outs
	return best


func _cost(cards: PackedInt32Array) -> float:
	var held := TeleRules.count_wilds(cards, _trump) + cards.count(TeleRules.mirror_of(_trump))
	return (
		_solver.distance(cards, _trump) * DISTANCE_WEIGHT
		- _solver.points(cards, _trump) * POINT_WEIGHT
		- held * HOLD_WEIGHT
		- _links(cards) * LINK_WEIGHT
	)


func _links(cards: PackedInt32Array) -> int:
	var plain := PackedInt32Array()
	for card in cards:
		if not TeleRules.is_wild(card, _trump):
			plain.append(card)
	var links := (cards.size() - plain.size()) * WILD_LINKS
	for index in plain.size():
		for other in index:
			links += 2 * _link(plain[index], plain[other])
	return links


static func _link(first: int, second: int) -> int:
	var same_suit := CardCode.suit(first) == CardCode.suit(second)
	var gap := FrenchDeck.cyclic_gap(first, second)
	if gap == 0:
		return 1 if same_suit else 2
	return maxi(3 - gap, 0) if same_suit else 0


func _live_outs(cards: PackedInt32Array, current: int) -> int:
	var outs := 0
	for slot in TeleSolver.SLOTS:
		var copies := _known.unseen[slot]
		if copies == 0:
			continue
		var face := CardCode.make(slot % FrenchDeck.SUITS, slot / FrenchDeck.SUITS + 1)
		if not _is_related(face, cards):
			continue
		var more := cards.duplicate()
		more.append(face)
		if _solver.distance(more, _trump) < current:
			outs += copies
	return outs


func _is_related(face: int, cards: PackedInt32Array) -> bool:
	if TeleRules.is_wild(face, _trump):
		return true
	for card in cards:
		if not TeleRules.is_wild(card, _trump) and _link(card, face) > 0:
			return true
	return false
