class_name CariocaFacts
extends RefCounted

const SUITS := FrenchDeck.SUITS
const NEAR := 2
const STEPS: Array[int] = [-2, -1, 1, 2]
const RIVAL_FADE := 0.5

var view: Dictionary
var seat: int
var hand: PackedInt32Array
var melds: Array[Dictionary] = []
var contract: CariocaContracts
var laid: PackedInt32Array
var rivals: Array[int] = []


static func read(from: Dictionary) -> CariocaFacts:
	var facts := CariocaFacts.new()
	facts.view = from
	facts.seat = from["seat"]
	facts.hand = from["hand"]
	facts.melds.assign(from["melds"] as Array)
	facts.contract = CariocaContracts.of(from["round"] - 1)
	facts.laid = from["laid"]
	for step in range(1, from["players"] as int):
		facts.rivals.append((facts.seat + step) % (from["players"] as int))
	return facts


static func distinct(cards: PackedInt32Array) -> PackedInt32Array:
	var seen := {}
	var kept := PackedInt32Array()
	for card in cards:
		var face := CariocaRules.face(card)
		if not seen.has(face):
			seen[face] = true
			kept.append(card)
	return kept


func has_laid() -> bool:
	return laid[seat] == 1


func live_counts() -> PackedByteArray:
	var live := PackedByteArray()
	live.resize(SUITS * FrenchDeck.PER_SUIT)
	live.fill(CariocaDistance.COPIES)
	var discards: PackedInt32Array = view["discards"]
	var seen := hand + discards.slice(0, -1)
	for meld in melds:
		seen.append_array(meld["cards"] as PackedInt32Array)
	for card in seen:
		if not FrenchDeck.is_joker(card):
			var slot := (CardCode.rank(card) - 1) * SUITS + CardCode.suit(card)
			live[slot] = maxi(live[slot] - 1, 0)
	return live


func is_close(first: int, second: int) -> bool:
	if CardCode.suit(first) != CardCode.suit(second) and not contract.mixed:
		return false
	var gap := FrenchDeck.cyclic_gap(first, second)
	return gap != 0 and gap <= NEAR


func interest(rival: int, card: int) -> int:
	if FrenchDeck.is_joker(card):
		return 2
	if laid[rival] == 1:
		return 2 if CariocaMelds.accepts(melds, card) else 0
	var total := 0
	for taken in view["pickups"][rival] as PackedInt32Array:
		if FrenchDeck.is_joker(taken):
			continue
		total += int(CardCode.rank(taken) == CardCode.rank(card)) + int(is_close(taken, card))
	return total


func risk(card: int, watched: int) -> float:
	var total := 0.0
	for index in mini(watched, rivals.size()):
		total += interest(rivals[index], card) * pow(RIVAL_FADE, index)
	return total


func danger() -> float:
	var worst := 0.0
	for rival in rivals:
		if laid[rival] == 1:
			worst = maxf(worst, 1.0 / maxi(1, view["hand_counts"][rival] - 1))
	return worst


func connections(card: int) -> int:
	if FrenchDeck.is_joker(card) or has_laid():
		return 0
	var total := 0
	for held in hand:
		if held != card and not FrenchDeck.is_joker(held):
			total += int(CardCode.rank(held) == CardCode.rank(card)) + int(is_close(held, card))
	return total


func outs(meter: CariocaDistance, cards: PackedInt32Array, live: PackedByteArray) -> int:
	var base := meter.of(cards)
	var total := 0
	for card: int in _neighbours(cards):
		var copies := live[(CardCode.rank(card) - 1) * SUITS + CardCode.suit(card)]
		if copies > 0 and meter.of(cards + PackedInt32Array([card])) < base:
			total += copies
	return total


func _neighbours(cards: PackedInt32Array) -> Array:
	var found := {}
	for card in cards:
		if FrenchDeck.is_joker(card):
			continue
		var rank := CardCode.rank(card)
		var suit := CardCode.suit(card)
		for other in SUITS:
			if other != suit:
				found[CardCode.make(other, rank)] = true
			if other == suit or contract.mixed:
				for step in STEPS:
					found[CardCode.make(other, CariocaRules.cyclic(rank + step))] = true
	return found.keys()
