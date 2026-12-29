class_name TrebolDomino
extends RefCounted

const EMPTY := -1
const CENTER := 6
const LAST := 12
const REMOVED_POSITION := 1

var players: int
var low := PackedInt32Array([EMPTY, EMPTY, EMPTY, EMPTY])
var high := PackedInt32Array([EMPTY, EMPTY, EMPTY, EMPTY])


static func create(player_count: int) -> TrebolDomino:
	var board := TrebolDomino.new()
	board.players = player_count
	return board


static func from_ends(player_count: int, ends: Array) -> TrebolDomino:
	var board := create(player_count)
	board.low = (ends[0] as PackedInt32Array).duplicate()
	board.high = (ends[1] as PackedInt32Array).duplicate()
	return board


static func position_of(index: int) -> int:
	var power := index % FrenchDeck.PER_SUIT
	return 0 if power == LAST else power + 1


static func index_at(suit: int, position: int) -> int:
	return suit * FrenchDeck.PER_SUIT + (LAST if position == 0 else position - 1)


static func below(suit: int, position: int, player_count: int) -> int:
	var next := position - 1
	if player_count == 3 and suit == FrenchDeck.Suit.DIAMONDS and next == REMOVED_POSITION:
		next -= 1
	return next


func ends() -> Array[PackedInt32Array]:
	return [low, high]


func copy() -> TrebolDomino:
	return from_ends(players, ends())


func fits(index: int) -> bool:
	var suit := index / FrenchDeck.PER_SUIT
	var position := position_of(index)
	if low[suit] == EMPTY:
		return position == CENTER
	return position == below(suit, low[suit], players) or position == high[suit] + 1


func place(index: int) -> void:
	var suit := index / FrenchDeck.PER_SUIT
	var position := position_of(index)
	if low[suit] == EMPTY:
		low[suit] = position
		high[suit] = position
	else:
		low[suit] = mini(low[suit], position)
		high[suit] = maxi(high[suit], position)


func playable(hand: PackedInt32Array) -> PackedInt32Array:
	var cards := PackedInt32Array()
	for index in hand:
		if fits(index):
			cards.append(index)
	return cards
