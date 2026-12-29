class_name BriscaSearch
extends SearchJob

const WIN_BONUS := 20.0
const CHECK_EVERY := 255

var counting: bool
var exact_cards: int
var _known: BriscaKnowledge
var _trump: int
var _players: int
var _seat: int
var _base_points: PackedInt32Array
var _base_current: PackedInt32Array
var _world: Array[PackedInt32Array] = []
var _rng: Rng
var _hands: Array[PackedInt32Array] = []
var _points := PackedInt32Array()
var _nodes := 0
var _stopped := false
var _bounded := false


static func create(
	view: Dictionary,
	legal: Array[Dictionary],
	job_seed: int,
	deals: int,
	is_counting: bool,
	exact: int
) -> BriscaSearch:
	var job := BriscaSearch.new()
	job.actions = with_golpe(legal)
	job.rounds = deals
	job.seed_value = job_seed
	job.counting = is_counting
	job.exact_cards = exact
	job._known = BriscaKnowledge.from_view(view, is_counting)
	job._trump = job._known.trump
	job._players = job._known.players
	job._seat = job._known.seat
	job._base_points = (view["score"] as Dictionary)["points"]
	job._base_current = BriscaRules.to_indexes(view["current"] as PackedInt32Array)
	return job


static func with_golpe(legal: Array[Dictionary]) -> Array[Dictionary]:
	var golpes := PackedInt32Array()
	for action in legal:
		if action["golpe"]:
			golpes.append(action["card"] as int)
	return legal.filter(
		func(action: Dictionary) -> bool: return action["golpe"] or not golpes.has(action["card"])
	)


func fork() -> SearchJob:
	var other := BriscaSearch.new()
	other.actions = actions.duplicate(true)
	other.rounds = rounds
	other.seed_value = seed_value
	other.deadline_usec = deadline_usec
	other.totals.resize(actions.size())
	other.counting = counting
	other.exact_cards = exact_cards
	other._known = _known
	other._trump = _trump
	other._players = _players
	other._seat = _seat
	other._base_points = _base_points.duplicate()
	other._base_current = _base_current.duplicate()
	return other


func begin_round(rng: Rng) -> void:
	_rng = rng
	_world = _known.deal(rng)


func evaluate(option: int, must_finish: bool) -> float:
	_hands.clear()
	for hand in _world:
		_hands.append(hand.duplicate())
	_points = _base_points.duplicate()
	var current := _base_current.duplicate()
	var index := BriscaRules.to_index(actions[option]["card"] as int)
	var turn := _play(index, _seat, current)
	var left := 0
	for hand in _hands:
		left += hand.size()
	var result := PackedInt32Array()
	if left > 0 and left <= exact_cards:
		_nodes = 0
		_stopped = false
		_bounded = deadline_usec > 0
		result = _solve(turn, current)
		if _stopped:
			if not must_finish:
				return NAN
			return _outcome(_restart(option))
	else:
		result = _rollout(turn, current, left)
	return _outcome(result)


func _restart(option: int) -> PackedInt32Array:
	_hands.clear()
	for hand in _world:
		_hands.append(hand.duplicate())
	_points = _base_points.duplicate()
	var current := _base_current.duplicate()
	var turn := _play(BriscaRules.to_index(actions[option]["card"] as int), _seat, current)
	var left := 0
	for hand in _hands:
		left += hand.size()
	return _rollout(turn, current, left)


func _play(index: int, turn: int, current: PackedInt32Array) -> int:
	if BriscaRules.can_golpe(_hands[turn], index):
		_points[turn] += BriscaRules.canto(index, _trump)
	_hands[turn].remove_at(_hands[turn].find(index))
	current.append(index)
	if current.size() < _players:
		return (turn + 1) % _players
	var winner := (turn + 1 + BriscaRules.best_of(current, _trump)) % _players
	_points[winner] += BriscaPolicy.table_points(current)
	if _hands[winner].is_empty():
		_points[winner] += BriscaRules.LAST_TRICK
	current.clear()
	return winner


func _rollout(turn: int, current: PackedInt32Array, left: int) -> PackedInt32Array:
	for played in left:
		var cards := BriscaRules.playable(_hands[turn], current, _trump)
		var index := cards[0]
		if cards.size() > 1:
			if counting:
				index = BriscaPolicy.counting(cards, current, _trump, _hands, turn, _rng)
			else:
				index = BriscaPolicy.easy(cards, current, _trump, _players, _rng)
		turn = _play(index, turn, current)
	return _points


func _solve(turn: int, current: PackedInt32Array) -> PackedInt32Array:
	if current.size() == _players:
		var winner := (turn + BriscaRules.best_of(current, _trump)) % _players
		var over := _hands[winner].is_empty()
		var gained := BriscaPolicy.table_points(current)
		if over:
			gained += BriscaRules.LAST_TRICK
		_points[winner] += gained
		var result := _points.duplicate() if over else _solve(winner, PackedInt32Array())
		_points[winner] -= gained
		return result
	_nodes += 1
	if _bounded and _nodes & CHECK_EVERY == 0 and late():
		_stopped = true
	var best := PackedInt32Array()
	var top := -INF
	for index in BriscaRules.playable(_hands[turn], current, _trump).duplicate():
		var extra := 0
		if BriscaRules.can_golpe(_hands[turn], index):
			extra = BriscaRules.canto(index, _trump)
		var position := _hands[turn].find(index)
		_hands[turn].remove_at(position)
		_points[turn] += extra
		current.append(index)
		var result := _solve((turn + 1) % _players, current)
		current.remove_at(current.size() - 1)
		_points[turn] -= extra
		_hands[turn].insert(position, index)
		if _stopped:
			return _points
		var value := _utility(turn, result)
		if value > top:
			top = value
			best = result
	return best


func _outcome(points: PackedInt32Array) -> float:
	var margin := _utility(_seat, points)
	return margin + signf(margin) * WIN_BONUS


func _utility(seat: int, points: PackedInt32Array) -> float:
	var best := points[(seat + 1) % _players]
	var total := 0
	for other in _players:
		if other != seat:
			best = maxi(best, points[other])
			total += points[other]
	return points[seat] - (best + float(total) / (_players - 1)) / 2.0
