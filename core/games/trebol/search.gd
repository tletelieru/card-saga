class_name TrebolSearch
extends SearchJob

const DEALS := 40
const NOBODY := -1
const VALUABLE := 50
const SAVEABLE := 3
const ALLY := 0.4

var _known: TrebolKnowledge
var _contract: int
var _players: int
var _seat: int
var _target: int
var _totals: PackedInt32Array
var _taken: PackedInt32Array
var _base_current: PackedInt32Array
var _base_board: TrebolDomino
var _world: Array[PackedInt32Array] = []
var _rng: Rng
var _hands: Array[PackedInt32Array] = []


static func create(
	view: Dictionary, legal: Array[Dictionary], job_seed: int, target: int
) -> TrebolSearch:
	var job := TrebolSearch.new()
	job.rounds = DEALS
	job.seed_value = job_seed
	job._contract = view["round"] - 1
	job._players = view["players"]
	job._seat = view["seat"]
	job._target = target
	job._base_current = FrenchDeck.indexes_of(view["current"] as PackedInt32Array)
	job.actions = job._keep_valuable(view, legal)
	if job.actions.size() == 1:
		return job
	job._known = TrebolKnowledge.from_view(view)
	job._totals = view["score"]["points"]
	job._taken = view["live"]
	job._base_board = TrebolDomino.from_ends(job._players, view["board"] as Array)
	return job


func fork() -> SearchJob:
	var other := TrebolSearch.new()
	other.actions = actions.duplicate(true)
	other.rounds = rounds
	other.seed_value = seed_value
	other.deadline_usec = deadline_usec
	other.totals.resize(actions.size())
	other._known = _known
	other._contract = _contract
	other._players = _players
	other._seat = _seat
	other._target = _target
	other._totals = _totals.duplicate()
	other._taken = _taken.duplicate()
	other._base_current = _base_current.duplicate()
	other._base_board = _base_board.copy()
	return other


func begin_round(rng: Rng) -> void:
	_rng = rng
	_world = _known.deal(rng)


func evaluate(option: int, _must_finish: bool) -> float:
	_hands.clear()
	for hand in _world:
		_hands.append(hand.duplicate())
	var card: int = actions[option].get("card", TrebolState.PASS)
	var index := card if card == TrebolState.PASS else FrenchDeck.index_of(card)
	if _contract == TrebolRules.DOMINO:
		return _utility(_domino(index))
	return _utility(_tricks(index))


func _tricks(first: int) -> PackedInt32Array:
	var points := _taken.duplicate()
	var current := _base_current.duplicate()
	var left := PackedInt32Array([0, 0, 0, 0])
	for hand in _hands:
		var held := TrebolPolicy.masks(hand)
		for suit in FrenchDeck.SUITS:
			left[suit] |= held[suit]
	var hidden := PackedInt32Array([0, 0, 0, 0])
	var sign := TrebolRules.SIGNS[_contract]
	var turn := _seat
	var index := first
	while true:
		_hands[turn].remove_at(_hands[turn].find(index))
		left[index / FrenchDeck.PER_SUIT] &= ~(1 << index % FrenchDeck.PER_SUIT)
		current.append(index)
		turn = (turn + 1) % _players
		if current.size() == _players:
			turn = (turn + TrebolRules.best_of(current)) % _players
			var gained := TrebolRules.TRICK
			for card in current:
				gained += TrebolRules.card_points(card, _contract)
			current.clear()
			if _hands[turn].is_empty():
				points[turn] += (gained + TrebolRules.LAST_TRICK) * sign
				return points
			points[turn] += gained * sign
		var held := TrebolPolicy.masks(_hands[turn])
		for suit in FrenchDeck.SUITS:
			hidden[suit] = left[suit] & ~held[suit]
		index = TrebolPolicy.trick(
			TrebolRules.playable(_hands[turn], current), hidden, current, _contract, _players, _rng
		)
	return points


func _domino(first: int) -> PackedInt32Array:
	var board := _base_board.copy()
	var turn := _seat
	var index := first
	while true:
		if index != TrebolState.PASS:
			board.place(index)
			_hands[turn].remove_at(_hands[turn].find(index))
			if _hands[turn].is_empty():
				break
		turn = (turn + 1) % _players
		var options := board.playable(_hands[turn])
		index = TrebolState.PASS
		if not options.is_empty():
			index = TrebolPolicy.domino(options, _hands[turn], _players, _rng)
	var left := PackedInt32Array()
	for hand in _hands:
		left.append(hand.size())
	return TrebolScoring.domino_points(left)


func _utility(gained: PackedInt32Array) -> float:
	var mine := gained[_seat] + _totals[_seat]
	var best := -INF
	var sum := 0
	for other in _players:
		if other == _seat or other == _target:
			continue
		sum += gained[other] + _totals[other]
		best = maxf(best, gained[other] + _totals[other])
	if _target != NOBODY:
		return mine + sum * ALLY - (gained[_target] + _totals[_target])
	return mine - (best + float(sum) / (_players - 1)) / 2.0


func _keep_valuable(view: Dictionary, legal: Array[Dictionary]) -> Array[Dictionary]:
	if _contract == TrebolRules.DOMINO or TrebolRules.SIGNS[_contract] < 0:
		return legal
	var hidden := TrebolPolicy.masks(TrebolKnowledge.unseen(view))
	var leader: int = view["leader"]
	var kept := legal.filter(
		func(action: Dictionary) -> bool:
			var index := FrenchDeck.index_of(action["card"] as int)
			return (
				TrebolRules.card_points(index, _contract) < VALUABLE
				or not _gives_away(index, hidden)
				or _can_pass_to_ally(index, hidden, leader)
			)
	)
	return legal if kept.is_empty() else kept


func _gives_away(index: int, hidden: PackedInt32Array) -> bool:
	var master := TrebolPolicy.above(index, hidden) == 0
	if _base_current.is_empty():
		return not master
	if index / FrenchDeck.PER_SUIT != _base_current[0] / FrenchDeck.PER_SUIT:
		return true
	if index < _base_current[TrebolRules.best_of(_base_current)]:
		return true
	return not master and _base_current.size() < _players - 1


func _can_pass_to_ally(index: int, hidden: PackedInt32Array, leader: int) -> bool:
	if _target == NOBODY or _base_current.is_empty():
		return false
	if (leader + TrebolRules.best_of(_base_current)) % _players == _target:
		return false
	return TrebolPolicy.above(index, hidden) >= SAVEABLE
