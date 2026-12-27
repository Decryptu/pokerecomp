class_name Gen5Avenue
extends RefCounted
## Join Avenue of Black 2 and White 2 (`resort_*`): what a save keeps of it in [member Gen4State.extra], who runs a shop there, who passes
## and who helps in the office, how it gains rank and what that opens. Without other players only the cartridge's own people come.
## [Gen5AvenueVisits] tells what they want, [Gen5AvenueTalk] what they say, [Gen5AvenueShop] what they sell.

enum Who { KEEPER, CUSTOMER, STRANGER, ASSISTANT }
enum Table { SCRIPTS, SHOPS, GOODS, SLOTS, WISHES, LOCALS, ANSWERS, RANKS, PRIZES, PEOPLE, LOOK_POINTS, SHOP_POINTS, GROUPS }
enum Shop { RAFFLE, SALON, MARKET, FLOWERS, DOJO, NURSERY, ANTIQUES, CAFE }
enum Job { NONE = 0, FIRST = 2, SECOND = 3, DAILY = 4, STAR = 5 } ## Why a customer came.
enum Unlock { OWN_NAME = 1, SHOPS = 2, CEILING = 3, OFFICE = 4, ASSISTANTS = 5, NURSERY = 6, FULL = 7, PRESENT = 8 }
enum Gain { NOTHING, RANK, LAST, UNLOCK, TITLE, BOTH }
enum Growth { NOTHING, LEVEL, LOOK, LAST }
enum Own { GREETING, PLEASED, IMPRESSED }
enum Added { DONE, FULL, KNOWN }

const RECORD: String = "avenue"
const ARCHIVE: StringName = &"resort_binary"
const COLUMNS: Array[int] = [4, 25, 10, 4, 42, 11, 20, 13, 22, 23, 7, 7, 8] ## By [enum Table].
const KEEPERS: int = 8
const CUSTOMERS: int = 12
const ASSISTANTS: int = 4
const ANSWERS: int = 16
const TOP_LEVEL: int = 9
const VERSIONS: Array[StringName] = [RomRegistry.BLACK, RomRegistry.WHITE, RomRegistry.BLACK2, RomRegistry.WHITE2] ## Each has its own wares.
const ORDERS: int = 7
const ALL_KINDS_RANK: int = 13
const PROMOTION: int = 7 ## Days.
const UNLOCKS: Array[Unlock] = [
	Unlock.OWN_NAME, Unlock.SHOPS, Unlock.OFFICE, Unlock.ASSISTANTS, Unlock.CEILING, Unlock.NURSERY, Unlock.FULL, Unlock.PRESENT,
]
const CLEARED: int = 2400
const BANK: int = 609
const NAME: int = 121 ## Of the places.
const TITLE: int = 172
const DEFAULTS: Array[int] = [0x776, 0x6EA, 0x730] ## By [enum Own].
const OWN_KEYS: Array[String] = ["greeting", "message1", "message2"]
const VARIETIES: int = 64
const COMERS_BY_STARS: Array[int] = [0, 1, 2, 3, 4, 5]
const COMERS_BY_BADGES: Array[int] = [0, 1, 1, 1, 1, 2, 2, 2, 2]
const COMERS_BY_MEDALS: Array[int] = [1, 2, 3, 4, 5]
const TRIES: int = 100
const STAR_DRAW: int = 21
const PERSON_DRAW: int = 22
const DAILY_PEOPLE: int = 2 ## Types of the table of people.
const STARS: int = 3
const FIRST_ASSISTANT: int = 4
const PRIZES: int = 10
const SEED_FACTOR: int = 0x5D583D6D6C078979
const SEED_TERM: int = 0x26A693

var record: Dictionary
var field: Gen5Field
var _tables: Array[PackedByteArray] = []


func _init(on: Gen5Field) -> void:
	field = on
	for table: int in COLUMNS.size():
		_tables.append(on.files.member(ARCHIVE, table))
	if not on.state.extra.has(RECORD):
		on.state.extra[RECORD] = _new()
	record = on.state.extra[RECORD]


static func exists(on: Gen5Field) -> bool: ## Somebody has been there.
	return on.state.extra.has(RECORD)


func _new() -> Dictionary:
	var out: Dictionary = {"name": Gen5Records.texts(field.data.id, field.files, &"locations")[NAME], "title": field.line(BANK, TITLE), "rank": 1,
		"points": 0, "open": false, "ceiling": 0, "pending": [], "unlocked": [], "promotion": -1, "filled": false, "star_checked": false,
		"mark": 0, "seed": field.state.random.draw(), "keepers": [], "customers": [], "assistants": [],
		"own": {"shop": 0, "message1": "", "message2": "", "answers": []}}
	(out.keepers as Array).resize(KEEPERS)
	(out.customers as Array).resize(CUSTOMERS)
	(out.assistants as Array).resize(ASSISTANTS)
	(out.own.answers as Array).resize(ANSWERS)
	(out.own.answers as Array).fill(0)
	return out


func cell(table: Table, row: int, column: int) -> int:
	return _tables[table].decode_u16((row * COLUMNS[table] + column) * 2)


func signed_cell(table: Table, row: int, column: int) -> int:
	return _tables[table].decode_s16((row * COLUMNS[table] + column) * 2)


func rows(table: Table) -> int:
	return _tables[table].size() / (COLUMNS[table] * 2)


func text(message: int) -> String:
	return field.line(BANK, message)


static func draw(seed: int, turn: int, most: int) -> int: ## The number that a person's day holds for one question.
	var dice := Gen5Random.new()
	dice.value = seed & 0xFFFFFFFF
	for _turn: int in turn:
		dice.draw()
	return dice.below(most)


static func next_seed(seed: int) -> int:
	return (seed * SEED_FACTOR + SEED_TERM) >> 32 & 0xFFFFFFFF


func _tomorrow(seed: int) -> int:
	return next_seed(seed) if seed != 0 else field.state.random.draw()


func people(who: Who) -> Array:
	match who:
		Who.KEEPER:
			return record.keepers
		Who.CUSTOMER:
			return record.customers
		Who.ASSISTANT:
			return record.assistants
	return []


func person(who: Who, index: int) -> Dictionary: ## Empty for nobody.
	var all: Array = people(who)
	return all[index] if index >= 0 and index < all.size() and all[index] != null else {}


func remove(who: Who, index: int) -> void:
	if index >= 0 and index < people(who).size():
		people(who)[index] = null


func count(who: Who) -> int:
	return people(who).size() - people(who).count(null)


func is_full() -> bool:
	return count(Who.KEEPER) == KEEPERS


func has(what: Unlock) -> bool:
	return record.unlocked.any(func(one: Variant) -> bool: return int(one) == what)


func is_pending(what: Unlock) -> bool:
	return record.pending.any(func(one: Variant) -> bool: return int(one) == what)


func unlock(what: Unlock) -> void:
	record["pending"] = record.pending.filter(func(one: Variant) -> bool: return int(one) != what)
	if not has(what):
		record.unlocked.append(what)


func _may_open(what: Unlock) -> bool:
	match what:
		Unlock.NURSERY:
			return field.state.flag(CLEARED)
		Unlock.FULL:
			return is_full()
	return true


func waiting() -> int: ## The first [enum Unlock] that the office is to tell about, 0 for none.
	for what: Unlock in UNLOCKS:
		if is_pending(what) and _may_open(what):
			return what
	return 0


func due(rank: int) -> int: ## What reaching a rank opens, or 0.
	for what: Unlock in UNLOCKS:
		var had: bool = has(what) and what != Unlock.PRESENT
		if rank >= cell(Table.RANKS, _row_of(what), 0) and _may_open(what) and not had and not is_pending(what):
			return what
	return 0


func _row_of(what: Unlock) -> int:
	for row: int in rows(Table.RANKS):
		if cell(Table.RANKS, row, 9) == what:
			return row
	return 0


func rank_row(rank: int = int(record.rank)) -> int:
	for row: int in rows(Table.RANKS):
		if rank >= cell(Table.RANKS, row, 0) and rank <= cell(Table.RANKS, row, 1):
			return row
	return 0


func of_rank(column: int) -> int: ## A column of the present rank's row.
	return cell(Table.RANKS, rank_row(), column)


func top_rank() -> int:
	return cell(Table.RANKS, rows(Table.RANKS) - 1, 1)


func please(points: int) -> Gain: ## The avenue becomes more popular.
	if int(record.rank) >= top_rank():
		return Gain.LAST
	var title: int = of_rank(6)
	record["points"] = int(record.points) + points
	if record.points < of_rank(5):
		return Gain.NOTHING
	record["rank"] = int(record.rank) + 1
	record["points"] = 0
	var opened: int = due(record.rank)
	if opened != 0:
		record.pending.append(opened)
	if title != of_rank(6):
		return Gain.BOTH if opened != 0 else Gain.TITLE
	return Gain.UNLOCK if opened != 0 else Gain.RANK


func check_top() -> bool: ## Something that had to wait for more than the rank.
	var opened: int = due(top_rank()) if int(record.rank) >= top_rank() else 0
	if opened in [0, Unlock.PRESENT]:
		return false
	record.pending.append(opened)
	return true


func points_left() -> int:
	return maxi(0, of_rank(5) - int(record.points))


func of_shop(id: int, column: int) -> int:
	return cell(Table.SHOPS, id, column)


func store(keeper: Dictionary, column: int) -> int: ## A column of the row of somebody's shop.
	return of_shop(int(keeper.store.id), column)


func find_shop(kind: Shop, level: int, variant: int) -> int:
	for row: int in rows(Table.SHOPS):
		if of_shop(row, 0) == kind and of_shop(row, 1) == variant and of_shop(row, 2) == level:
			return row
	return 0


func variant() -> int:
	return VERSIONS.find(field.data.id)


func _order(trainer: int) -> PackedByteArray:
	var from: int = trainer % ORDERS * ORDERS
	return Gen5Tables.of(field.files, &"avenue_kinds").slice(from, from + ORDERS)


func default_shop(trainer: int, version: int) -> int: ## What somebody runs who chose nothing.
	var kind: int = _order(trainer)[0]
	return find_shop(Shop.RAFFLE if kind == Shop.NURSERY else kind as Shop, 0, version)


func offers(kind: Shop) -> bool: ## The player may ask people for that kind of shop.
	if kind == Shop.NURSERY:
		return has(Unlock.NURSERY)
	return int(record.rank) >= ALL_KINDS_RANK or kind in _order(field.state.trainer_id).slice(0, int(record.rank) / 2 + 1)


func wanted_shop(who: Dictionary, keeps_level: bool = false) -> int: ## Which one somebody would open.
	var id: int = int(who.get("shop", 0))
	if id == 0 or of_shop(id, 0) == Shop.NURSERY and not has(Unlock.NURSERY) or of_shop(id, 2) != 0 and not keeps_level:
		return default_shop(int(who.trainer), int(who.version))
	return id


func open_shop(customer: Dictionary) -> int: ## The place on the avenue that a customer's new shop takes, -1 if there is none.
	var place: int = people(Who.KEEPER).find(null)
	if place >= 0:
		var id: int = wanted_shop(customer)
		var keeper: Dictionary = customer.duplicate(true)
		keeper.merge({"job": Job.NONE, "blocked": false, "store": {"id": id, "level": of_shop(id, 2), "points": 0, "sold": 0}}, true)
		people(Who.KEEPER)[place] = keeper
	return place


func change_shop(keeper: Dictionary) -> void: ## To another kind, as good as the last.
	var id: int = find_shop(of_shop(wanted_shop(keeper), 0) as Shop, store(keeper, 2), store(keeper, 1))
	keeper["shop"] = id
	keeper["store"] = {"id": id, "level": of_shop(id, 2), "points": 0, "sold": 0}


func hire(customer: Dictionary) -> int: ## The place in the office, -1 if there is none.
	var place: int = people(Who.ASSISTANT).find(null)
	if place >= 0:
		var assistant: Dictionary = customer.duplicate(true)
		assistant["role"] = place
		people(Who.ASSISTANT)[place] = assistant
	return place


func swap(who: Who, order: Array) -> bool: ## The people in a new order; false if it is the same. What an assistant does goes with the place.
	var before: Array = people(who).duplicate()
	var same: bool = true
	for index: int in order.size():
		same = same and int(order[index]) == index
		people(who)[index] = before[int(order[index])]
		if who == Who.ASSISTANT and people(who)[index] != null:
			people(who)[index]["role"] = index
	return not same


func improve(keeper: Dictionary, points: int) -> Growth: ## Customers make a shop better.
	var level: int = int(keeper.store.level)
	if level >= TOP_LEVEL:
		return Growth.LAST
	keeper.store["points"] = int(keeper.store.points) + points
	if keeper.store.points < store(keeper, 3):
		return Growth.NOTHING
	var look: int = store(keeper, 6)
	var id: int = find_shop(store(keeper, 0) as Shop, level + 1, store(keeper, 1))
	keeper["store"] = {"id": id, "level": level + 1, "points": 0, "sold": 0}
	if all_best():
		record["promotion"] = 0
	return Growth.LOOK if look != store(keeper, 6) else Growth.LEVEL


func experience_left(keeper: Dictionary) -> int:
	return maxi(0, store(keeper, 3) - int(keeper.store.points))


func all_best() -> bool:
	return people(Who.KEEPER).all(func(one: Variant) -> bool: return one == null or int(one.store.level) == TOP_LEVEL)


func make(row: int, job: int) -> Dictionary: ## Someone of the cartridge's own people.
	var now: Dictionary = field.clock.now.call()
	var say := func(column: int) -> String: return text(cell(Table.PEOPLE, row, column))
	return {"name": say.call(1), "greeting": say.call(7), "message1": say.call(8), "message2": say.call(9), "look": cell(Table.PEOPLE, row, 2),
		"gender": cell(Table.PEOPLE, row, 3), "trainer": cell(Table.PEOPLE, row, 4), "shop": cell(Table.PEOPLE, row, 5),
		"wish": cell(Table.PEOPLE, row, 6), "version": variant(), "job": job, "year": now.year % 100, "month": now.month, "day": now.day,
		"seed": field.state.random.draw(), "raffled": false, "blocked": false}


func _rows_of(type: int) -> Array:
	return range(rows(Table.PEOPLE)).filter(func(row: int) -> bool: return cell(Table.PEOPLE, row, 0) == type)


func add(who: Who, kind: int) -> void: ## The people of the first visits: customers 0, 1 and 3, assistants from 4.
	var one: Dictionary = make(_rows_of(kind)[0], Job.NONE)
	if who == Who.ASSISTANT:
		one["role"] = kind - FIRST_ASSISTANT
	else:
		one["job"] = kind + 2
	if who == Who.CUSTOMER and kind == 0:
		one["shop"] = own_shop()
	_put(who, one)


func _put(who: Who, one: Dictionary) -> bool:
	var place: int = people(who).find(null)
	if place >= 0:
		people(who)[place] = one
	return place >= 0


func knows(one: Dictionary) -> bool:
	return [Who.KEEPER, Who.CUSTOMER, Who.ASSISTANT].any(func(who: Who) -> bool:
		return people(who).any(func(other: Variant) -> bool:
			return other != null and other.name == one.name and int(other.trainer) == one.trainer and int(other.gender) == one.gender))


func _invite(job: Job, turn: int) -> Added:
	var some: Array = _rows_of(DAILY_PEOPLE if job == Job.DAILY else STARS)
	var one: Dictionary = make(some[draw(int(record.seed), PERSON_DRAW + turn, some.size())], job)
	if job == Job.DAILY:
		var greeting: String = Gen5ScriptScreens.phrase(field.state, "greeting")
		one.merge({"greeting": greeting if greeting != "" else default_text(Own.GREETING, one.trainer), "message1": own(Own.PLEASED),
			"message2": own(Own.IMPRESSED)}, true)
	if knows(one):
		return Added.KNOWN
	return Added.DONE if _put(Who.CUSTOMER, one) else Added.FULL


func welcome() -> void: ## On every arrival at the open avenue: today's customers, and maybe somebody famous.
	if not record.open:
		return
	if field.state.flag(CLEARED) and not record.star_checked:
		record["star_checked"] = true
		var here: bool = people(Who.CUSTOMER).any(func(one: Variant) -> bool: return one != null and int(one.job) == Job.STAR)
		if not here and draw(int(record.seed), STAR_DRAW, 100) < of_rank(10) and _invite(Job.STAR, 0) == Added.DONE:
			record["mark"] = 0
	if not record.filled:
		record["filled"] = true
		_fill()


func _fill() -> void:
	var stars: int = mini(Gen5TrainerCard.stars(field.dex, field.state), COMERS_BY_STARS.size() - 1)
	var medals: int = mini(Gen5Medals.rank(field.state), COMERS_BY_MEDALS.size() - 1)
	var wanted: int = COMERS_BY_STARS[stars] + COMERS_BY_BADGES[field.state.badge_count()] + COMERS_BY_MEDALS[medals]
	for turn: int in TRIES + 2:
		if wanted == 0:
			return
		match _invite(Job.DAILY, turn):
			Added.DONE:
				wanted -= 1
			Added.FULL:
				return


func pass_day() -> void: ## `JoinAvenue_ResetDaily`
	record.merge({"seed": _tomorrow(int(record.seed)), "filled": false, "star_checked": false}, true)
	if int(record.promotion) >= 0:
		record["promotion"] = int(record.promotion) + 1 if int(record.promotion) + 1 < PROMOTION else -1
	for keeper: Variant in people(Who.KEEPER):
		if keeper != null:
			keeper.merge({"blocked": false, "seed": _tomorrow(int(keeper.seed))}, true)
			keeper.store["sold"] = 0


func prize(row: int, roll: int) -> int: ## Which prize of a raffle, [constant PRIZES] for none.
	var sum: int = 0
	for index: int in PRIZES:
		sum += cell(Table.PRIZES, row, index * 2 + 2)
		if roll < sum:
			return index
	return PRIZES


func souvenir(who: Dictionary) -> int: ## An item that a customer brings, once, or 0.
	if who.get("raffled", false):
		return 0
	who["raffled"] = true
	var row: int = of_rank(7)
	if draw(int(who.seed), 0, 100) >= of_rank(8):
		return 0
	var won: int = prize(row, draw(int(who.seed), 1, cell(Table.PRIZES, row, 0)))
	return cell(Table.PRIZES, row, won * 2 + 3) if won < PRIZES else 0


func default_text(what: Own, trainer: int) -> String: ## Of somebody who wrote nothing.
	return text(DEFAULTS[what] + trainer % VARIETIES)


func own(what: Own) -> String: ## The player's words for somebody pleased or impressed.
	var written: String = record.own.get(OWN_KEYS[what], "")
	return written if written != "" else default_text(what, field.state.trainer_id)


func own_shop() -> int:
	var chosen: int = int(record.own.shop)
	return chosen if chosen != 0 else default_shop(field.state.trainer_id, variant())


func name_it(what: String, called: String) -> void: ## `name` or `title` of the avenue, or one of [constant OWN_KEYS].
	if what in OWN_KEYS:
		record.own[what] = called
	else:
		record[what] = called
