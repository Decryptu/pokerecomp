class_name Gen5SramAvenue
extends RefCounted
## Join Avenue in the save of a sequel: those who run its shops, its customers, its assistants, and its own words and rank.

const VERSIONS: Array[int] = [21, 20, 23, 22] ## The cartridges' numbers in [constant Gen5Avenue.VERSIONS]' order.
const PROFILE: Dictionary = {"trainer": [0x24, 2], "look": [0x2A, 2]}
const NAME: int = 7
const GREETING_AT: int = 0x10
const PHRASE: int = 8
const VERSION_AT: int = 0x20
const LANGUAGE_AT: int = 0x21
const ENGLISH: int = 2
const GENDER_AT: int = 0x22
const KEEPERS_AT: int = 0xAAC
const KEEPER: int = 0xC4
const KEEPER_FIELDS: Dictionary = {
	"shop": [0x2E, 2], "raffled": [0xA0, 2], "year": [0xA3, 1], "month": [0xA4, 1], "day": [0xA5, 1], "wish": [0xAB, 1], "seed": [0xC0, 4],
}
const STORE: Dictionary = {"level": [0xAD, 1], "points": [0xAE, 2], "sold": [0xB0, 4], "id": [0xB4, 2]}
const NO_STORE: int = 0xFFFF
const BLOCKED_AT: int = 0xA9
const CUSTOMERS_AT: int = 0x62C
const CUSTOMER: int = 0x60
const CUSTOMER_FIELDS: Dictionary = {
	"job": [0x4E, 1], "raffled": [0x4F, 1], "wish": [0x52, 2], "year": [0x57, 1], "month": [0x58, 1], "day": [0x59, 1], "shop": [0x5A, 2], "seed": [0x5C, 4],
}
const ASSISTANTS_AT: int = 0x10CC
const ASSISTANT: int = 0x58
const ASSISTANT_FIELDS: Dictionary = {
	"role": [0x2E, 1], "year": [0x30, 1], "month": [0x31, 1], "day": [0x32, 1], "raffled": [0x33, 1], "seed": [0x54, 4],
}
const WORDS_AT: Dictionary[Gen5Avenue.Who, Array] = {Gen5Avenue.Who.KEEPER: [0x80, 0x90], Gen5Avenue.Who.CUSTOMER: [0x2C, 0x3C], Gen5Avenue.Who.ASSISTANT: [0x34, 0x44]}
const VISITORS_AT: int = 8
const VISITORS: int = 8
const PLAYER_AT: int = 0x122C
const ANSWERS_AT: int = PLAYER_AT + 0x60
const INFO_AT: int = 0x12F4
const INFO: Dictionary = {"points": [0xD4, 4], "rank": [0xD8, 2], "ceiling": [0xDA, 2], "seed": [0xE4, 4]}
const TITLE_AT: int = 0x2A
const CALLED: int = 21
const BITS_AT: int = INFO_AT + 0xDC
const BITS: Dictionary[String, int] = {"filled": 0, "star_checked": 12, "mark": 13}
const CLOSED: int = 1
const UNLOCKED_BITS: Array[int] = [2, 3, 6, 4, 5, 14, 16, 18] ## By [enum Gen5Avenue.Unlock], from 1.
const PENDING_BITS: Array[int] = [7, 8, 11, 9, 10, 15, 17, 19]
const MET_AT: int = INFO_AT + 0x54
const MET: int = 32
const NOBODY: int = 0xFFFFFFFF
const PROMOTION_AT: int = INFO_AT + 0xE8

var _block: Gen5SramBlock
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_block = parts.block("avenue")
	_writing = parts.writing


func run(extra: Dictionary) -> void:
	if _writing and not extra.has(Gen5Avenue.RECORD):
		return
	var kept: Dictionary = extra.get_or_add(Gen5Avenue.RECORD, {})
	_people(kept, "keepers", Gen5Avenue.Who.KEEPER, KEEPERS_AT, KEEPER, KEEPER_FIELDS, Gen5Avenue.KEEPERS)
	_people(kept, "customers", Gen5Avenue.Who.CUSTOMER, CUSTOMERS_AT, CUSTOMER, CUSTOMER_FIELDS, Gen5Avenue.CUSTOMERS)
	_people(kept, "assistants", Gen5Avenue.Who.ASSISTANT, ASSISTANTS_AT, ASSISTANT, ASSISTANT_FIELDS, Gen5Avenue.ASSISTANTS)
	var own: Dictionary = kept.get_or_add("own", {})
	_block.number(own, "shop", PLAYER_AT + int(KEEPER_FIELDS["shop"][0]), 2)
	_block.numbers(own, "answers", ANSWERS_AT, Gen5Avenue.ANSWERS)
	_words(own, PLAYER_AT, Gen5Avenue.Who.KEEPER)
	_info(kept)


func clear(places: PackedStringArray) -> void: ## For somebody who was never there.
	for at: int in range(8, _block.bytes.size()):
		_block.bytes[at] = 0
	for row: Array in [[VISITORS_AT, VISITORS], [KEEPERS_AT, Gen5Avenue.KEEPERS], [PLAYER_AT, 1]]:
		for index: int in row[1]:
			_empty(Gen5Avenue.Who.KEEPER, int(row[0]) + index * KEEPER, KEEPER)
	_block.put(CUSTOMERS_AT - 4, 4, Gen5Avenue.CUSTOMERS)
	for index: int in Gen5Avenue.CUSTOMERS:
		_empty(Gen5Avenue.Who.CUSTOMER, CUSTOMERS_AT + index * CUSTOMER, CUSTOMER)
	for index: int in Gen5Avenue.ASSISTANTS:
		_empty(Gen5Avenue.Who.ASSISTANT, ASSISTANTS_AT + index * ASSISTANT, ASSISTANT)
	for index: int in MET:
		_block.put(MET_AT + index * 4, 4, NOBODY)
	var info: Dictionary = {"name": places[Gen5Avenue.NAME] if places.size() > Gen5Avenue.NAME else "", "rank": 1, "seed": randi()}
	_block.text(info, "name", INFO_AT, CALLED)
	_block.put(INFO_AT + TITLE_AT, 2, Gen5Text.EOS)
	_block.fields(info, INFO, INFO_AT)
	_block.put(BITS_AT, 4, 1 << CLOSED)


func _people(kept: Dictionary, list: String, who: Gen5Avenue.Who, from: int, size: int, fields: Dictionary, many: int) -> void:
	var all: Array = kept.get(list, [])
	for index: int in many:
		var at: int = from + index * size
		var held: bool = _block.bytes[at + VERSION_AT] != 0 and _block.peek(at, 2) != 0
		if not _writing:
			all.append(_person(who, at, fields) if held else null)
		elif index >= all.size() or all[index] == null:
			if held:
				_empty(who, at, size)
		else:
			_seat(all[index], who, at, size, fields)
	kept[list] = all


func _person(who: Gen5Avenue.Who, at: int, fields: Dictionary) -> Dictionary:
	var out: Dictionary = {"version": maxi(VERSIONS.find(_block.bytes[at + VERSION_AT]), 0), "gender": _block.bytes[at + GENDER_AT] >> 4, "job": Gen5Avenue.Job.NONE,
		"wish": 0, "shop": 0, "blocked": _block.bytes[at + BLOCKED_AT] & 1 != 0 if who == Gen5Avenue.Who.KEEPER else false}
	_fill(out, who, at, fields)
	out["raffled"] = out["raffled"] != 0
	return out


func _fill(one: Dictionary, who: Gen5Avenue.Who, at: int, fields: Dictionary) -> void:
	_block.text(one, "name", at, NAME)
	_block.text(one, "greeting", at + GREETING_AT, PHRASE)
	_words(one, at, who)
	_block.fields(one, PROFILE, at)
	_block.fields(one, fields, at)
	if who == Gen5Avenue.Who.KEEPER:
		_block.fields(one.get_or_add("store", {}), STORE, at)


func _words(one: Dictionary, at: int, who: Gen5Avenue.Who) -> void:
	for which: int in WORDS_AT[who].size():
		_block.text(one, Gen5Avenue.OWN_KEYS[1 + which], at + int(WORDS_AT[who][which]), PHRASE)


func _seat(one: Dictionary, who: Gen5Avenue.Who, at: int, size: int, fields: Dictionary) -> void:
	if _block.read(at, NAME) != one["name"] or _block.peek(at + int(PROFILE["trainer"][0]), 2) != int(one["trainer"]):
		_empty(who, at, size)
		_block.put(at + LANGUAGE_AT, 1, ENGLISH)
	_fill(one, who, at, fields)
	_block.put(at + VERSION_AT, 1, VERSIONS[int(one["version"])])
	_block.put(at + GENDER_AT, 1, _block.bytes[at + GENDER_AT] & 0xF | int(one["gender"]) << 4)
	if who == Gen5Avenue.Who.KEEPER:
		_block.put(at + BLOCKED_AT, 1, _block.bytes[at + BLOCKED_AT] & ~1 | int(one["blocked"]))


func _empty(who: Gen5Avenue.Who, at: int, size: int) -> void:
	for index: int in size:
		_block.bytes[at + index] = 0
	for ending: int in [GREETING_AT] + WORDS_AT[who] if who != Gen5Avenue.Who.ASSISTANT else []:
		_block.put(at + ending, 2, Gen5Text.EOS)
	if who == Gen5Avenue.Who.KEEPER:
		_block.put(at + int(STORE["id"][0]), 2, NO_STORE)


func _info(kept: Dictionary) -> void:
	_block.text(kept, "name", INFO_AT, CALLED)
	_block.text(kept, "title", INFO_AT + TITLE_AT, CALLED)
	_block.fields(kept, INFO, INFO_AT)
	for name: String in BITS:
		_block.switch(kept, name, BITS_AT, BITS[name], 4)
	var closed: Dictionary = {"closed": not kept.get("open", false)}
	_block.switch(closed, "closed", BITS_AT, CLOSED, 4)
	kept["open"] = not closed["closed"]
	_opened(kept, "unlocked", UNLOCKED_BITS)
	_opened(kept, "pending", PENDING_BITS)
	if not _writing:
		kept["mark"] = int(kept["mark"])
		kept["promotion"] = _block.peek(PROMOTION_AT, 2) if _block.peek(PROMOTION_AT + 2, 2) != 0 else -1
	else:
		_block.put(PROMOTION_AT, 2, maxi(int(kept["promotion"]), 0))
		_block.put(PROMOTION_AT + 2, 2, int(int(kept["promotion"]) >= 0))


func _opened(kept: Dictionary, list: String, places: Array[int]) -> void:
	var all: Array = kept.get_or_add(list, [])
	for index: int in places.size():
		var one: Dictionary = {"on": all.any(func(what: Variant) -> bool: return int(what) == index + 1)}
		_block.switch(one, "on", BITS_AT, places[index], 4)
		if not _writing and one["on"]:
			all.append(index + 1)
