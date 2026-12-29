class_name EscobaPlayout
extends RefCounted

const NOISE := 0.05
const MISS := 0.12
const REAL := 1000.0
const ESCOBA := 10.0
const CARD := 0.5
const ORO := 0.45
const SEVEN := 0.9
const SIX := 0.3
const VELO := 4.0
const EXPOSURE := 0.5
const SOPLADA_RISK := 3.0
const PER_SUIT := SpanishDeck.PER_SUIT

static var _worth := _card_worths()

var players: int
var dealer: int
var turn: int
var hands: Array[PackedInt32Array] = []
var deck := PackedInt32Array()
var deck_count := 0
var table := PackedInt32Array()
var fresh := PackedInt32Array()
var last_capturer := -1
var tallies: Array[Dictionary] = []
var over := false
var _out := PackedInt32Array()
var _out_total := 0
var _option_cards := PackedInt32Array()
var _option_takes: Array[PackedInt32Array] = []


static func from_view(view: Dictionary) -> EscobaPlayout:
	var playout := EscobaPlayout.new()
	playout.players = view["players"]
	playout.dealer = view["dealer"]
	playout.turn = view["turn"]
	playout.table = SpanishDeck.indexes_of(view["table"] as PackedInt32Array)
	playout.fresh = (view["fresh"] as PackedInt32Array).duplicate()
	playout.last_capturer = view["last_capturer"]
	playout.deck_count = view["deck_count"]
	var piles: Array[Dictionary] = []
	piles.assign(view["piles"] as Array)
	playout.tallies = EscobaScoring.tally_piles(piles, playout.players)
	var counts: PackedInt32Array = view["hand_counts"]
	for seat in playout.players:
		var hidden := PackedInt32Array()
		hidden.resize(counts[seat])
		hidden.fill(-1)
		playout.hands.append(hidden)
	playout.hands[view["seat"] as int] = SpanishDeck.indexes_of(view["hand"] as PackedInt32Array)
	var gone := playout.table.duplicate()
	for pile in piles:
		gone.append_array(SpanishDeck.indexes_of(pile["cards"] as PackedInt32Array))
	playout._out.resize(PER_SUIT)
	playout._out.fill(4)
	playout._out_total = SpanishDeck.SIZE - gone.size()
	for index in gone:
		playout._out[index % PER_SUIT] -= 1
	playout._option_cards = PackedInt32Array()
	for index in SpanishDeck.SIZE:
		if not gone.has(index) and not playout.hands[view["seat"] as int].has(index):
			playout.deck.append(index)
	return playout


func copy() -> EscobaPlayout:
	var other := EscobaPlayout.new()
	other.players = players
	other.dealer = dealer
	other.turn = turn
	for hand in hands:
		other.hands.append(hand.duplicate())
	other.deck = deck.duplicate()
	other.deck_count = deck_count
	other.table = table.duplicate()
	other.fresh = fresh.duplicate()
	other.last_capturer = last_capturer
	other.tallies = tallies.duplicate(true)
	other._out = _out.duplicate()
	other._out_total = _out_total
	return other


func sample(rng: Rng) -> EscobaPlayout:
	var world := copy()
	var hidden := rng.shuffle(deck)
	var next := 0
	for seat in players:
		if seat != turn:
			var count := world.hands[seat].size()
			world.hands[seat] = hidden.slice(next, next + count)
			next += count
	world.deck = hidden.slice(next)
	world.deck_count = world.deck.size()
	return world


func finish(rng: Rng) -> PackedInt32Array:
	while not over:
		apply(pick(rng))
	return EscobaScoring.score_tallies(tallies)["points"]


func list_options() -> void:
	_option_cards.clear()
	_option_takes.clear()
	var hand := hands[turn]
	if fresh[turn] == 1 and hand.size() == EscobaRules.HAND_SIZE:
		var sum := EscobaRules.HAND_SIZE
		for index in hand:
			sum += index % PER_SUIT
		if sum == EscobaRules.TARGET:
			_option_cards.append(-1)
			_option_takes.append(PackedInt32Array())
	var numbers := PackedInt32Array()
	for index in table:
		numbers.append(index % PER_SUIT + 1)
	for index in hand:
		_option_cards.append(index)
		_option_takes.append(PackedInt32Array())
		for take in EscobaRules.subsets(EscobaRules.TARGET - 1 - index % PER_SUIT, numbers):
			_option_cards.append(index)
			_option_takes.append(take)


func pick(rng: Rng) -> int:
	list_options()
	var count := _option_cards.size()
	var blind := PackedInt32Array()
	for option in count - 1:
		if (
			_option_takes[option].is_empty()
			and _option_cards[option] >= 0
			and _option_cards[option + 1] == _option_cards[option]
		):
			blind.append(option)
	if not blind.is_empty() and rng.next() < MISS:
		return blind[rng.below(blind.size())]
	var unseen := _out.duplicate()
	for index in hands[turn]:
		unseen[index % PER_SUIT] -= 1
	var unseen_total := _out_total - hands[turn].size()
	var holding := _next_rival_cards()
	var best := 0
	var top := -INF
	for option in count:
		var value := REAL
		if _option_cards[option] >= 0:
			value = _value(option, unseen, unseen_total, holding)
			if blind.has(option):
				value -= SOPLADA_RISK
		value += rng.next() * NOISE
		if value > top:
			top = value
			best = option
	return best


func apply(option: int) -> void:
	var seat := turn
	var card := _option_cards[option]
	var tally := tallies[EscobaRules.side_of(seat, players)]
	fresh[seat] = 0
	if card < 0:
		for index in hands[seat]:
			_leave(index)
			EscobaScoring.add_card(tally, index)
		tally["real_hand"] += 1
		hands[seat].clear()
		_advance(seat)
		return
	hands[seat].remove_at(hands[seat].find(card))
	_leave(card)
	var take := _option_takes[option]
	if take.is_empty():
		table.append(card)
		_advance(seat)
		return
	EscobaScoring.add_card(tally, card)
	for back in range(take.size() - 1, -1, -1):
		EscobaScoring.add_card(tally, table[take[back]])
		table.remove_at(take[back])
	if table.is_empty():
		tally["escobas"] += 1
	last_capturer = seat
	_advance(seat)


func _leave(index: int) -> void:
	_out[index % PER_SUIT] -= 1
	_out_total -= 1


func _advance(seat: int) -> void:
	for offset in range(1, players + 1):
		var candidate := (seat + offset) % players
		if not hands[candidate].is_empty():
			turn = candidate
			return
	if deck.is_empty():
		over = true
		if last_capturer >= 0:
			var tally := tallies[EscobaRules.side_of(last_capturer, players)]
			for index in table:
				EscobaScoring.add_card(tally, index)
		return
	for offset in players:
		var first := offset * EscobaRules.HAND_SIZE
		hands[(dealer + 1 + offset) % players] = deck.slice(first, first + EscobaRules.HAND_SIZE)
	deck = deck.slice(players * EscobaRules.HAND_SIZE)
	deck_count = deck.size()
	fresh.fill(1)
	turn = (dealer + 1) % players


func _next_rival_cards() -> int:
	for offset in range(1, players):
		var seat := (turn + offset) % players
		if hands[seat].is_empty():
			continue
		if EscobaRules.side_of(seat, players) == EscobaRules.side_of(turn, players):
			return 0
		return hands[seat].size()
	return EscobaRules.HAND_SIZE if deck_count > 0 else 0


func _value(option: int, unseen: PackedInt32Array, unseen_total: int, holding: int) -> float:
	var card := _option_cards[option]
	var take := _option_takes[option]
	var rest := table
	var value := 0.0
	if take.is_empty():
		rest = table.duplicate()
		rest.append(card)
		value = -_worth[card]
	else:
		value = _worth[card]
		rest = PackedInt32Array()
		for position in table.size():
			if take.has(position):
				value += _worth[table[position]]
			else:
				rest.append(table[position])
		if rest.is_empty():
			return value + ESCOBA
	if holding == 0:
		return value
	var sum := rest.size()
	for index in rest:
		sum += index % PER_SUIT
	var needed := EscobaRules.TARGET - sum
	if needed >= 1 and needed <= PER_SUIT and unseen_total > 0:
		var other := 1.0 - float(unseen[needed - 1]) / unseen_total
		value -= (1.0 - pow(other, holding)) * ESCOBA
	return value - _exposure(rest, unseen) * EXPOSURE


func _exposure(rest: PackedInt32Array, unseen: PackedInt32Array) -> float:
	var risk := 0.0
	for position in rest.size():
		var extra := _worth[rest[position]] - CARD
		if extra == 0.0:
			continue
		var needed := EscobaRules.TARGET - 2 - rest[position] % PER_SUIT
		if needed < PER_SUIT and unseen[needed] > 0:
			risk += extra
			continue
		for other in rest.size():
			var missing := needed - 1 - rest[other] % PER_SUIT
			if other != position and missing >= 0 and missing < PER_SUIT and unseen[missing] > 0:
				risk += extra
				break
	return risk


static func _card_worths() -> PackedFloat64Array:
	var worths := PackedFloat64Array()
	for index in SpanishDeck.SIZE:
		var rank := index % PER_SUIT + 1
		var is_oro := index < PER_SUIT
		var worth := CARD
		worth += ORO if is_oro else 0.0
		worth += SEVEN if rank == 7 else 0.0
		worth += SIX if rank == 6 else 0.0
		worth += VELO if is_oro and rank == 7 else 0.0
		worths.append(worth)
	return worths
