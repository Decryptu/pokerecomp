class_name Gen5SramHalls
extends RefCounted
## What a Generation 5 save keeps of its battle facilities: the subway, the Battle Test and, in the sequels, the tournament, the tower and
## the keys, and those who come back to fight.

const POINTS_AT: int = 0
const FLAGS_AT: int = 4
const LINES: int = 9
const BY_LINE: Dictionary = {"streaks": 8, "best": 0x1A, "stages": 0x2C}
const PLAY: Dictionary = {"mode": [2, 4], "box": [9, 1]}
const PARTNER_SHIFT: int = 6
const ROUND_AT: int = 2
const SLOTS_AT: int = 8
const SLOTS: int = 4
const TRAINERS_AT: int = 0xC
const TRAINERS: int = 14
const PARTNER_AT: int = 0x28
const PARTNER_SETS_AT: int = 4
const PARTNER_FACES_AT: int = 8
const TEST_TEAM: int = 4
const CUPS_AT: int = 0x5C
const MET_AT: int = CUPS_AT + 0x3A
const MET: int = 64
const LAST_AT: int = CUPS_AT + 0x42
const VISIT: Dictionary = {"seed": [0, 4], "healed": [0x18, 4], "done": [0x1C, 1], "floor": [0x1D, 1], "room": [0x1E, 1], "money": [0x24, 4]}
const BEATEN_AT: int = 4
const PROGRESS_AT: Array[int] = [0x20, 0x1F] ## By city.
const KEYS_AT: int = 0x28
const KEY_LISTS: Array[String] = ["won", "usable"]
const KEYS: int = 5
const KEY_WORDS_AT: Array[int] = [8, 13] ## In words, in the table that hides them.
const CHOICES_AT: int = 0x50
const CHOICES: Array[int] = [3, 2, 3] ## By [enum Gen5Keys.Setting], as is the next.
const CHOICE_WORDS_AT: Array[int] = [2, 0, 5]
const SEED_AT: int = 0x5C
const STRANGER_AT: int = 0xB4
const COUNTS: int = 8
const STRANGER: Dictionary = {"meeting": [0x10, 1], "species": [0x12, 2]}
const STRANGER_BITS_AT: int = 0x11
const STRANGER_BITS: Dictionary[String, int] = {"today": 0, "named": 1, "met": 2}
const GIVEN: Array[int] = [546, 548, 530, 450] ## Cottonee, Petilil, Excadrill and Hippowdon.
const GIVEN_SIZE: int = 0x20
const GIVEN_NAME: int = 11

var _parts: Gen5SramParts
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_writing = parts.writing


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	_subway(extra, int(row["gender"]) == 0)
	_test(extra)
	if _parts.later:
		_tournament(extra.get_or_add("tournament", {}))
		_tower(extra.get_or_add(Gen5Tower.RECORD, {}))
		_keys(extra)
		_stranger(extra.get_or_add(Gen5CallBook.RECORD, {}))
		_given(extra.get_or_add("given_away", {}))


func _subway(extra: Dictionary, boy: bool) -> void:
	var block: Gen5SramBlock = _parts.block("subway")
	block.number(extra, "battle_points", POINTS_AT, 2)
	var kept: Dictionary = extra.get_or_add("subway", {})
	block.number(kept, "flags", FLAGS_AT, 4)
	for name: String in BY_LINE:
		block.numbers(kept, name, BY_LINE[name], LINES, 2)
	_play(kept.get_or_add("play", {}), _parts.block("subway_play"))
	if not _writing and kept["play"].has("partner"):
		kept["play"]["partner"]["number"] = Gen5Subway.first_partner(boy) + int(kept["play"]["partner"]["index"])


func _play(kept: Dictionary, block: Gen5SramBlock) -> void:
	block.switch(kept, "kept", 0, 1, 2)
	if not kept.get("kept", false):
		return
	block.packed(kept, PLAY, 0)
	block.number(kept, "round", ROUND_AT)
	block.numbers(kept, "slots", SLOTS_AT, SLOTS)
	block.numbers(kept, "trainers", TRAINERS_AT, TRAINERS, 2)
	if not _writing:
		kept["box"] = kept["box"] != 0
		kept["slots"] = kept["slots"].slice(0, Gen5Subway.TEAM[Gen5Subway.kind(kept["mode"])])
	if not Gen5Subway.has_partner(int(kept["mode"])):
		return
	var partner: Dictionary = kept.get("partner", {}) if _writing else {}
	if _writing and partner.is_empty():
		return
	block.bits(partner, "index", 0, PARTNER_SHIFT, 3, 2)
	block.switch(partner, "spares", 0, 0, 2)
	block.number(partner, "trainer_id", PARTNER_AT, 4)
	block.numbers(partner, "sets", PARTNER_AT + PARTNER_SETS_AT, 2, 2)
	block.numbers(partner, "personalities", PARTNER_AT + PARTNER_FACES_AT, 2, 4)
	kept["partner"] = partner


func _test(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("trial_house")
	if not _writing:
		if block.bytes[0] != 0:
			var team: Array = range(TEST_TEAM).map(func(place: int) -> Dictionary:
				return {"species": block.peek(4 + place * 4, 2), "form": block.bytes[6 + place * 4], "sex": block.bytes[7 + place * 4]})
			extra["trial_house"] = {"last": {"doubles": block.bytes[1] != 0, "points": block.peek(2, 2),
				"team": team.filter(func(mon: Dictionary) -> bool: return mon["species"] != 0)}}
		return
	var last: Dictionary = (extra.get("trial_house", {}) as Dictionary).get("last", {})
	if last.is_empty():
		return
	block.put(0, 1, 1)
	block.put(1, 1, int(last["doubles"]))
	block.put(2, 2, int(last["points"]))
	for place: int in TEST_TEAM:
		var mon: Dictionary = last["team"][place] if place < last["team"].size() else {}
		block.put(4 + place * 4, 2, int(mon.get("species", 0)))
		block.put(6 + place * 4, 1, int(mon.get("form", 0)))
		block.put(7 + place * 4, 1, int(mon.get("sex", 0)))


func _tournament(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("trial_house")
	block.listed(kept, "wins", CUPS_AT, Gen5Tournament.RECORDS, 2)
	block.marks(kept, "met", MET_AT, MET)
	if not _writing or kept.has("last"):
		block.numbers(kept, "last", LAST_AT, 3, 2)


func _tower(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("keys")
	block.fields(kept, VISIT, 0)
	block.numbers(kept, "beaten", BEATEN_AT, KEYS, 4)
	var progress: Array = kept.get("progress", []) if _writing else [0, 0]
	for city: int in progress.size():
		if _writing:
			block.put(PROGRESS_AT[city], 1, int(progress[city]))
		else:
			progress[city] = block.bytes[PROGRESS_AT[city]]
	kept["progress"] = progress


func _keys(extra: Dictionary) -> void: ## Each number is crossed with one of the game's own and with the seed.
	var block: Gen5SramBlock = _parts.block("keys")
	var words: PackedByteArray = Gen5Tables.of(_parts.data.gen4_files(), &"key_words")
	var kept: Dictionary = extra.get_or_add(Gen5Keys.RECORD, {"won": [], "usable": [], "city": 0, "chamber": 0})
	for which: int in KEY_LISTS.size():
		var owned: Array = kept[KEY_LISTS[which]]
		for key: int in KEYS:
			var at: int = KEYS_AT + (which * KEYS + key) * 4
			if not _writing and _word(block, words, KEY_WORDS_AT[which] + key) == block.peek(at, 4):
				owned.append(key)
			elif _writing and owned.any(func(one: Variant) -> bool: return int(one) == key):
				block.put(at, 4, _word(block, words, KEY_WORDS_AT[which] + key))
	_choice(extra, Gen5Keys.DIFFICULTY, block, words, Gen5Keys.Setting.DIFFICULTY)
	_choice(kept, "city", block, words, Gen5Keys.Setting.CITY)
	_choice(kept, "chamber", block, words, Gen5Keys.Setting.CHAMBER)


func _choice(row: Dictionary, name: String, block: Gen5SramBlock, words: PackedByteArray, setting: Gen5Keys.Setting) -> void:
	var at: int = CHOICES_AT + setting * 4
	var usual: int = Gen5Keys.Difficulty.NORMAL if setting == Gen5Keys.Setting.DIFFICULTY else 0
	var held: Array = range(CHOICES[setting]).filter(func(value: int) -> bool: return _word(block, words, CHOICE_WORDS_AT[setting] + value) == block.peek(at, 4))
	var now: int = usual if held.is_empty() else held[0]
	if not _writing:
		row[name] = now
	elif int(row.get(name, usual)) != now:
		block.put(at, 4, _word(block, words, CHOICE_WORDS_AT[setting] + int(row[name])))


func _word(block: Gen5SramBlock, words: PackedByteArray, index: int) -> int:
	return words.decode_u32(index * 4) ^ block.peek(SEED_AT, 4)


func _stranger(kept: Dictionary) -> void: ## And how often each was called.
	var block: Gen5SramBlock = _parts.block("met")
	block.listed(kept, "values", STRANGER_AT, COUNTS)
	var numbers: Dictionary = kept.get("flags", {})
	for person: int in COUNTS:
		var at: int = STRANGER_AT + COUNTS + person
		if not _writing and block.bytes[at] != 0:
			numbers[str(person)] = true
		elif _writing and numbers.has(str(person)) != (block.bytes[at] != 0):
			block.put(at, 1, int(numbers.has(str(person))))
	kept["flags"] = numbers
	block.fields(kept, STRANGER, STRANGER_AT)
	var bits: Dictionary = {"today": kept.has("today"), "named": kept.has("species"), "met": kept.has("met")}
	for name: String in STRANGER_BITS:
		block.switch(bits, name, STRANGER_AT + STRANGER_BITS_AT, STRANGER_BITS[name])
	if _writing:
		return
	if not bits["named"]:
		kept.erase("species")
	for name: String in ["today", "met"]:
		if bits[name]:
			kept[name] = true


func _given(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("traded")
	for which: int in GIVEN.size():
		var at: int = which * GIVEN_SIZE
		var mon: Dictionary = kept.get(str(which), {}) if _writing else {"species": GIVEN[which]}
		if mon.is_empty() or not _writing and block.bytes[at + 0x1A] & 1 == 0:
			continue
		block.fields(mon, {"personality": [0, 4], "ability": [0x1B, 1], "ot_id": [0x1C, 4]}, at)
		block.text(mon, "nickname", at + 4, GIVEN_NAME)
		block.bits(mon, "level", at + 0x1A, 1, 7, 1)
		block.put(at + 0x1A, 1, block.bytes[at + 0x1A] | 1)
		kept[str(which)] = mon
