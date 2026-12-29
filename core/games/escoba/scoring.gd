class_name EscobaScoring
extends RefCounted

const PARTS: Array[String] = [
	"escobas", "real_hand", "real_table", "cards", "oros", "velo", "primera"
]
const PRIMERA: PackedInt32Array = [16, 12, 13, 14, 15, 18, 21, 10, 10, 10]
const REAL_HAND := 3
const REAL_TABLE := 4
const SEVEN := 7
const SUITS := 4


static func empty_pile() -> Dictionary:
	return {
		"cards": PackedInt32Array(),
		"escobas": PackedInt32Array(),
		"real_hand": [],
		"real_table": []
	}


static func empty_tally() -> Dictionary:
	var best := PackedInt32Array()
	best.resize(SUITS)
	return {
		"cards": 0,
		"oros": 0,
		"velo": false,
		"sevens": 0,
		"best": best,
		"escobas": 0,
		"real_hand": 0,
		"real_table": 0,
	}


static func add_card(tally: Dictionary, index: int) -> void:
	var suit := index / SpanishDeck.PER_SUIT
	var rank := index % SpanishDeck.PER_SUIT
	tally["cards"] += 1
	if suit == SpanishDeck.Suit.OROS:
		tally["oros"] += 1
	if rank == SEVEN - 1:
		tally["sevens"] += 1
		if suit == SpanishDeck.Suit.OROS:
			tally["velo"] = true
	tally["best"][suit] = maxi(tally["best"][suit] as int, PRIMERA[rank])


static func primera(tally: Dictionary) -> int:
	var total := 0
	for best: int in tally["best"]:
		if best == 0:
			return -1
		total += best
	return total


static func tally_piles(piles: Array[Dictionary], players: int) -> Array[Dictionary]:
	var tallies: Array[Dictionary] = []
	for side in EscobaRules.side_count(players):
		tallies.append(empty_tally())
	for seat in piles.size():
		var tally := tallies[EscobaRules.side_of(seat, players)]
		for card: int in piles[seat]["cards"]:
			add_card(tally, SpanishDeck.index_of(card))
		tally["escobas"] += (piles[seat]["escobas"] as PackedInt32Array).size()
		tally["real_hand"] += (piles[seat]["real_hand"] as Array).size()
		tally["real_table"] += (piles[seat]["real_table"] as Array).size()
	return tallies


static func score_tallies(tallies: Array[Dictionary]) -> Dictionary:
	var cards := PackedInt32Array()
	var oros := PackedInt32Array()
	var primeras := PackedInt32Array()
	var real := -1
	for side in tallies.size():
		cards.append(tallies[side]["cards"] as int)
		oros.append(tallies[side]["oros"] as int)
		primeras.append(primera(tallies[side]))
		if tallies[side]["sevens"] == SUITS:
			real = side
	var most_cards := _only_best(cards)
	var most_oros := _only_best(oros)
	var best_primera := _only_best(primeras)
	var breakdown: Array[Dictionary] = []
	var points := PackedInt32Array()
	for side in tallies.size():
		var tally := tallies[side]
		var primera_points := int(best_primera == side) if real < 0 else 2 * int(real == side)
		var parts := {
			"escobas": tally["escobas"],
			"real_hand": tally["real_hand"] * REAL_HAND,
			"real_table": tally["real_table"] * REAL_TABLE,
			"cards": int(most_cards == side),
			"oros": int(most_oros == side),
			"velo": int(tally["velo"] as bool),
			"primera": primera_points,
		}
		breakdown.append(parts)
		points.append(total_of(parts))
	return {"points": points, "breakdown": breakdown}


static func total_of(parts: Dictionary) -> int:
	var total := 0
	for part: String in parts:
		total += parts[part]
	return total


static func totals(results: Array[Dictionary], players: int) -> PackedInt32Array:
	var total := PackedInt32Array()
	total.resize(EscobaRules.side_count(players))
	for result in results:
		for side in total.size():
			total[side] += result["points"][side]
	return total


static func leaders(total: PackedInt32Array) -> PackedInt32Array:
	var best := Array(total).max() as int
	var found := PackedInt32Array()
	for side in total.size():
		if total[side] == best:
			found.append(side)
	return found


static func match_score(results: Array[Dictionary], players: int) -> Dictionary:
	var total := totals(results, players)
	var best := leaders(total)
	var points := PackedInt32Array()
	var teams := PackedInt32Array()
	var winners := PackedInt32Array()
	var breakdown: Array[Dictionary] = []
	for seat in players:
		var side := EscobaRules.side_of(seat, players)
		teams.append(side)
		points.append(total[side])
		if best.has(side):
			winners.append(seat)
		var parts := {}
		for part in PARTS:
			parts[part] = 0
			for result in results:
				parts[part] += result["breakdown"][side][part]
		breakdown.append(parts)
	return {
		"points": points,
		"teams": teams,
		"winners": winners,
		"breakdown": breakdown,
		"tiebreak": false,
	}


static func _only_best(values: PackedInt32Array) -> int:
	var best := -1
	var owner := -1
	for side in values.size():
		if values[side] > best:
			best = values[side]
			owner = side
		elif values[side] == best:
			owner = -1
	return owner
