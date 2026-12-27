class_name Gen4SramJohto
extends RefCounted
## What only the save of HeartGold and SoulSilver has: the Pokégear with its memos and the phone's promises (`save_pokegear.c`), the
## Apricorn Box with its blender (`unk_02031B0C.s`), the Berry Pots and the day's apricorn trees (`save_misc.c`), and the Safari Zone
## (`safari_zone.c`) but for the one that somebody else lent.

const GEAR: Dictionary = {"app": [0, 1]}
const NEAR_AT: int = 1 ## The map is shown near by.
const DIAL_AT: int = 2
const WORD_AT: int = 4
const SKIN: Array[int] = [18, 7] ## First bit and how many.
const CARDS: Array[int] = [25, 2] ## The map's and the radio's, which [Gen4HeartGoldPokegearPage] has behind the phone's.
const MAPS: Array[int] = [27, 2]
const MEMOS_AT: int = 8 ## `MapMarkingsSave`: a map, four signs of four bits, and four words.
const MEMOS: int = 100
const MEMO: int = 12
const NO_SIGN: int = 15
const NUMBERS_AT: int = 0x60C
const PROMISES_AT: int = 0x4B8 ## `PhoneCallPersistentState`: for everybody whether they wait for a battle, whether they hold something, and what.
const PROMISE: int = 4
const PRESENTS_AT: int = 0x12C ## From there on, as the next four.
const SAVINGS: Dictionary = {"savings": [0x140, 4]}
const BOUGHT_AT: int = 0x144
const KENJI_AT: int = 0x146
const TRIGGERS_AT: int = 0x14E
const TRIGGERS: int = 13
const NOBODY: int = 0xFF
const RECENT_AT: int = 0x280 ## Of the block of odds and ends, as the next.
const GREETING_AT: int = 0x2A0 ## `battleGreetingEC`
const TOGEPI: Dictionary = {"togepi": [0x2D8, 4], "togepi_gender": [0x2DC, 1]} ## `togepiEggPersonality`
const TREES: int = 31
const TREE: int = 4
const POTS_AT: int = 0x200
const POT_SIZE: int = 12
const POT: Dictionary = { ## `BerryPot`
	"berry": [0, 1], "stage": [1, 1], "stage_left": [2, 2], "dry_left": [4, 2], "yield": [6, 2], "turns": [8, 1], "moisture": [9, 1], "rating": [10, 1], "mulch": [11, 1],
}
const POTS_TIME_AT: int = 0x230
const DATE: Array[String] = ["year", "month", "day", "weekday", "hour", "minute", "second"]
const CENTURY: int = 2000
const KURT_AT: int = 7 ## Behind how many there are of each colour: how many Kurt has, then their colour.
const BLENDER: Dictionary = {"servings": [9, 1], "start": [0x14, 4], "last": [0x18, 4]}
const BLEND_AT: int = 0x0A
const BLENDS: int = 1 << 15
const JUICE_AT: int = 0x0C
const JUICE: Dictionary = {"value": [0, 2], "mild": [2, 1]}
const FLAVOURS_AT: int = 3
const SINCE_AT: int = 0x1C
const SINCE: int = 30 ## Bits, before those of what was told.
const RECEIVED_AT: int = 0x20
const RECEIVED: int = 3
const RECEIVED_SIZE: int = 0x20
const GIVER: Dictionary = {"trainer_id": [0, 4], "gender": [4, 1], "language": [5, 1], "version": [6, 1]}
const NAME_LENGTH: int = 8

const AREA: int = 122 ## Bytes: which it is, how many objects there are, and four for each.
const LEVELS_AT: int = 0x2DC
const SAFARI: Dictionary = {"waiting": [0x5F8, 1], "since": [0x5FA, 2]}
const UNLOCKED_AT: int = 0x5F9
const NEWS_AT: int = 0x5FF ## In the Pokégear's block: how many areas have somebody new, then which.

var _block: Gen4SramBlock
var _entries: Dictionary


func _init(block: Gen4SramBlock, entries: Dictionary) -> void:
	_block = block
	_entries = entries


func run(extra: Dictionary) -> void: ## What [param extra] has no name for stays as it is.
	_apricorns(extra, _entries["apricorns"])
	if _moves(extra, "juice"):
		_blender(extra.get_or_add("juice", {}), _entries["apricorns"])
	if _moves(extra, "pots"):
		_pots(extra.get_or_add("pots", {"pots": []}))
	if _moves(extra, "picked_trees"):
		_trees(extra.get_or_add("picked_trees", []))
	if _moves(extra, "safari"):
		_safari(extra.get_or_add("safari", {}), int(_entries["safari"]))
	if _moves(extra, "battle_greeting"):
		_greeting(extra, int(_entries["misc"]) + GREETING_AT)
	_block.fields(extra, TOGEPI, int(_entries["misc"]))
	if _moves(extra, "gear"):
		var gear: Dictionary = extra.get_or_add("gear", {})
		_gear(gear, _entries["gear"])
		_promises(gear, int(_entries["gear"]) + PROMISES_AT)
		if _moves(gear, "memos"):
			_memos(gear.get_or_add("memos", {}), int(_entries["gear"]) + MEMOS_AT)
		if _moves(gear, "recent"):
			_recent(gear.get_or_add("recent", [[], [], []]), int(_entries["misc"]) + RECENT_AT)


func _moves(row: Dictionary, name: String) -> bool:
	return not _block.writing or row.has(name)


func _greeting(extra: Dictionary, at: int) -> void: ## A [Gen4Sentence], in the bytes of its own.
	if _block.writing:
		var kept: PackedByteArray = String(extra["battle_greeting"]).hex_decode()
		for index: int in kept.size():
			_block.put(at + index, 1, kept[index])
		return
	var bytes := PackedByteArray()
	for index: int in Gen4Sentence.SIZE:
		bytes.append(_block.peek(at + index, 1))
	extra["battle_greeting"] = bytes.hex_encode()


# --- The Pokégear ----------------------------------------------------------------------------------------------

func _gear(gear: Dictionary, at: int) -> void:
	_block.fields(gear, GEAR, at)
	if _moves(gear, "near"):
		_block.switch(gear, "near", at + NEAR_AT)
	_block.numbers(gear, "dial", at + DIAL_AT, 2)
	if _moves(gear, "skin"):
		_block.bits(gear, "skin", at + WORD_AT, SKIN[0], SKIN[1])
	_block.bits(gear, "maps", at + WORD_AT, MAPS[0], MAPS[1])
	var cards: Dictionary = {"cards": int(gear.get("cards", 0)) >> 1}
	_block.bits(cards, "cards", at + WORD_AT, CARDS[0], CARDS[1])
	if not _block.writing:
		gear["cards"] = int(cards["cards"]) << 1
	_list(gear, "numbers", at + NUMBERS_AT, Gen4HeartGoldPhoneBook.COUNT)


func _list(row: Dictionary, name: String, at: int, most: int) -> void: ## Contacts, ended by nobody.
	var list: Array = row.get(name, [])
	if _block.writing:
		_block.numbers({name: range(most).map(func(index: int) -> int: return int(list[index]) if index < list.size() else NOBODY)}, name, at, most)
		return
	var who: Array = range(most).map(func(index: int) -> int: return _block.peek(at + index, 1))
	row[name] = who.slice(0, who.find(NOBODY) if NOBODY in who else most)


func _memos(all: Dictionary, at: int) -> void: ## One after another, up to the first without a map.
	var maps: Array = all.keys()
	for index: int in MEMOS:
		var here: int = at + index * MEMO
		if _block.writing:
			var map: int = int(maps[index]) if index < maps.size() else 0
			_block.put(here, 2, map)
			_write_memo(all.get(map, Gen4HeartGoldMemos.bare()), here + 2)
		elif _block.peek(here, 2) != 0:
			all[_block.peek(here, 2)] = _read_memo(here + 2)
		else:
			break


func _write_memo(memo: Dictionary, at: int) -> void:
	var signs: int = 0
	for slot: int in Gen4HeartGoldMemos.SLOTS:
		signs |= (int(memo["signs"][slot]) & NO_SIGN) << slot * 4
		_block.put(at + 2 + slot * 2, 2, int(memo["words"][slot]) & Gen4Words.NONE)
	_block.put(at, 2, signs)


func _read_memo(at: int) -> Dictionary:
	var out: Dictionary = Gen4HeartGoldMemos.bare()
	for slot: int in Gen4HeartGoldMemos.SLOTS:
		var number: int = _block.peek(at, 2) >> slot * 4 & NO_SIGN
		var word: int = _block.peek(at + 2 + slot * 2, 2)
		out["signs"][slot] = number if number != NO_SIGN else Gen4HeartGoldMemos.NONE
		out["words"][slot] = word if word != Gen4Words.NONE else Gen4HeartGoldMemos.NONE
	return out


func _promises(gear: Dictionary, at: int) -> void:
	for part: String in ["rematches", "gifts"]:
		if _moves(gear, part):
			_promised(gear.get_or_add(part, {}), at, part == "gifts")
	if _moves(gear, "presents"):
		_presents(gear.get_or_add("presents", []), at + PRESENTS_AT)
	_block.fields(gear, SAVINGS, at)
	if _moves(gear, "bought"):
		_numbered(gear, "bought", at + BOUGHT_AT, Gen4HeartGoldSavings.GOODS)
	if _moves(gear, "kenji_days"):
		_block.bits(gear, "kenji_days", at + KENJI_AT, 0, 7, 1)
	if _moves(gear, "kenji_ready"):
		_block.switch(gear, "kenji_ready", at + KENJI_AT, 7)
	var set_off: Dictionary = {"triggers": (gear.get("triggers", {}) as Dictionary).keys()}
	_numbered(set_off, "triggers", at + TRIGGERS_AT, TRIGGERS)
	if not _block.writing:
		gear["triggers"] = {}
		for which: int in set_off["triggers"]:
			gear["triggers"][which] = 1


func _promised(all: Dictionary, at: int, gifts: bool) -> void: ## `{who: true}` who waits for a battle, or `{who: item}` who holds something.
	for who: int in Gen4HeartGoldPhoneBook.COUNT:
		var here: int = at + who * PROMISE
		var row: Dictionary = {"set": bool(all.get(who, false)), "item": int(all.get(who, 0))}
		_block.switch(row, "set", here, int(gifts))
		if gifts:
			_block.number(row, "item", here + 2, 2)
		if not _block.writing and row["set"]:
			all[who] = row["item"] if gifts else true


func _recent(recent: Array, at: int) -> void: ## Who called last, by group.
	for group: int in Gen4HeartGoldPhoneRings.RECENT.size():
		var called: Dictionary = {"who": recent[group]}
		_list(called, "who", at, Gen4HeartGoldPhoneRings.RECENT[group])
		recent[group] = called["who"]
		at += Gen4HeartGoldPhoneRings.RECENT[group]


func _presents(rows: Array, at: int) -> void:
	for index: int in Gen4HeartGoldSavings.QUEUE:
		var here: int = at + index * 4
		if _block.writing:
			_block.put(here, 2, int(rows[index][0]) if index < rows.size() else 0)
			_block.put(here + 2, 2, int(rows[index][1]) if index < rows.size() else 0)
		elif _block.peek(here + 2, 2) != 0:
			rows.append([_block.peek(here, 2), _block.peek(here + 2, 2)])


func _numbered(row: Dictionary, name: String, at: int, many: int) -> void: ## A list of numbers as a bit each of a 16-bit word.
	var word: int = _block.peek(at, 2)
	if not _block.writing:
		row[name] = range(many).filter(func(index: int) -> bool: return word >> index & 1 != 0)
		return
	word &= ~((1 << many) - 1)
	for index: Variant in row.get(name, []):
		word |= 1 << int(index)
	_block.put(at, 2, word)


# --- The Safari Zone -------------------------------------------------------------------------------------------

func _safari(zone: Dictionary, at: int) -> void:
	_block.fields(zone, SAFARI, at)
	_block.bits(zone, "unlocked", at + UNLOCKED_AT, 0, 6, 1)
	if _moves(zone, "areas"):
		var areas: Array = zone.get_or_add("areas", [])
		for place: int in Gen4SafariAreas.AREAS:
			if place >= areas.size():
				areas.append(Gen4SafariAreas.bare(0))
			_area(areas[place], at + place * AREA)
		_block.numbers(zone, "levels", at + LEVELS_AT, Gen4SafariAreas.NUMBERS)
	var news: Array = zone.get_or_add("news", [])
	var told: int = int(_entries["gear"]) + NEWS_AT
	if _block.writing:
		_block.put(told, 1, news.size())
	for index: int in mini(news.size() if _block.writing else _block.peek(told, 1), Gen4SafariAreas.AREAS):
		if _block.writing:
			_block.put(told + 1 + index, 1, int(news[index]))
		else:
			news.append(_block.peek(told + 1 + index, 1))


func _area(area: Dictionary, at: int) -> void:
	_block.fields(area, {"area": [0, 1]}, at)
	var objects: Array = area["objects"]
	if _block.writing:
		_block.put(at + 1, 1, objects.size())
	for index: int in mini(objects.size() if _block.writing else _block.peek(at + 1, 1), Gen4SafariAreas.MOST_OBJECTS):
		var row: Dictionary = {"row": objects[index] if _block.writing else []}
		_block.numbers(row, "row", at + 2 + index * 4, 4)
		if not _block.writing:
			objects.append(row["row"])


# --- Apricorns and berries -------------------------------------------------------------------------------------

func _apricorns(extra: Dictionary, at: int) -> void:
	var held: Dictionary = extra.get_or_add("apricorns", {})
	for colour: int in Gen4HeartGoldAprijuice.COLOURS:
		if _block.writing:
			_block.put(at + colour, 1, int(held.get(colour, 0)))
		elif _block.peek(at + colour, 1) != 0:
			held[colour] = _block.peek(at + colour, 1)
	var given: Array = extra.get_or_add("kurt", [0, 0])
	for part: int in 2:
		if _block.writing:
			_block.put(at + KURT_AT + 1 - part, 1, int(given[part]))
		else:
			given[part] = _block.peek(at + KURT_AT + 1 - part, 1)


func _blender(juice: Dictionary, at: int) -> void:
	_block.fields(juice, BLENDER, at)
	_juice(juice, at + JUICE_AT)
	_block.bits(juice, "since", at + SINCE_AT, 0, SINCE)
	_block.bits(juice, "told", at + SINCE_AT, SINCE, 2)
	if _block.writing:
		var word: int = 0
		for index: int in juice["blend"].size():
			word |= int(juice["blend"][index]) + 1 << index * 3 | BLENDS
		_block.put(at + BLEND_AT, 2, word)
	else:
		juice["blend"] = []
		for index: int in Gen4HeartGoldAprijuice.IN_BLENDER:
			var colour: int = _block.peek(at + BLEND_AT, 2) >> index * 3 & 7
			if colour != 0:
				juice["blend"].append(colour - 1)
	var received: Array = juice.get_or_add("received", [])
	for index: int in mini(received.size(), RECEIVED) if _block.writing else RECEIVED:
		if not _block.writing:
			received.append({})
		_received(received[index], at + RECEIVED_AT + index * RECEIVED_SIZE)
	while not _block.writing and not received.is_empty() and Gen4HeartGoldAprijuice.strength(received[-1]["flavours"]) == 0:
		received.pop_back()


func _received(row: Dictionary, at: int) -> void: ## Somebody else's juice, and whose.
	_block.fields(row, GIVER, at)
	_block.text(row, "name", at + 8, NAME_LENGTH)
	_juice(row, at + 0x18)


func _juice(row: Dictionary, at: int) -> void:
	_block.fields(row, JUICE, at)
	_block.numbers(row, "flavours", at + FLAVOURS_AT, Gen4HeartGoldAprijuice.FLAVOURS)


func _pots(kept: Dictionary) -> void:
	var at: int = int(_entries["misc"]) + POTS_AT
	var pots: Array = kept["pots"]
	for index: int in Gen4HeartGoldBerryPots.POTS:
		if index >= pots.size():
			pots.append(Gen4BerryGrowth.bare())
		_block.fields(pots[index], POT, at + index * POT_SIZE)
	var date: Dictionary = {}
	var place: int = int(_entries["misc"]) + POTS_TIME_AT
	if _block.writing:
		date = Time.get_datetime_dict_from_unix_time(int(kept["since"]))
		date["year"] = int(date["year"]) - CENTURY
	for index: int in DATE.size():
		_block.number(date, DATE[index], place + index * 4, 4)
	if not _block.writing:
		date["year"] += CENTURY
		kept["since"] = int(Time.get_unix_time_from_datetime_dict(date)) if int(date["month"]) > 0 else 0


func _trees(picked: Array) -> void: ## Whether anything hangs on each, said twice.
	for number: int in TREES:
		var here: int = int(_entries["misc"]) + number * TREE
		if _block.writing:
			var full: int = int(not picked.any(func(one: Variant) -> bool: return int(one) == number))
			_block.put(here, 1, full)
			_block.put(here + 1, 1, full)
		elif _block.peek(here, 1) == 0:
			picked.append(number)
