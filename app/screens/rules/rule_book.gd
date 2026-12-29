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
const TREBOL: Array[Dictionary] = [
	{
		"tab": "RULES_BASE",
		"rules":
		[
			["RULE_TREBOL_DECK", "AT AD AH AP"],
			["RULE_TREBOL_TRICKS", "2D"],
			["RULE_TREBOL_SIX", ""],
			["RULE_TREBOL_DEALER", ""],
			["RULE_TREBOL_DEAL", ""],
			["RULE_TREBOL_LEADER", ""],
			["RULE_TREBOL_HARD", ""],
		]
	},
	{
		"tab": "RULES_TRICKS",
		"rules":
		[
			["RULE_TREBOL_FOLLOW", "8D > QD"],
			["RULE_TREBOL_WINNER", "8D AD KD = AD"],
			["RULE_TREBOL_NO_TRUMP", "4D AP 6D = 6D"],
			["RULE_TREBOL_LEAD", ""],
			["RULE_TREBOL_LAST", ""],
		]
	},
	{
		"tab": "RULES_GAMES",
		"rules":
		[
			["RULE_TREBOL_GAME_1", "7T"],
			["RULE_TREBOL_GAME_2", "2H 9H AH"],
			["RULE_TREBOL_GAME_3", "QT QD QH QP"],
			["RULE_TREBOL_GAME_4", ""],
			["RULE_TREBOL_GAME_5", ""],
			["RULE_TREBOL_GAME_6", "6T 7T 8T"],
			["RULE_TREBOL_ACE_OF_DIAMONDS", "AD 3D"],
			["RULE_TREBOL_PASS", ""],
			["RULE_TREBOL_DOMINO_END", ""],
		]
	},
]
const TELE: Array[Dictionary] = [
	{
		"tab": "RULES_BASE",
		"rules":
		[
			["RULE_TELE_DECK", ""],
			["RULE_TELE_TRUMP", "3P"],
			["RULE_TELE_MIRROR", "3P 3P"],
			["RULE_TELE_WILDS", "4P 4P 4T 4T"],
			["RULE_TELE_DEALER", ""],
		]
	},
	{
		"tab": "RULES_SETS",
		"rules":
		[
			["RULE_TELE_TRIOS", "7H 7H 7T"],
			["RULE_TELE_RUNS", "QH KH AH 2H 3H"],
			["RULE_TELE_FILL", "9T 4P JT"],
		]
	},
	{
		"tab": "RULES_TURN",
		"rules":
		[
			["RULE_TELE_DRAW", ""],
			["RULE_TELE_FIRST", ""],
			["RULE_TELE_OUT", ""],
			["RULE_TELE_LEAVE", "3P 3P"],
			["RULE_TELE_RESHUFFLE", ""],
		]
	},
	{
		"tab": "RULES_POINTS",
		"rules":
		[
			["RULE_TELE_POINTS_OUT", ""],
			["RULE_TELE_POINTS_CARDS", "3P 4T 4P"],
			["RULE_TELE_POINTS_SETS", "4D 5D 6D 7D 8D 9D =+2"],
			["RULE_TELE_GOAL", ""],
			["RULE_TELE_TIE", ""],
		]
	},
]
const CARIOCA: Array[Dictionary] = [
	{
		"tab": "RULES_BASE",
		"rules":
		[
			["RULE_CARIOCA_DECK", "AT AD AH AP JK"],
			["RULE_CARIOCA_ROUNDS", ""],
			["RULE_CARIOCA_GOAL", ""],
			["RULE_CARIOCA_TRIO", "5T 5H 5P"],
			["RULE_CARIOCA_RUN", "8P 9P 10P JP"],
			["RULE_CARIOCA_ACE", "QH KH AH 2H 3H"],
			["RULE_CARIOCA_JOKER", "4H JK 6H 7H"],
		]
	},
	{
		"tab": "RULES_ROUNDS",
		"rules":
		[
			["RULE_CARIOCA_ROUND_1", "7H 7P 7T + KD KT KH"],
			["RULE_CARIOCA_ROUND_2", "9H 9P 9T + 3D 4D 5D 6D"],
			["RULE_CARIOCA_ROUND_3", "2T 3T 4T 5T + 8H 9H 10H JH"],
			["RULE_CARIOCA_ROUND_4", "4P 4H 4D + 8T 8D 8P + QH QP QT"],
			["RULE_CARIOCA_ROUND_5", "5H 5T 5P + 10D 10P 10H + 6P 7P 8P 9P"],
			["RULE_CARIOCA_ROUND_6", "AD AP AH + 3H 4H 5H 6H + 9T 10T JT QT"],
			["RULE_CARIOCA_ROUND_7", "AT 2T 3T 4T + 5D 6D 7D 8D + 10P JP QP KP"],
			["RULE_CARIOCA_ROUND_8", "3T 4T 5T 6T 7T 8T + 8D 9D 10D JD QD KD"],
			["RULE_CARIOCA_ROUND_9", "AP 2H 3D 4T 5P 6H JK 8T 9P 10H JD QT KP"],
			["RULE_CARIOCA_ROUND_10", "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH KH"],
		]
	},
	{
		"tab": "RULES_TURN",
		"rules":
		[
			["RULE_CARIOCA_DRAW", ""],
			["RULE_CARIOCA_FIRST", ""],
			["RULE_CARIOCA_LAY", "6T 6D 6H + 2P 3P 4P 5P"],
			["RULE_CARIOCA_ADD", "6T 6D 6H 6P"],
			["RULE_CARIOCA_ENDS", "JK 9D 10D JD QD"],
			["RULE_CARIOCA_DISCARD", ""],
			["RULE_CARIOCA_CLOSE", ""],
			["RULE_CARIOCA_RESHUFFLE", ""],
		]
	},
	{
		"tab": "RULES_POINTS",
		"rules":
		[
			["RULE_CARIOCA_POINTS", ""],
			["RULE_CARIOCA_VALUES", "7D =7 KH =10 AP =20 JK =30"],
			["RULE_CARIOCA_TIE", ""],
		]
	},
]
const ONE: Array[Dictionary] = [
	{
		"tab": "RULES_BASE",
		"rules":
		[
			["RULE_ONE_DECK", "R7 Y4 G9 B2 W W4"],
			["RULE_ONE_DEAL", ""],
			["RULE_ONE_START", "W4"],
			["RULE_ONE_RESHUFFLE", ""],
		]
	},
	{
		"tab": "RULES_TURN",
		"rules":
		[
			["RULE_ONE_MATCH", "R7 > R2 | B7 | W"],
			["RULE_ONE_DRAW", ""],
			["RULE_ONE_CALL", ""],
			["RULE_ONE_CATCH", ""],
		]
	},
	{
		"tab": "RULES_CARDS",
		"rules":
		[
			["RULE_ONE_SKIP", "RS"],
			["RULE_ONE_REVERSE", "BR"],
			["RULE_ONE_TWO", "G+"],
			["RULE_ONE_WILD", "W W4"],
			["RULE_ONE_FIRST", "BS YR W"],
		]
	},
	{
		"tab": "RULES_POINTS",
		"rules":
		[
			["RULE_ONE_POINTS", "R7 =7 BS =20 W4 =50"],
			["RULE_ONE_GOAL", ""],
			["RULE_ONE_HOUSE", "R+ B+ W4"],
			["RULE_ONE_BLOCKED", ""],
		]
	},
]
const BOOKS: Dictionary[StringName, Array] = {
	&"brisca": BRISCA,
	&"escoba": ESCOBA,
	&"trebol": TREBOL,
	&"tele": TELE,
	&"carioca": CARIOCA,
	&"one": ONE,
}
const WORDS: Dictionary[String, String] = {">": "RULE_THEN", "=": "RULE_WINS", "|": "RULE_OR"}
const SUITS := "oceb"
const FRENCH_SUITS := "TDHP"
const JOKER := "JK"
const ONE_HUES := "RYGB"
const ONE_WILDS := {"W": OneDeck.WILD, "W4": OneDeck.DRAW_FOUR}
const ONE_ACTIONS := {"S": OneDeck.SKIP, "R": OneDeck.REVERSE, "+": OneDeck.DRAW_TWO}
const LETTERS := {"A": 1, "J": 11, "Q": 12, "K": 13}


static func sections(game: StringName) -> Array:
	return BOOKS[game]


static func are_sets(game: StringName) -> bool:
	return game == &"carioca"


static func is_card(code: String) -> bool:
	if code == JOKER or _is_one(code):
		return true
	var rank := code.left(-1)
	if code.right(1) in FRENCH_SUITS:
		return rank.is_valid_int() or LETTERS.has(rank)
	return code.right(1) in SUITS and rank.is_valid_int()


static func parse(code: String) -> int:
	if _is_one(code):
		return _parse_one(code)
	if code == JOKER:
		return CardCode.make(FrenchDeck.JOKER, 0)
	var rank := code.left(-1)
	if code.right(1) in FRENCH_SUITS:
		var number: int = LETTERS.get(rank, int(rank))
		return CardCode.make(FRENCH_SUITS.find(code.right(1)), number)
	return CardCode.make(SUITS.find(code.right(1)), int(rank))


static func _is_one(code: String) -> bool:
	if ONE_WILDS.has(code):
		return true
	var face := code.substr(1)
	return code.left(1) in ONE_HUES and (ONE_ACTIONS.has(face) or face.is_valid_int())


static func _parse_one(code: String) -> int:
	if ONE_WILDS.has(code):
		return CardCode.make(OneDeck.WILD_SUIT, ONE_WILDS[code] as int)
	var face := code.substr(1)
	var rank: int = ONE_ACTIONS.get(face, int(face))
	return CardCode.make(ONE_HUES.find(code.left(1)), rank)
