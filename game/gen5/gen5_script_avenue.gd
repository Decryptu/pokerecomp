class_name Gen5ScriptAvenue
extends Gen5ScriptCommands
## The commands of Join Avenue (`script_facility_script_command_join_avenue.c`), on whoever the player talks to. [Gen5FieldPuzzleAvenue] has the
## street, [Gen5Avenue] and its companions the rules.

enum Value {
	ACTOR, MUST_REPLACE, MAY_CHANGE, SOUVENIR, NO_SHOPS = 6, WISH_SHOWN, JOB, FLAG, ALL_SHOPS, KIND, MEDAL = 13, ACTIVITIES = 15, RANKS, OFFERS, THERE = 25,
	OFFICE = 33, CEILING, GUIDE_GENDER, DECORATOR_GENDER, GUIDE, DECORATOR, FAME, INDEX, TYPE, KEEPER_ACTOR = 44, KEEPER_SIZE = 52, STAR = 60, SONG, FULL,
	RANK_TITLE, SHOPS,
}
enum Own { SHOP = 16, CEILING, CLOSED, PROMOTION, NEWS, TOLD, MARK, EVENT, BUBBLES, NURSERY, TARGET, FULL, ALL_BEST }
enum Local { ACTOR, INDEX, QUESTION, CHOICES, CHOICE, RUMOR = 16, SAYS = 28, ROW = 33 }
enum Visit { CHECK, SCALE, ACCEPT, MESSAGE, BEGIN, MEET }
enum Page { BUY, CHOOSE, ORDER }

const Who = Gen5Avenue.Who
const Table = Gen5Avenue.Table
const CURRENT: int = 254
const NO_ONE: int = 255
const CANCELLED: int = 255
const EVERY_ASSISTANT: int = 8
const OFFERED: Array[int] = [0, 1, 3, 2, 4, 5, 6, 7] ## The scripts' order of the kinds of shop.
const FIRST_TITLE: int = 1753
const TELLS: Dictionary[int, int] = {0: 1725, 1: 1727, 2: 1729, 3: 1731, 5: 1733, 6: 1737, 7: 1739, 8: 1741, 9: 1743} ## Of who tells nothing about it.
const RUMORS: int = 59 ## Lines after the choice they are about.
const QUESTIONS_AT: int = 7
const EGG_LEFT: int = 200 ## Said of a Pokémon that is no egg.
const MOST_HAPPY: int = 255
const MOST_EFFORT := Vector2i(252, 510) ## In one stat, and in all.
const STATS: int = 6
const NAMES: Array[String] = ["name", "title", "message1", "message2"]
const NAME_LENGTHS: Array[int] = [10, 10, 8, 8]
const PAGES: Array[Array] = [[12, 16, 36], [30], [127, 128], [22], [], [], [7], [9], []] ## The numbers of [Gen5Counts] that each page of records adds up.
const RECORD_PAGE: int = 2173
const PAID: int = 1 ## Of the script's words.
const REPLACED: Array[Vector2i] = [Vector2i(52, 53), Vector2i(50, 51), Vector2i(54, 55), Vector2i(56, 57)] ## What the page asks and says, by its purpose.
const ORDERED: Array[Array] = [[67, 59, 68], [58, 59, 60]]
const ABOUT: int = 37 ## Descriptions of the page: of an assistant, then of the keepers of each kind of shop.
const ABOUT_SHOP: int = 42

var _avenue: Gen5Avenue
var _visits: Gen5AvenueVisits
var _talk: Gen5AvenueTalk


func street() -> Gen5FieldPuzzleAvenue: ## Null anywhere else.
	return field.puzzle as Gen5FieldPuzzleAvenue


func avenue() -> Gen5Avenue:
	if street() != null:
		_avenue = street().avenue
		_visits = street().visits
		_talk = street().talk
	elif _avenue == null or _avenue.record != state.extra.get(Gen5Avenue.RECORD):
		_avenue = Gen5Avenue.new(field)
		_visits = Gen5AvenueVisits.new(_avenue)
		_talk = Gen5AvenueTalk.new(_avenue, _visits)
	return _avenue


func finish() -> void:
	_avenue = null


func more() -> Dictionary:
	var out: Dictionary = {}
	for name: StringName in [&"avenue_start_talk", &"avenue_end_talk", &"avenue_set_occupants_locked", &"avenue_show_medal_info", &"avenue_start_scene_anim",
			&"avenue_end_scene_anim", &"join_avenue_store_start", &"join_avenue_store_end", &"join_avenue_record_activity"]:
		out[name] = host.answering([])
	out[&"avenue_is_scene_anim_done"] = host.answering([1])
	out[&"avenue_set_occupant_words"] = host.answering([0])
	return out


func _place() -> Array[int]: ## `[who, index]` of the one talked to, or nothing.
	return street().person_of(host.target) if street() != null else ([] as Array[int])


func _current() -> Dictionary:
	var place: Array[int] = _place()
	return avenue().person(place[0], place[1]) if not place.is_empty() else {}


func get_avenue_get_value(values: PackedInt32Array) -> Variant:
	var of: Gen5Avenue = avenue()
	var one: Dictionary = _current()
	var what: int = values[0]
	match what:
		Value.ACTOR:
			return host.target.id if host.target != null else 0
		Value.MUST_REPLACE:
			return int(of.count(Who.ASSISTANT) == Gen5Avenue.ASSISTANTS and of.has(Gen5Avenue.Unlock.ASSISTANTS))
		Value.MAY_CHANGE:
			return int(of.of_shop(of.wanted_shop(one), 0) != of.store(one, 0) and not one.blocked)
		Value.SOUVENIR:
			return of.souvenir(one)
		Value.NO_SHOPS:
			return int(of.count(Who.KEEPER) == 0)
		Value.JOB:
			return int(one.get("role", one.get("job", 0)))
		Value.FLAG:
			return int(one.store.sold) & 1
		Value.ALL_SHOPS:
			return int(of.is_full())
		Value.KIND:
			return of.store(one, 0)
		Value.RANKS:
			return 2 ## Nobody here has an avenue of their own.
		Value.OFFICE:
			return int(of.has(Gen5Avenue.Unlock.OFFICE))
		Value.CEILING:
			return int(of.has(Gen5Avenue.Unlock.CEILING))
		Value.INDEX:
			return _place()[1]
		Value.TYPE:
			return _place()[0]
		Value.FAME:
			return _visits.own_words(one, 10)
		Value.STAR:
			return int(_place()[0] == Who.CUSTOMER and int(one.job) == Gen5Avenue.Job.STAR)
		Value.SONG:
			return of.of_rank(11)
		Value.FULL:
			return int(of.has(Gen5Avenue.Unlock.FULL))
		Value.RANK_TITLE:
			return of.of_rank(6) - FIRST_TITLE
		Value.SHOPS:
			return of.count(Who.KEEPER)
	return _of_many(what)


func _of_many(what: int) -> Variant: ## The questions that there are one of for each shop, or for an assistant.
	var of: Gen5Avenue = avenue()
	if what in range(Value.OFFERS, Value.THERE):
		return int(of.offers(OFFERED[what - Value.OFFERS] as Gen5Avenue.Shop))
	if what in range(Value.THERE, Value.OFFICE):
		return int(not of.person(Who.KEEPER, what - Value.THERE).is_empty())
	if what in range(Value.KEEPER_ACTOR, Value.KEEPER_SIZE):
		return Gen5FieldPuzzleAvenue.IDS[Who.KEEPER] + what - Value.KEEPER_ACTOR
	if what in range(Value.KEEPER_SIZE, Value.STAR):
		var keeper: Dictionary = of.person(Who.KEEPER, what - Value.KEEPER_SIZE)
		return of.store(keeper, 5) if not keeper.is_empty() else 0
	if what in range(Value.GUIDE_GENDER, Value.FAME):
		var role: int = 0 if what in [Value.GUIDE_GENDER, Value.GUIDE] else 2
		var at: int = of.people(Who.ASSISTANT).find_custom(func(one: Variant) -> bool: return one != null and int(one.role) == role)
		if what in [Value.GUIDE, Value.DECORATOR]:
			return at if at >= 0 else null
		return int(of.person(Who.ASSISTANT, at).get("gender", 0))
	return 0


func get_avenue_get_script_value(values: PackedInt32Array) -> int:
	avenue()
	return _talk.line(values[0], _current(), host.names)


func do_avenue_set_word(values: PackedInt32Array) -> void:
	var one: Dictionary = {}
	if values[1] == CURRENT:
		one = _current()
	elif values[1] != NO_ONE:
		one = avenue().person(values[1] as Who, values[2])
	avenue()
	host.names[values[3]] = _talk.word(values[0] as Gen5AvenueTalk.Word, one)


func do_word_load_join_avenue_name(values: PackedInt32Array) -> void:
	host.names[values[0]] = avenue().record.name


func get_avenue_make_data(values: PackedInt32Array) -> int:
	var one: Dictionary = _current()
	var place: Array[int] = _place()
	match values[0]:
		1:
			var hired: int = avenue().hire(one)
			street().refresh()
			return maxi(hired, 0)
		2:
			avenue().change_shop(one)
			one["blocked"] = true
			street().rebuild()
			street().bring_player_to(place[1])
			host.target = field.actor(Gen5FieldPuzzleAvenue.IDS[Who.KEEPER] + place[1])
			return place[1]
	var opened: int = avenue().open_shop(one)
	street().rebuild()
	return maxi(opened, 0)


func do_avenue_remove_person(values: PackedInt32Array) -> void: ## For good, or only out of sight.
	var place: Array[int] = _place() if values[1] == NO_ONE else ([values[1], values[2]] as Array[int])
	if place.is_empty():
		return
	street().take_away(place[0] as Who, place[1])
	if values[0] == 0:
		avenue().remove(place[0] as Who, place[1])


func do_avenue_recreate_people(values: PackedInt32Array) -> void:
	if values[0] < Gen5Avenue.KEEPERS:
		street().put_person(Who.KEEPER, values[0], true)
	elif values[0] == EVERY_ASSISTANT:
		for index: int in Gen5Avenue.ASSISTANTS:
			street().put_person(Who.ASSISTANT, index, true)


func get_avenue_add_record_person(values: PackedInt32Array) -> int: ## An assistant comes, also into the street.
	var id: int = Gen5FieldPuzzleAvenue.IDS[Who.ASSISTANT] + values[0]
	if field.actor(id) == null and not avenue().person(Who.ASSISTANT, values[0]).is_empty():
		street().add_person(Who.ASSISTANT, values[0])
	return id


func do_avenue_add_entry_or_record(values: PackedInt32Array) -> void:
	avenue().add(values[0] as Who, values[1])
	street().refresh()


func get_avenue_add_shop_experience(values: PackedInt32Array) -> Array:
	var keeper: Dictionary = avenue().person(Who.KEEPER, values[0])
	var grown: Gen5Avenue.Growth = avenue().improve(keeper, values[1])
	if grown == Gen5Avenue.Growth.LOOK:
		street().rebuild()
	return [grown, int(keeper.store.level)]


func get_avenue_add_popularity(values: PackedInt32Array) -> Array:
	var gain: Gen5Avenue.Gain = avenue().please(values[0])
	return [gain, int(avenue().record.rank)]


func do_avenue_save_shop_id(_values: PackedInt32Array) -> void:
	_current()["shop"] = int(_current().store.id)


func do_avenue_hide_actors(values: PackedInt32Array) -> void:
	street().hide(values[0] as Gen5FieldPuzzleAvenue.Hide, host.target)


func get_avenue_raffle_shop_item(values: PackedInt32Array) -> Array: ## What it is and which prize; nothing after the last one.
	var won: int = Gen5AvenueShop.drawn(avenue(), _current(), values[0])
	return [Gen5AvenueShop.worth(avenue(), _current(), values[0], won) if won < Gen5Avenue.PRIZES else null, won + 1]


func do_avenue_mark_raffled(_values: PackedInt32Array) -> void:
	_current()["raffled"] = true


func get_avenue_set_friendship(values: PackedInt32Array) -> int:
	var mon: Dictionary = state.party[values[0]]
	if int(mon.friendship) == MOST_HAPPY:
		return 0
	mon["friendship"] = values[1]
	return 1


func get_avenue_raise_level(values: PackedInt32Array) -> int:
	var mon: Dictionary = state.party[values[0]]
	if int(mon.level) >= 100:
		return 0
	mon["exp"] = Gen4Mon.exp_for_level(field.data, int(mon.species), mini(int(mon.level) + values[1], 100))
	Gen4Mon.calculate_stats(field.data, mon)
	return 1


func get_avenue_change_effort_value(values: PackedInt32Array) -> int:
	var mon: Dictionary = state.party[values[0]]
	var stat: int = values[1] % STATS
	var change: int = signed(values[2]) * (1 if values[1] < STATS else -1)
	var others: int = 0
	for index: int in STATS:
		others += int(mon.evs[index]) if index != stat else 0
	var trained: int = effort(int(mon.evs[stat]), others, change)
	if trained < 0:
		return 0
	mon.evs[stat] = trained
	Gen4Mon.refresh_stats(field.data, mon)
	return 1


static func effort(value: int, others: int, change: int) -> int: ## -1 when nothing would change.
	if change < 0:
		return maxi(value + change, 0) if value > 0 else -1
	if value >= MOST_EFFORT.x or value + others >= MOST_EFFORT.y:
		return -1
	return mini(mini(value + change, MOST_EFFORT.x), MOST_EFFORT.y - others)


func get_avenue_shorten_egg_steps(values: PackedInt32Array) -> int:
	var mon: Dictionary = state.party[values[1]]
	if not mon.get("egg", false):
		return EGG_LEFT
	var won: int = Gen5AvenueShop.drawn(avenue(), _current(), values[0])
	var rate: int = Gen5AvenueShop.worth(avenue(), _current(), values[0], won) if won < Gen5Avenue.PRIZES else 0
	mon["friendship"] = maxi(0, int(mon.friendship) - int(Gen4Mon.record(field.data, int(mon.species)).egg_cycles) * rate / 100)
	return mon.friendship


func do_avenue_set_shop_flag(_values: PackedInt32Array) -> void:
	Gen5AvenueShop.mark(_current(), 0)


func do_avenue_pay_and_set_shop_flag(values: PackedInt32Array) -> void:
	host.names[PAID] = str(values[0] * 10)
	Gen5AvenueShop.pay(state, _current(), values[0] * 10, values[1])


func get_avenue_get_person_visit(values: PackedInt32Array) -> Array:
	var keeper: Dictionary = avenue().person(Who.KEEPER, values[0])
	var out: Dictionary = _visits.visit(_current(), keeper)
	return [int(out.found), out.message, out.keeper_message, out.points]


func get_avenue_visit(values: PackedInt32Array) -> Array:
	var one: Dictionary = _current()
	avenue()
	match values[1]:
		Visit.CHECK:
			return _visits.mood(one, values[0])
		Visit.SCALE:
			return [_visits.scaled(values[0])]
		Visit.ACCEPT:
			return [int(_visits.accepts(one))]
		Visit.MESSAGE:
			return [_visits.says(one, values[0] != 0)]
		Visit.BEGIN:
			_visits.begin(one, values[0])
		Visit.MEET:
			_visits.meet(values[0])
	return []


func get_avenue_check_rank100_unlock(_values: PackedInt32Array) -> int:
	return int(avenue().check_top())


func cmd_avenue_name_entry(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## A name left out is the first one again.
	var what: String = NAMES[mini(values[0], NAMES.size() - 1)]
	var before: String = avenue().record[what] if values[0] < 2 else avenue().own(values[0] - 1 as Gen5Avenue.Own)
	field.ask({"kind": "screen", "screen": "naming", "what": "avenue_%s" % what, "text": before if values[1] != 0 else "",
			"most": NAME_LENGTHS[mini(values[0], NAMES.size() - 1)]}, func(answer: Variant) -> void:
		if answer != null and str(answer) != "":
			avenue().name_it(what, str(answer))
		elif values[0] == 0:
			avenue().name_it(what, host.word(&"locations", Gen5Avenue.NAME)))
	return hold(func() -> bool: return not field.asking)


func get_avenue_get_npc_value(values: PackedInt32Array) -> int:
	var row: int = values[0] - Gen5FieldPuzzleAvenue.FIRST_LOCAL
	var of := func(column: int) -> int: return avenue().cell(Table.ANSWERS, avenue().cell(Table.LOCALS, row, 9), column)
	var what: int = values[1]
	match what:
		Local.ACTOR:
			return host.target.id
		Local.INDEX:
			return host.target.id - Gen5FieldPuzzleAvenue.FIRST_LOCAL
		Local.QUESTION:
			return of.call(5)
		Local.CHOICES:
			return of.call(6)
		Local.ROW:
			return avenue().cell(Table.LOCALS, row, 9)
	if what >= Local.SAYS:
		return of.call(what - Local.SAYS)
	if what >= Local.RUMOR:
		return int(of.call(what - Local.RUMOR + QUESTIONS_AT)) + RUMORS
	return of.call(what - Local.CHOICE + QUESTIONS_AT)


func do_avenue_set_npc_word(values: PackedInt32Array) -> void:
	var row: int = avenue().cell(Table.LOCALS, values[0], 9)
	host.names[values[2]] = avenue().text(avenue().cell(Table.ANSWERS, row, values[1] + QUESTIONS_AT))


func get_avenue_describe_occupant(values: PackedInt32Array) -> int: ## Only other players tell something about themselves.
	return TELLS.get(values[1], 0)


func get_avenue_get_goods_value(values: PackedInt32Array) -> Variant:
	if values[1] != 0:
		return null
	return avenue().cell(Table.GOODS, Gen5AvenueShop.row_of(avenue(), _current(), values[0]), 8 + int(int(_current().gender) != 0))


func do_avenue_set_own_value(values: PackedInt32Array) -> void:
	var of: Gen5Avenue = avenue()
	var value: int = values[1]
	if values[0] < Own.SHOP:
		of.record.own.answers[values[0]] = value
		return
	match values[0]:
		Own.SHOP:
			of.record.own["shop"] = of.find_shop(value as Gen5Avenue.Shop, 0, of.variant())
		Own.CEILING:
			of.record["ceiling"] = value
		Own.CLOSED:
			of.record["open"] = value == 0
			if value == 0 and street() != null:
				street().refresh()
		Own.TOLD:
			of.unlock(value as Gen5Avenue.Unlock)
		Own.MARK:
			of.record["mark"] = value
		Own.EVENT:
			if street() != null and street().outside():
				street().line_up()
		Own.BUBBLES:
			field.put({"kind": "avenue_bubbles", "on": value != 0})
		Own.TARGET:
			host.target = field.actor(value)


func get_avenue_get_own_value(values: PackedInt32Array) -> Variant:
	var of: Gen5Avenue = avenue()
	if values[0] < Own.SHOP:
		return int(of.record.own.answers[values[0]])
	match values[0]:
		Own.SHOP:
			return of.own_shop()
		Own.CEILING:
			return int(of.record.ceiling)
		Own.PROMOTION:
			return int(int(of.record.promotion) >= 0)
		Own.NEWS:
			return of.waiting()
		Own.MARK:
			return int(of.record.mark)
		Own.NURSERY:
			return int(of.has(Gen5Avenue.Unlock.NURSERY))
		Own.FULL:
			return int(of.is_full())
		Own.ALL_BEST:
			return int(of.all_best())
	return null


func cmd_avenue_show_records(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Only the player's: nobody else brought any.
	var pages: Array[Dictionary] = []
	for page: int in PAGES.size():
		var sum: int = 0
		for id: int in PAGES[page]:
			sum += Gen5Counts.of(state, id)
		if page == PAGES.size() - 1:
			sum = Gen5Medals.count(state, Gen5Medals.Count.OBTAINED, [])
		pages.append({"title": avenue().text(RECORD_PAGE + page), "people": [{"name": state.player_name, "value": sum}]})
	return ask({"kind": "screen", "screen": "avenue_records", "page": values[0], "pages": pages}, [values[1]])


func cmd_avenue_open_shop(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var into: Array[int] = [values[3], values[4], values[5], values[6], values[7]]
	match values[0]:
		Page.CHOOSE:
			return _choose(values[1], into)
		Page.ORDER:
			return _order(values[1], into[0])
	var shop := Gen5AvenueShop.new(avenue(), _current())
	field.ask({"kind": "screen", "screen": "avenue_shop", "shop": shop, "side": values[2]}, func(answer: Variant) -> void:
		var chosen: Dictionary = shop.goods[int(answer)] if answer != null else {}
		_answer(into, [chosen.kind, chosen.item, chosen.count, chosen.id, chosen.price / 10] if not chosen.is_empty() else [CANCELLED, 0, 0, 0, 0]))
	return hold(func() -> bool: return not field.asking)


func _answer(into: Array[int], values: Array) -> void:
	for index: int in into.size():
		host.set_variable(into[index], values[index])


func _listed(who: Who) -> Array[Dictionary]: ## The shops from the far end on, as the page shows them.
	var out: Array[Dictionary] = []
	for index: int in avenue().people(who).size():
		var one: Dictionary = avenue().person(who, index)
		if not one.is_empty():
			var words: Dictionary = {1: str(index + 1), 4: "%02d" % int(one.year), 5: str(int(one.month)), 6: str(int(one.day))}
			var about: int = ABOUT + Gen5AvenueTalk.BY_ROLE[int(one.get("role", 0))]
			if who == Who.KEEPER:
				words.merge({1: _talk.word(Gen5AvenueTalk.Word.KIND, one), 2: str(int(one.store.level) + 1)}, true)
				about = ABOUT_SHOP + avenue().store(one, 0)
			var name: String = _talk.shop_name(one, int(one.store.id)) if who == Who.KEEPER else one.name
			out.append({"at": index, "name": name, "look": int(one.look), "about": Gen4Text.filled(field.line(Gen5AvenueShop.BANK, about), words)})
	if who == Who.KEEPER:
		out.reverse()
	return out


func _page_text(message: int) -> String:
	return field.line(Gen5AvenueShop.BANK, message)


func _choose(purpose: int, into: Array[int]) -> bool:
	var asked: Vector2i = REPLACED[mini(purpose, REPLACED.size() - 1)]
	var people: Array[Dictionary] = _listed(Who.ASSISTANT if purpose < 2 else Who.KEEPER)
	field.ask({"kind": "screen", "screen": "avenue_people", "people": people, "question": _page_text(asked.x), "done": _page_text(asked.y)},
			func(answer: Variant) -> void:
		_answer(into, [0, 0, 0, people[int(answer)].at, 0] if answer != null else [CANCELLED, 0, 0, 0, 0]))
	return hold(func() -> bool: return not field.asking)


func _order(purpose: int, into: int) -> bool: ## The page answers with the rows as they lie then.
	var who: Who = Who.ASSISTANT if purpose == 0 else Who.KEEPER
	var texts: Array = ORDERED[mini(purpose, 1)].map(_page_text)
	var people: Array[Dictionary] = _listed(who)
	field.ask({"kind": "screen", "screen": "avenue_order", "people": people, "hint": texts[0], "question": texts[1], "done": texts[2]},
			func(answer: Variant) -> void:
		var changed: bool = answer is Array and _rearrange(who, people, answer)
		host.set_variable(into, int(changed)))
	return hold(func() -> bool: return not field.asking)


func _rearrange(who: Who, people: Array[Dictionary], rows: Array) -> bool:
	var order: Array = range(avenue().people(who).size())
	for index: int in rows.size():
		order[people[index].at] = people[int(rows[index])].at
	var changed: bool = avenue().swap(who, order)
	if changed and who == Who.KEEPER:
		street().rebuild()
	return changed
