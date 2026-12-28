class_name Gen5SramJourney
extends RefCounted
## The player of a Generation 5 save, with the bag, the money, the clock and all that the story remembers.

const NAME_AT: int = 4
const NAME_LENGTH: int = 8
const OPTIONS: Dictionary = {"text_speed": [0, 4], "sound": [4, 2], "battle_style": [6, 1], "battle_scene": [7, 1], "save_before_wireless": [9, 1]}
const GEAR_BIT: int = 10
const VERSION_AT: int = 0x1F
const TIME_AT: int = 0x24
const SAVED_AT: int = 0x28
const SAVED: Array[Vector2i] = [Vector2i(0, 7), Vector2i(7, 4), Vector2i(11, 5), Vector2i(16, 5), Vector2i(21, 6)] ## The year from 2000, the month, day, hour and minute.
const BAG_ORDER: Array[Gen5Bag.Pocket] = [Gen5Bag.Pocket.ITEMS, Gen5Bag.Pocket.KEY_ITEMS, Gen5Bag.Pocket.MACHINES, Gen5Bag.Pocket.MEDICINE, Gen5Bag.Pocket.BERRIES]
const ASIDE_WORDS: int = 21
const VARS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 318, Gen5Layout.SECOND: 431}
const FLAG_BYTES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 364, Gen5Layout.SECOND: 383}
const BIRTHDAY_AT: int = 0xE
const RIVAL_AT: int = 0xA4
const BOARDS_AT: int = 0xC
const BOARDS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 8, Gen5Layout.SECOND: 12}
const FAVOURITE: Dictionary = {"form": [0, 6], "egg": [6, 1], "gender": [7, 1]}
const GREETINGS: Dictionary = {"greeting": 0x20, "thanks_phrase": 0x32}
const GREETING_LENGTH: int = 9
const MENU_AT: int = 0x45
const MENU_ITEMS: int = 4
const GYMS_AT: int = 0x58
const GYMS: int = 8

var _parts: Gen5SramParts
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_writing = parts.writing


func run(row: Dictionary) -> String: ## What stands in the way, or nothing.
	var extra: Dictionary = row.get_or_add("extra", {})
	_player(row, extra)
	var refusal: String = _bag(row, extra)
	if refusal == "":
		_events(row)
		_misc(row, extra)
		_parts.block("mail").letters(extra, _parts.data.id, 0)
		_birthday(extra)
	return refusal


func _player(row: Dictionary, extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("trainer")
	block.packed(row.get_or_add("options", {}), OPTIONS, 0)
	block.text(row, "player_name", NAME_AT, NAME_LENGTH)
	block.fields(row, {"trainer_id": [0x14, 4], "gender": [0x21, 1]}, 0)
	block.switch(extra, "c_gear", 0, GEAR_BIT, 2)
	if _writing:
		block.put(VERSION_AT, 1, Gen5ScriptProgress.VERSIONS[_parts.data.id])
		var seconds: int = mini(int(row["play_seconds"]), (Gen4SramWorld.MOST_HOURS + 1) * 3600 - 1)
		block.put(TIME_AT, 2, seconds / 3600)
		block.put(TIME_AT + 2, 1, seconds / 60 % 60)
		block.put(TIME_AT + 3, 1, seconds % 60)
	else:
		row["play_seconds"] = block.peek(TIME_AT, 2) * 3600 + block.peek(TIME_AT + 2, 1) * 60 + block.peek(TIME_AT + 3, 1)
	_saved(block, extra)


func _saved(block: Gen5SramBlock, extra: Dictionary) -> void:
	var date: Array = extra.get(Gen5SaveReport.LAST_SAVED, [])
	if not _writing:
		date = SAVED.map(func(part: Vector2i) -> int: return block.peek(SAVED_AT, 4) >> part.x & (1 << part.y) - 1)
		date[0] += 2000
		extra[Gen5SaveReport.LAST_SAVED] = date
	elif not date.is_empty():
		var word: int = 0
		for part: int in SAVED.size():
			word |= (int(date[part]) - (2000 if part == 0 else 0)) << SAVED[part].x
		block.put(SAVED_AT, 4, word)


func _bag(row: Dictionary, extra: Dictionary) -> String:
	var block: Gen5SramBlock = _parts.block("bag")
	var pockets: Array = row.get("bag", []) if _writing else range(Gen5State.BAG_POCKETS).map(func(_pocket: int) -> Array: return [])
	var at: int = 0
	for pocket: int in BAG_ORDER:
		var size: int = Gen4Bag.size_of(_parts.data, pocket)
		if (pockets[pocket] as Array).size() > size:
			return "pocket %d of the bag holds more than a cartridge's" % (pocket + 1)
		Gen4SramWorld.pocket_at(block, at, size, pockets[pocket])
		at += size * 4
	row["bag"] = pockets
	if _parts.later:
		_aside(block, at, pockets, extra)
	return ""


func _aside(block: Gen5SramBlock, at: int, pockets: Array, extra: Dictionary) -> void: ## The Free Space: a bit for each item, so that the order is the bag's.
	var kept: Dictionary = {"items": extra.get(Gen5Bag.SET_ASIDE, [])}
	if not _writing:
		block.marks(kept, "items", at, ASIDE_WORDS * 32)
		var marked: Array = kept["items"]
		kept["items"] = []
		for pocket: Array in pockets:
			kept["items"].append_array(pocket.map(func(stack: Array) -> int: return stack[0]).filter(func(item: int) -> bool: return item in marked))
		extra[Gen5Bag.SET_ASIDE] = kept["items"]
		return
	kept["items"] = (kept["items"] as Array).map(func(item: Variant) -> int: return int(item))
	block.marks(kept, "items", at, ASIDE_WORDS * 32)


func _events(row: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("events")
	var at: int = VARS[_parts.family] * 2
	var size: int = FLAG_BYTES[_parts.family]
	block.numbers(row, "vars", 0, VARS[_parts.family], 2)
	if _writing:
		block.put_raw(at, Marshalls.base64_to_raw(str(row["flags"])).slice(0, size))
	else:
		row["flags"] = Marshalls.raw_to_base64(block.raw(at, size))


func _misc(row: Dictionary, extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("misc")
	var shift: int = _parts.shift()
	block.fields(row, {"money": [0, 4], "badges": [4, 4]}, 0)
	block.fields(extra, {"thanked": [0x18, 4], "passersby": [0x1C, 4]}, shift)
	block.listed(extra, "keyboards", BOARDS_AT, BOARDS[_parts.family])
	_favourite(block, extra)
	var phrases: Dictionary = extra.get_or_add(Gen5ScriptScreens.PHRASES, {})
	for which: String in GREETINGS:
		block.text(phrases, which, int(GREETINGS[which]) + shift, GREETING_LENGTH)
	var menu: Dictionary = extra.get_or_add("menu_items", {})
	for item: int in MENU_ITEMS:
		if _writing or block.bytes[MENU_AT + shift] >> item * 2 & 3 != 0:
			block.bits(menu, str(item), MENU_AT + shift, item * 2, 2, 1)
	_parties(block, GYMS_AT + shift, extra)
	if _parts.later:
		_parts.block("met").text(row, "rival_name", RIVAL_AT, NAME_LENGTH)


func _favourite(block: Gen5SramBlock, extra: Dictionary) -> void:
	if block.peek(8, 2) == 0 and not (_writing and extra.has("favourite")):
		return
	var kept: Dictionary = extra.get_or_add("favourite", {})
	block.number(kept, "species", 8, 2)
	for name: String in FAVOURITE:
		block.bits(kept, name, 10, FAVOURITE[name][0], FAVOURITE[name][1], 1)
	kept["egg"] = bool(kept["egg"])


func _parties(block: Gen5SramBlock, at: int, extra: Dictionary) -> void: ## Who won each badge.
	var kept: Dictionary = extra.get_or_add("gym_parties", {})
	for gym: int in GYMS:
		var here: int = at + gym * Gen4State.MOST_PARTY * 2
		var team: Array = kept.get(str(gym), [])
		if _writing:
			for slot: int in Gen4State.MOST_PARTY:
				block.put(here + slot * 2, 2, int(team[slot]) if slot < team.size() else 0)
			continue
		team = range(Gen4State.MOST_PARTY).map(func(slot: int) -> int: return block.peek(here + slot * 2, 2)).filter(func(species: int) -> bool: return species != 0)
		if not team.is_empty():
			kept[str(gym)] = team


func _birthday(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("date")
	if _writing and not extra.has("birthday") or not _writing and block.bytes[BIRTHDAY_AT] == 0:
		return
	block.numbers(extra, "birthday", BIRTHDAY_AT, 2)
