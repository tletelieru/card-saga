class_name TrebolKnowledge
extends RefCounted

const DEAL_ATTEMPTS := 30

var players: int
var seat: int
var hand: PackedInt32Array
var hidden := PackedInt32Array()
var owners: Array[PackedInt32Array] = []
var needs := PackedInt32Array()


static func from_view(view: Dictionary) -> TrebolKnowledge:
	var known := TrebolKnowledge.new()
	known.players = view["players"]
	known.seat = view["seat"]
	known.hand = FrenchDeck.indexes_of(view["hand"] as PackedInt32Array)
	known.hidden = unseen(view)
	known.needs = (view["hand_counts"] as PackedInt32Array).duplicate()
	known.needs[known.seat] = 0
	var excluded := _excluded(view)
	for index in known.hidden:
		var able := PackedInt32Array()
		for other in known.players:
			if known.needs[other] > 0 and not excluded[other].has(index):
				able.append(other)
		known.owners.append(able)
	known._propagate()
	return known


static func unseen(view: Dictionary) -> PackedInt32Array:
	var seen := {}
	for index in FrenchDeck.indexes_of(view["hand"] as PackedInt32Array):
		seen[index] = true
	for group in _groups(view):
		for index in FrenchDeck.indexes_of(group["cards"] as PackedInt32Array):
			seen[index] = true
	for move: Dictionary in view["moves"]:
		if move["card"] != TrebolState.PASS:
			seen[FrenchDeck.index_of(move["card"] as int)] = true
	var cards := PackedInt32Array()
	for index in TrebolRules.deck(view["players"] as int):
		if not seen.has(index):
			cards.append(index)
	return cards


func deal(rng: Rng) -> Array[PackedInt32Array]:
	for attempt in DEAL_ATTEMPTS:
		var hands := _try_deal(rng)
		if not hands.is_empty():
			return hands
	var order := rng.shuffle(PackedInt32Array(range(hidden.size())))
	var hands: Array[PackedInt32Array] = []
	var next := 0
	for need in needs:
		var cards := PackedInt32Array()
		for taken in need:
			cards.append(hidden[order[next]])
			next += 1
		hands.append(cards)
	hands[seat] = hand.duplicate()
	return hands


static func _groups(view: Dictionary) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	groups.assign(view["tricks"] as Array)
	groups.append({"leader": view["leader"], "cards": view["current"]})
	return groups


static func _excluded(view: Dictionary) -> Array[Dictionary]:
	var player_count: int = view["players"]
	var excluded: Array[Dictionary] = []
	for other in player_count:
		excluded.append({})
	for group in _groups(view):
		var cards := FrenchDeck.indexes_of(group["cards"] as PackedInt32Array)
		for position in range(1, cards.size()):
			var lead := cards[0] / FrenchDeck.PER_SUIT
			if cards[position] / FrenchDeck.PER_SUIT == lead:
				continue
			var other: int = (group["leader"] + position) % player_count
			for power in FrenchDeck.PER_SUIT:
				excluded[other][lead * FrenchDeck.PER_SUIT + power] = true
	var board := TrebolDomino.create(player_count)
	for move: Dictionary in view["moves"]:
		if move["card"] != TrebolState.PASS:
			board.place(FrenchDeck.index_of(move["card"] as int))
			continue
		for index in FrenchDeck.SIZE:
			if board.fits(index):
				excluded[move["seat"]][index] = true
	return excluded


func _propagate() -> void:
	var changed := true
	while changed:
		changed = false
		for other in players:
			var possible := PackedInt32Array()
			var certain := 0
			for index in owners.size():
				if owners[index].has(other):
					possible.append(index)
					certain += int(owners[index].size() == 1)
			if certain == needs[other]:
				for index in possible:
					if owners[index].size() > 1:
						owners[index].remove_at(owners[index].find(other))
						changed = true
			if possible.size() == needs[other]:
				for index in possible:
					if owners[index].size() > 1:
						owners[index] = PackedInt32Array([other])
						changed = true


func _try_deal(rng: Rng) -> Array[PackedInt32Array]:
	var left := needs.duplicate()
	var hands: Array[PackedInt32Array] = []
	for need in needs:
		hands.append(PackedInt32Array())
	var order := rng.shuffle(PackedInt32Array(range(hidden.size())))
	for width in players:
		for index in order:
			if owners[index].size() != width:
				continue
			var options := PackedInt32Array()
			for other in owners[index]:
				if left[other] > 0:
					options.append(other)
			if options.is_empty():
				return []
			var chosen := options[rng.below(options.size())]
			hands[chosen].append(hidden[index])
			left[chosen] -= 1
	hands[seat] = hand.duplicate()
	return hands
