class_name CariocaContracts
extends RefCounted

const REAL := 13
const LIST: Array[Array] = [
	[2, 0, 4, false],
	[1, 1, 4, false],
	[0, 2, 4, false],
	[3, 0, 4, false],
	[2, 1, 4, false],
	[1, 2, 4, false],
	[0, 3, 4, false],
	[0, 2, 6, false],
	[0, 1, REAL, true],
	[0, 1, REAL, false],
]

var trios: int
var runs: int
var length: int
var mixed: bool


static func count() -> int:
	return LIST.size()


static func of(round_index: int) -> CariocaContracts:
	var row := LIST[round_index]
	var contract := CariocaContracts.new()
	contract.trios = row[0]
	contract.runs = row[1]
	contract.length = row[2]
	contract.mixed = row[3]
	return contract


func melds() -> int:
	return trios + runs


func cards() -> int:
	return trios * CariocaRules.TRIO + runs * length
