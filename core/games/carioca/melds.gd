class_name CariocaMelds
extends RefCounted

const NONE := 0


static func trio_rank(cards: PackedInt32Array) -> int:
	var rank := NONE
	var jokers := 0
	for card in cards:
		if FrenchDeck.is_joker(card):
			jokers += 1
		elif rank == NONE:
			rank = CardCode.rank(card)
		elif CardCode.rank(card) != rank:
			return NONE
	return NONE if jokers > CariocaRules.TRIO_JOKERS else rank


static func run_start(cards: PackedInt32Array, mixed: bool) -> int:
	if cards.size() > FrenchDeck.PER_SUIT:
		return NONE
	var start := NONE
	var suit := FrenchDeck.JOKER
	var after_joker := false
	for index in cards.size():
		var card := cards[index]
		var joker := FrenchDeck.is_joker(card)
		if joker and after_joker:
			return NONE
		after_joker = joker
		if joker:
			continue
		var from := CariocaRules.cyclic(CardCode.rank(card) - index)
		if start == NONE:
			start = from
			suit = CardCode.suit(card)
		elif from != start or (not mixed and CardCode.suit(card) != suit):
			return NONE
	return start


static func start_of(kind: int, cards: PackedInt32Array, contract: CariocaContracts) -> int:
	if kind == CariocaRules.Kind.TRIO:
		return trio_rank(cards) if cards.size() == CariocaRules.TRIO else NONE
	return run_start(cards, contract.mixed) if cards.size() == contract.length else NONE


static func ends_of(meld: Dictionary) -> Array[int]:
	if meld["kind"] == CariocaRules.Kind.TRIO:
		return [CariocaRules.End.HIGH]
	return [CariocaRules.End.LOW, CariocaRules.End.HIGH]


static func extended(meld: Dictionary, card: int, end: int) -> Dictionary:
	var cards: PackedInt32Array = meld["cards"]
	var start: int = meld["start"]
	var low := end == CariocaRules.End.LOW
	var longer := PackedInt32Array([card]) + cards if low else cards + PackedInt32Array([card])
	var found := NONE
	if meld["kind"] == CariocaRules.Kind.TRIO:
		found = NONE if low else trio_rank(longer)
	else:
		start = CariocaRules.cyclic(start - 1) if low else start
		found = run_start(longer, meld["mixed"] as bool)
	if found != start:
		return {}
	var grown := meld.duplicate()
	grown["cards"] = longer
	grown["start"] = start
	return grown


static func add_options(hand: PackedInt32Array, melds: Array[Dictionary]) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for card in hand:
		for index in melds.size():
			for end in ends_of(melds[index]):
				if not extended(melds[index], card, end).is_empty():
					options.append({"card": card, "meld": index, "end": end})
	return options


static func accepts(melds: Array[Dictionary], card: int) -> bool:
	return not add_options([card], melds).is_empty()


static func is_contract(hand: PackedInt32Array, plans: Array, contract: CariocaContracts) -> bool:
	if plans.size() != contract.melds():
		return false
	var used := {}
	var ranks := {}
	var trios := 0
	for plan: Variant in plans:
		if not plan is Dictionary:
			return false
		var kind: Variant = (plan as Dictionary).get("kind")
		var cards: Variant = (plan as Dictionary).get("cards")
		if not kind is int or not CariocaRules.Kind.values().has(kind):
			return false
		if not cards is PackedInt32Array:
			return false
		for card in cards as PackedInt32Array:
			if used.has(card) or not hand.has(card):
				return false
			used[card] = true
		var start := start_of(kind as int, cards as PackedInt32Array, contract)
		if start == NONE:
			return false
		if kind == CariocaRules.Kind.TRIO:
			trios += 1
			ranks[start] = true
	return trios == contract.trios and ranks.size() == trios
