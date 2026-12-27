class_name Gen5AvenueTalk
extends RefCounted
## What the people of [Gen5Avenue] say (`JoinAvenueSystem_GetScriptValue`) and what their sentences name (`JoinAvenueSystem_SetScriptWord`).

enum Word {
	NAME, SHOP, PURPOSE, GREETING, TITLE, ARRIVAL, MESSAGE1, KIND, AVENUE, EXPERIENCE_LEFT, SHOP_RANK, RANK, RANK_TITLE, POINTS_LEFT, WANTED_SHOP,
	WANTED_KIND, OWN_KIND, PROMOTION_LEFT, MESSAGE2, OWN_MESSAGE1, OWN_MESSAGE2, YEAR, MONTH, DAY,
}
enum Ask {
	REQUEST = 4, WANTED = 5, PURPOSE = 6, WELCOME = 12, ARRIVAL = 50, DEPARTURE = 56, MESSAGE = 58, NAME = 60, SHOP_RANK = 86, RECORD = 88,
	MOTIVATION = 96, HELLO = 100, UNDERSTOOD = 101, AVENUE_RANK = 102, STAR = 170, LAST_STAR = 175,
}

const Table = Gen5Avenue.Table
const Job = Gen5Avenue.Job
const LINES: Dictionary[int, Vector2i] = { ## A man's line and a woman's, by what the script asks for.
	8: Vector2i(1116, 1117), 9: Vector2i(1118, 1119), 10: Vector2i(1114, 1115), 11: Vector2i(1048, 1081),
	51: Vector2i(39, 42), 52: Vector2i(51, 55), 53: Vector2i(52, 56), 54: Vector2i(53, 57), 55: Vector2i(54, 58), 56: Vector2i(75, 76),
	57: Vector2i(49, 50), 58: Vector2i(47, 48), 59: Vector2i(45, 46), 60: Vector2i(268, 268), 62: Vector2i(1484, 1485),
	80: Vector2i(63, 64), 81: Vector2i(65, 66), 82: Vector2i(67, 68), 83: Vector2i(69, 70), 84: Vector2i(71, 72), 85: Vector2i(73, 74),
	86: Vector2i(79, 84), 87: Vector2i(77, 78), 89: Vector2i(89, 96), 90: Vector2i(90, 97), 91: Vector2i(91, 98), 92: Vector2i(92, 99),
	93: Vector2i(95, 102), 94: Vector2i(94, 101), 95: Vector2i(93, 100), 102: Vector2i(138, 155), 103: Vector2i(142, 159),
	104: Vector2i(143, 160), 105: Vector2i(145, 162), 106: Vector2i(144, 161), 107: Vector2i(146, 163), 108: Vector2i(147, 164),
	112: Vector2i(141, 158), 113: Vector2i(139, 156), 114: Vector2i(140, 157), 115: Vector2i(153, 170), 116: Vector2i(154, 171),
	120: Vector2i(59, 60), 125: Vector2i(61, 61), 130: Vector2i(62, 62), 140: Vector2i(361, 367), 141: Vector2i(360, 366),
	142: Vector2i(362, 368), 143: Vector2i(363, 369), 144: Vector2i(364, 370), 145: Vector2i(365, 371), 150: Vector2i(373, 375),
	151: Vector2i(372, 374), 152: Vector2i(377, 379), 153: Vector2i(376, 378), 154: Vector2i(381, 383), 155: Vector2i(380, 382),
	156: Vector2i(385, 392), 157: Vector2i(384, 391), 158: Vector2i(386, 393), 159: Vector2i(387, 394), 160: Vector2i(388, 395),
	161: Vector2i(389, 396), 162: Vector2i(390, 397), 163: Vector2i(344, 345), 164: Vector2i(346, 347), 165: Vector2i(348, 349),
	166: Vector2i(350, 351), 167: Vector2i(352, 353), 168: Vector2i(354, 355), 169: Vector2i(356, 357), 176: Vector2i(358, 359),
}
const STAR_LINES: Dictionary[int, int] = { ## Columns of the table of people.
	Ask.REQUEST: 12, Ask.DEPARTURE: 13, Ask.MESSAGE: 22, Ask.NAME: 14, 170: 11, 171: 17, 172: 18, 173: 19, 174: 20, 175: 21,
}
const BY_ROLE: Array[int] = [0, 1, 3, 2] ## How the lines of the four assistants follow each other.
const HELLOS := Vector2i(122, 126)
const UNDERSTANDINGS := Vector2i(130, 134)
const TOP_AVENUE := Vector2i(148, 165)
const TOP_SHOP := Vector2i(80, 85)
const WANTED := Vector2i(1120, 1128)
const PURPOSES := Vector2i(328, 336)
const WELCOMES: int = 2165
const LIVELY: Dictionary[int, Vector2i] = {20: Vector2i(83, 88), 10: Vector2i(82, 87), 5: Vector2i(81, 86)} ## From so many points on.
const KINDS: int = 280
const DEEDS: int = 320
const ARRIVALS: int = 1488

var avenue: Gen5Avenue
var visits: Gen5AvenueVisits


func _init(on: Gen5Avenue, with: Gen5AvenueVisits) -> void:
	avenue = on
	visits = with


## The number of a message, 0 when there is nothing to say. [param names] are the script's words, some of which it may need.
func line(ask: int, who: Dictionary, names: Dictionary) -> int:
	var star: bool = int(who.get("job", 0)) == Job.STAR
	if STAR_LINES.has(ask) and (star or ask >= Ask.STAR):
		return visits.own_words(who, STAR_LINES[ask])
	match ask:
		Ask.REQUEST:
			return avenue.cell(Table.WISHES, visits.wish(who), int(int(who.gender) != 0))
		Ask.WANTED:
			return _by(who, WANTED) + avenue.of_shop(avenue.wanted_shop(who), 0)
		Ask.PURPOSE:
			return _by(who, PURPOSES) + avenue.store(who, 0)
		Ask.SHOP_RANK:
			return _by(who, TOP_SHOP if int(who.store.level) >= Gen5Avenue.TOP_LEVEL else LINES[ask])
		Ask.AVENUE_RANK:
			return _by(who, TOP_AVENUE if int(avenue.record.rank) >= avenue.top_rank() else LINES[ask])
		Ask.HELLO:
			return _by(who, HELLOS) + BY_ROLE[int(who.role)]
		Ask.UNDERSTOOD:
			return _by(who, UNDERSTANDINGS) + BY_ROLE[int(who.role)]
		Ask.MOTIVATION:
			return _motivation(who)
	if ask in range(Ask.WELCOME, Ask.WELCOME + Gen5Avenue.KEEPERS):
		var keeper: Dictionary = avenue.person(Gen5Avenue.Who.KEEPER, ask - Ask.WELCOME)
		names[0] = shop_name(keeper, int(keeper.store.id))
		return WELCOMES + avenue.store(keeper, 0)
	return _by(who, LINES[ask]) if LINES.has(ask) else 0


func _by(who: Dictionary, lines: Vector2i) -> int:
	return lines.x if int(who.get("gender", 0)) == 0 else lines.y


func _motivation(keeper: Dictionary) -> int:
	if avenue.is_full():
		for least: int in LIVELY:
			if visits.points(keeper) >= least:
				return _by(keeper, LIVELY[least])
	return 0


func shop_name(who: Dictionary, id: int) -> String: ## With the keeper's name in it.
	return Gen4Text.filled(avenue.text(avenue.of_shop(id, 4)), {0: who.name})


func word(what: Word, who: Dictionary) -> String:
	match what:
		Word.NAME, Word.GREETING, Word.MESSAGE1, Word.MESSAGE2:
			return who.get({Word.NAME: "name", Word.GREETING: "greeting", Word.MESSAGE1: "message1", Word.MESSAGE2: "message2"}[what], "")
		Word.YEAR, Word.MONTH, Word.DAY:
			return ("%02d" if what == Word.YEAR else "%d") % int(who[{Word.YEAR: "year", Word.MONTH: "month", Word.DAY: "day"}[what]])
		Word.SHOP:
			return shop_name(who, int(who.store.id))
		Word.PURPOSE:
			return avenue.text(DEEDS + avenue.store(who, 0))
		Word.KIND:
			return avenue.text(KINDS + avenue.store(who, 0))
		Word.EXPERIENCE_LEFT:
			return str(avenue.experience_left(who))
		Word.SHOP_RANK:
			return str(int(who.store.level) + 1)
		Word.WANTED_SHOP:
			return shop_name(who, avenue.wanted_shop(who))
		Word.WANTED_KIND:
			return avenue.text(KINDS + avenue.of_shop(avenue.wanted_shop(who), 0))
		Word.ARRIVAL:
			return avenue.text(ARRIVALS)
	return _of_avenue(what)


func _of_avenue(what: Word) -> String:
	match what:
		Word.TITLE:
			return avenue.record.title
		Word.AVENUE:
			return avenue.record.name
		Word.RANK:
			return str(int(avenue.record.rank))
		Word.RANK_TITLE:
			return avenue.text(avenue.of_rank(6))
		Word.POINTS_LEFT:
			return str(avenue.points_left())
		Word.OWN_KIND:
			return avenue.text(KINDS + avenue.of_shop(avenue.own_shop(), 0))
		Word.PROMOTION_LEFT:
			return str(Gen5Avenue.PROMOTION - maxi(0, int(avenue.record.promotion)))
		Word.OWN_MESSAGE1:
			return avenue.own(Gen5Avenue.Own.PLEASED)
		Word.OWN_MESSAGE2:
			return avenue.own(Gen5Avenue.Own.IMPRESSED)
	return ""
