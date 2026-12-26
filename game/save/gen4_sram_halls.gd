class_name Gen4SramHalls
extends RefCounted
## The round that rests in one of the Battle Frontier's halls, which `BattleFrontierSave` keeps in one place for all of
## them, and which streaks go on. Only the hall the player rests in tells whose round it is.

const HALLS: Dictionary[StringName, int] = {&"platinum": 562, &"heartgold": 275} ## The first of four maps: [constant NAMES].
const NAMES: Array[StringName] = [&"factory", &"hall", &"castle", &"arcade"]
const FLAGS_AT: int = 0x1618 ## Four bytes for each.
const HEARD_INTRO: int = 1
const RESTS: Dictionary[StringName, int] = {&"factory": 1 << 4, &"hall": 1 << 3, &"castle": 1 << 3, &"arcade": 1 << 3}
const EVERY_REST: int = 1 << 1 | 1 << 3 | 1 << 4 ## The Battle Tower's too.
const TRAINERS: int = 14
const FACTORY_HEAD: Dictionary = {"open": [0, 1], "mode": [1, 3]}
const FACTORY_TRAINERS: int = 4
const FACTORY_MONS: Dictionary[String, int] = {"party": 32, "foes": 60}
const FACTORY_TEAM: int = 4
const HALL_HEAD: Dictionary = {"mode": [0, 3]}
const HALL_SLOTS: int = 2
const HALL_LISTS: Dictionary[String, int] = {"trainers": 4, "sets": 32}
const CASTLE_SLOTS: int = 3
const CASTLE_TRAINERS: int = 6
const CASTLE_SETS: int = 84
const CASTLE_MON: Dictionary[String, Array] = {"hp": [34, 2], "status": [60, 4], "item": [76, 2]} ## The first of the party's, and the size of each.
const CASTLE_PP: int = 42
const ARCADE_HEAD: Dictionary = {"mode": [0, 3], "random": [4, 1]}
const ARCADE_LISTS: Dictionary[String, Array] = {"slots": [3, 1], "trainers": [14, 2], "sets": [42, 2]} ## The place, and the size of each.
const ARCADE_SPEED: int = 2
const ARCADE_ITEMS: int = 6

var _block: Gen4SramBlock
var _at: int
var _flags: int
var _here: StringName ## The hall the player is in.


func _init(block: Gen4SramBlock, frontier: int, round_at: int, family: StringName, map: int) -> void:
	_block = block
	_at = frontier + round_at
	_flags = frontier + FLAGS_AT
	var hall: int = map - HALLS[family]
	_here = NAMES[hall] if hall >= 0 and hall < NAMES.size() else &""


func inside() -> bool:
	return _here != &""


func run(memory: Dictionary) -> void:
	for index: int in NAMES.size():
		_block.fields(memory, {"%s_flags" % NAMES[index]: [index * 4, 1]}, _flags)
	var heard: int = _flags + NAMES.find(&"castle") * 4 + HEARD_INTRO
	if not _block.writing:
		memory["castle_heard"] = _block.peek(heard, 1) != 0
	elif memory.has("castle_heard"):
		_block.put(heard, 1, int(memory["castle_heard"]))
	if not inside() or not has_method("_%s" % _here):
		return
	var rests: bool = bool(memory.get(String(_here), {}).get("kept", false)) if _block.writing else _block.peek(_at, 1) & RESTS[_here] != 0
	if rests:
		var round_now: Dictionary = memory.get_or_add(String(_here), {"kept": true})
		_block.fields(round_now, {"battle": [1, 1]}, _at)
		call("_%s" % _here, round_now)
	if _block.writing:
		_block.put(_at, 1, _block.peek(_at, 1) & ~RESTS[_here] | (RESTS[_here] if rests else 0))


func _factory(round_now: Dictionary) -> void:
	_block.packed(round_now, FACTORY_HEAD, _at)
	_block.numbers(round_now, "trainers", _at + FACTORY_TRAINERS, TRAINERS, 2)
	var sizes: Dictionary = {"party": Gen4FrontierFactory.PARTY, "foes": Gen4FrontierFactory.FOES}
	for team: String in FACTORY_MONS:
		var at: int = _at + FACTORY_MONS[team]
		if not _block.writing:
			round_now[team] = range(sizes[team][int(round_now["mode"])]).map(func(_index: int) -> Dictionary: return {})
		for index: int in FACTORY_TEAM:
			var row: Dictionary = round_now[team][index] if index < round_now[team].size() else {}
			var told: Dictionary = row.merged({"personality": row["mon"]["personality"]}) if row.has("mon") else row
			_block.fields(told, {"set": [index * 2, 2], "ivs": [FACTORY_TEAM * 2 + index, 1], "personality": [FACTORY_TEAM * 3 + index * 4, 4]}, at)


func _hall(round_now: Dictionary) -> void:
	_block.packed(round_now, HALL_HEAD, _at)
	for name: String in HALL_LISTS:
		_block.numbers(round_now, name, _at + HALL_LISTS[name], TRAINERS, 2)
	var count: int = 2 if int(round_now["mode"]) == Gen4FrontierBattleHall.Mode.DOUBLE else 1
	if not _block.writing:
		round_now["slots"] = range(count).map(func(slot: int) -> int: return _block.peek(_at + HALL_SLOTS + slot, 1))
		return
	for slot: int in round_now["slots"].size():
		_block.put(_at + HALL_SLOTS + slot, 1, int(round_now["slots"][slot]))


func _castle(round_now: Dictionary) -> void:
	_block.packed(round_now, HALL_HEAD, _at)
	_block.numbers(round_now, "slots", _at + CASTLE_SLOTS, Gen4FrontierCastle.TEAM)
	_block.numbers(round_now, "trainers", _at + CASTLE_TRAINERS, TRAINERS, 2)
	_block.numbers(round_now, "sets", _at + CASTLE_SETS, Gen4FrontierCastle.TEAM, 2)
	if not _block.writing:
		round_now["party"] = range(Gen4FrontierCastle.TEAM).map(func(_index: int) -> Dictionary: return {})
	for index: int in round_now["party"].size():
		var mon: Dictionary = round_now["party"][index]
		for name: String in CASTLE_MON:
			var size: int = CASTLE_MON[name][1]
			_block.number(mon, name, _at + int(CASTLE_MON[name][0]) + index * size, size)
		var pp: int = _at + CASTLE_PP + index * 4
		if _block.writing:
			_block.put(pp, 4, 0)
		_block.numbers(mon, "pp", pp, 4)


func _arcade(round_now: Dictionary) -> void:
	_block.packed(round_now, ARCADE_HEAD, _at)
	_block.number(round_now, "speed", _at + ARCADE_SPEED, 1)
	for name: String in ARCADE_LISTS:
		_block.numbers(round_now, name, _at + int(ARCADE_LISTS[name][0]), TRAINERS if name == "trainers" else Gen4FrontierArcade.TEAM, int(ARCADE_LISTS[name][1]))
	if not _block.writing:
		round_now["party"] = range(Gen4FrontierArcade.TEAM).map(func(_index: int) -> Dictionary: return {})
	for index: int in round_now["party"].size():
		_block.number(round_now["party"][index], "item", _at + ARCADE_ITEMS + index * 2, 2)
