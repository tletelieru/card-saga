class_name RuleBook
extends RefCounted

const BRISCA: Array[Dictionary] = [
	{
		"tab": "RULES_BASE",
		"rules":
		[
			["RULE_BRISCA_DECK", "1o 1c 1e 1b"],
			["RULE_BRISCA_SEATS", ""],
			["RULE_BRISCA_REMOVED", "2b"],
			["RULE_BRISCA_DEAL", ""],
			["RULE_BRISCA_TRUMP", "7e"],
			["RULE_BRISCA_TURNS", ""],
		]
	},
	{
		"tab": "RULES_TRICKS",
		"rules":
		[
			["RULE_BRISCA_LEAD", ""],
			["RULE_BRISCA_FOLLOW", "11o > 4o"],
			["RULE_BRISCA_BEAT", "11o > 3o"],
			["RULE_BRISCA_CUT", "11o > 2e"],
			["RULE_BRISCA_OVERCUT", "11o 2e > 5e"],
			["RULE_BRISCA_FREE", ""],
			["RULE_BRISCA_WINNER", "1o 3o 2e = 2e"],
			["RULE_BRISCA_ORDER", "1c 3c 12c 11c 10c 7c"],
		]
	},
	{
		"tab": "RULES_POINTS",
		"rules":
		[
			["RULE_BRISCA_POINTS", "1o 3o"],
			["RULE_BRISCA_LAST", ""],
			["RULE_BRISCA_CANTO", "12c 11c"],
			["RULE_BRISCA_TIE", "1b 12b 11b 10b"],
		]
	},
]
const BOOKS: Dictionary[StringName, Array] = {&"brisca": BRISCA}
const SUITS := "oceb"


static func sections(game: StringName) -> Array:
	return BOOKS[game]


static func parse(code: String) -> int:
	return CardCode.make(SUITS.find(code.right(1)), int(code.left(-1)))
