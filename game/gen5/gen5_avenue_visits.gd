class_name Gen5AvenueVisits
extends RefCounted
## What the people of [Gen5Avenue] wish for (`resort_sys.c`): the player leads somebody to a shop that suits them, and somebody in high spirits
## goes on to other shops of a full avenue.

enum Mood { STAYS, GOES, IN_BETWEEN }
enum Fit { KIND, GENDER }

const Table = Gen5Avenue.Table
const Who = Gen5Avenue.Who
const Job = Gen5Avenue.Job
const TIERS: int = 3
const SAME_SHOP_CHANCES: Array[int] = [10, 15, 20] ## By tier.
const CONDITIONS: int = 6
const CONDITION: int = 6 ## Columns of each, and where the first begins.
const BEST: int = 2
const VALUES: Array[float] = [0.5, 1.0, 2.0]
const NONE_MET: int = 256 ## A man's words, then a woman's.
const PLEASED: int = 251
const VISIT: int = 253
const ACCEPTS: int = 85
const LOOKS: int = 8 ## Of men, then the same of women.
const NEAR: int = 2

var avenue: Gen5Avenue
var _group: int = 0
var _visits: int = 0
var _met: Array[int] = []


func _init(on: Gen5Avenue) -> void:
	avenue = on


func wish(who: Dictionary) -> int: ## The row of what somebody asks for, chosen once.
	if int(who.wish) == 0:
		who["wish"] = _choose(who)
	return int(who.wish)


func _keepers() -> Array:
	return avenue.people(Who.KEEPER).filter(func(one: Variant) -> bool: return one != null)


func _choose(who: Dictionary) -> int: ## `JoinAvenueSystem_ChoosePersonType`
	var seed: int = int(who.seed)
	var tier: int = _tier(Gen5Avenue.draw(seed, 2, 100))
	var kind: int = avenue.of_shop(avenue.own_shop(), 0)
	var there: bool = _keepers().any(func(keeper: Dictionary) -> bool: return avenue.store(keeper, 0) == kind)
	if there and Gen5Avenue.draw(seed, 4, 100) < SAME_SHOP_CHANCES[mini(tier, TIERS - 1)]:
		return kind + 1
	var out: int = _one_of(tier, seed)
	if tier != 0 and not _keepers().any(func(keeper: Dictionary) -> bool: return fit(out, keeper).found):
		return _one_of(0, seed)
	return out


func _tier(roll: int) -> int:
	var sum: int = 0
	for tier: int in TIERS:
		sum += avenue.of_rank(tier + 2)
		if roll < sum:
			return tier
	return 0


func _one_of(tier: int, seed: int) -> int:
	var some: Array = range(1, avenue.rows(Table.WISHES)).filter(func(row: int) -> bool:
		var local: int = avenue.cell(Table.WISHES, row, 2)
		var known: bool = local == 0 or local < avenue.rows(Table.LOCALS) and int(avenue.record.rank) >= avenue.cell(Table.LOCALS, local - 1, 4)
		return known and avenue.cell(Table.WISHES, row, 3) == tier)
	return some[Gen5Avenue.draw(seed, 3, some.size())] if not some.is_empty() else 1


func fit(row: int, keeper: Dictionary) -> Dictionary: ## `{found, at}`: whether a shop is what is wished for, and the condition that says so.
	var out: Dictionary = {"found": false, "at": 0}
	var best: int = -1
	for index: int in CONDITIONS:
		var at: int = CONDITION + index * CONDITION
		var value: int = avenue.cell(Table.WISHES, row, at + 1)
		var priority: int = avenue.cell(Table.WISHES, row, at + 2)
		if not _meets(avenue.cell(Table.WISHES, row, at), value, keeper):
			continue
		if priority == BEST:
			return {"found": true, "at": index}
		if priority > best:
			best = priority
			out = {"found": true, "at": index}
	return out


func _meets(condition: int, value: int, keeper: Dictionary) -> bool: ## Only other players answered questions or have records.
	match condition:
		Fit.KIND:
			return avenue.store(keeper, 0) == value
		Fit.GENDER:
			return int(keeper.gender) == value
	return false


## What comes of leading somebody to a shop: `{found, message, keeper_message, points}`.
func visit(who: Dictionary, keeper: Dictionary) -> Dictionary:
	var row: int = wish(who)
	var match_at: Dictionary = fit(row, keeper)
	var at: int = CONDITION + int(match_at.at) * CONDITION
	var out: Dictionary = {"found": match_at.found, "message": 0, "points": 0,
		"keeper_message": avenue.cell(Table.WISHES, row, at + 3 + int(int(keeper.gender) != 0))}
	var priority: int = avenue.cell(Table.WISHES, row, at + 2)
	if match_at.found:
		out["points"] = int(int(avenue.cell(Table.WISHES, row, 4) * VALUES[priority]) * _worth(who))
	out["message"] = _verdict(who, match_at.found, PLEASED + priority)
	return out


func _worth(who: Dictionary) -> float:
	match int(who.job):
		Job.STAR:
			return 2.0
		Job.DAILY:
			return 0.75
	return 1.0


func _verdict(who: Dictionary, happy: bool, message: int) -> int:
	if int(who.job) == Job.STAR:
		return own_words(who, 15 if happy else 16)
	return message if happy else NONE_MET + int(int(who.gender) != 0)


func own_words(who: Dictionary, column: int) -> int: ## A line of the one with that look, or 0.
	for row: int in avenue.rows(Table.PEOPLE):
		if avenue.cell(Table.PEOPLE, row, 2) == int(who.look):
			return avenue.cell(Table.PEOPLE, row, column)
	return 0


func says(who: Dictionary, happy: bool) -> int:
	return _verdict(who, happy, VISIT)


func accepts(who: Dictionary) -> bool: ## To see one more shop.
	return Gen5Avenue.draw(int(who.seed), 26, 100) < ACCEPTS


func scaled(points: int) -> int: ## The more shops, the better.
	return points * (_visits + 5) >> 2


func _together(who: Dictionary, keeper: Dictionary, turn: int, most: int) -> int:
	return Gen5Avenue.draw(int(who.seed) + int(keeper.seed), turn, most)


func begin(who: Dictionary, at: int) -> void: ## `JoinAvenueSystem_ChooseVisitGroup`
	var roll: int = _together(who, avenue.person(Who.KEEPER, at), 25, 100)
	_group = 0
	_visits = 0
	_met = [at]
	for row: int in avenue.rows(Table.GROUPS):
		roll -= avenue.cell(Table.GROUPS, row, 0)
		if roll < 0:
			_group = row
			return


func meet(at: int) -> void:
	_met.append(at)
	_visits += 1


func mood(who: Dictionary, at: int) -> Array: ## A [enum Mood] and the place of the shop that comes next, null for none.
	var keeper: Dictionary = avenue.person(Who.KEEPER, at)
	var next: int = _next(who, keeper, at)
	if int(who.job) == Job.STAR or not avenue.is_full() or next < 0:
		return [Mood.GOES, null]
	var roll: int = _together(who, keeper, 27, 100)
	var limit: int = points(keeper) if _visits == 0 else clampi(points(keeper) + avenue.signed_cell(Table.GROUPS, _group, _visits + 1), 0, 100)
	if roll < limit:
		return [Mood.STAYS, next]
	return [Mood.IN_BETWEEN if roll < limit + limit / 2 else Mood.GOES, next]


func _next(who: Dictionary, keeper: Dictionary, at: int) -> int: ## Neighbours come first.
	for close: bool in [true, false]:
		var some: Array = range(Gen5Avenue.KEEPERS).filter(func(other: int) -> bool:
			return other != at and other not in _met and (absi(other - at) <= NEAR) == close)
		if not some.is_empty():
			return some[_together(who, keeper, 23 if close else 24, some.size())]
	return -1


func points(keeper: Dictionary) -> int: ## How lively a shop is today, by its keeper's look, its kind and the ceiling's colour.
	var day: int = avenue.field.clock.now.call().weekday
	var row: int = int(avenue.record.ceiling) + avenue.store(keeper, 0) * 4
	return avenue.signed_cell(Table.LOOK_POINTS, _look(int(keeper.look)), day) + avenue.signed_cell(Table.SHOP_POINTS, row, day)


func _look(look: int) -> int:
	var all: PackedByteArray = Gen5Tables.of(avenue.field.files, &"union_looks")
	for at: int in range(0, all.size(), 4):
		if all.decode_u16(at) == look:
			return at / 4 % LOOKS
	return 0
