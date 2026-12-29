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
const ESCOBA: Array[Dictionary] = [
	{
		"tab": "RULES_BASE",
		"rules":
		[
			["RULE_ESCOBA_DECK", "1o 1c 1e 1b"],
			["RULE_ESCOBA_DEAL", "2c 6o 4b 12e"],
			["RULE_ESCOBA_VALUES", "10e =8 11c =9 12o =10"],
			["RULE_ESCOBA_TARGET", ""],
		]
	},
	{
		"tab": "RULES_TAKE",
		"rules":
		[
			["RULE_ESCOBA_CAPTURE", "7o + 5c 3b =15"],
			["RULE_ESCOBA_CHOOSE", "7o + 10e | 5c 3b"],
			["RULE_ESCOBA_DROP", ""],
			["RULE_ESCOBA_WRONG", ""],
			["RULE_ESCOBA_ESCOBA", "5o + 12e =15"],
			["RULE_ESCOBA_SOPLADA", "5o + 12e =15"],
			["RULE_ESCOBA_RETRY", ""],
			["RULE_ESCOBA_SOPLADA_POINTS", ""],
			["RULE_ESCOBA_LEFTOVER", ""],
		]
	},
	{
		"tab": "RULES_POINTS",
		"rules":
		[
			["RULE_ESCOBA_ESCOBAS", ""],
			["RULE_ESCOBA_CARDS", "7o"],
			["RULE_ESCOBA_PRIMERA", "7o 6c 1e 5b"],
			["RULE_ESCOBA_PRIMERA_REAL", "7o 7c 7e 7b"],
			["RULE_ESCOBA_REAL_HAND", "4o 5c 6b =15"],
			["RULE_ESCOBA_REAL_TABLE", "2c 3e 4b 6o =15"],
			["RULE_ESCOBA_REAL_OPTIONAL", ""],
			["RULE_ESCOBA_TIES", ""],
		]
	},
]
const BOOKS: Dictionary[StringName, Array] = {&"brisca": BRISCA, &"escoba": ESCOBA}
const WORDS: Dictionary[String, String] = {">": "RULE_THEN", "=": "RULE_WINS", "|": "RULE_OR"}
const SUITS := "oceb"


static func sections(game: StringName) -> Array:
	return BOOKS[game]


static func is_card(code: String) -> bool:
	return code.length() > 1 and code.right(1) in SUITS and code.left(-1).is_valid_int()


static func parse(code: String) -> int:
	return CardCode.make(SUITS.find(code.right(1)), int(code.left(-1)))
