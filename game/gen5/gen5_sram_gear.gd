class_name Gen5SramGear
extends RefCounted
## The Y button's list, the player's sentences and, in the sequels, the Pass Powers and the Funfest Missions of a Generation 5 save.

const SHORTCUTS_AT: int = 0x5C
const SHORTCUTS: int = 36
const NO_SHORTCUT: int = 0xFF
const FIRST_SHORTCUTS: int = 25 ## Of Black and White, whose empty places hold this number: the sequels' without these three.
const LATER: Array[int] = [Gen5Shortcuts.Kind.FUSING_SPLICERS, Gen5Shortcuts.Kind.PARTING_SPLICERS, Gen5Shortcuts.Kind.FREE_SPACE]
const SENTENCES: int = 5 ## The first greets, and no script asks for it.
const GEAR_NAME_AT: int = 0x80
const GEAR_NAME: int = 9
const POWERS_AT: int = 0x1A0
const POWERS: int = 3
const NO_POWER: int = 0x30
const LEVELS_AT: int = 0xC
const MISSIONS: int = 55
const MISSION: Dictionary = {"count": [0, 14], "best": [14, 14], "level": [28, 3]}
const NEW_BIT: int = 31
const FUNFEST: Dictionary = {"hosted": [0xF0, 2], "completed": [0xF4, 2]}
const POINTS_AT: int = 0xF8

var _parts: Gen5SramParts
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_writing = parts.writing


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	if _parts.later:
		_shortcuts(extra, _parts.block("c_gear"), SHORTCUTS_AT, SHORTCUTS, NO_SHORTCUT)
		_sentences(extra, _parts.block("c_gear"))
		_parts.block("c_gear").text(extra.get_or_add(Gen5ScriptScreens.PHRASES, {}), "happy_phrase", GEAR_NAME_AT, GEAR_NAME)
		_powers(extra, _parts.block("entralink"))
		_funfest(extra.get_or_add(Gen5Funfest.RECORD, {}))
	else:
		_shortcuts(extra, _parts.block("shortcuts"), 0, FIRST_SHORTCUTS, FIRST_SHORTCUTS)
		_sentences(extra, _parts.block("greetings"))


func _numbers() -> Array: ## Of each of a pair's shortcuts among all.
	var all: Array = Gen5Shortcuts.Kind.values().filter(func(kind: int) -> bool: return kind != Gen5Shortcuts.Kind.NONE)
	return all if _parts.later else all.filter(func(kind: int) -> bool: return kind not in LATER).slice(0, FIRST_SHORTCUTS)


func _shortcuts(extra: Dictionary, block: Gen5SramBlock, at: int, many: int, none: int) -> void:
	var numbers: Array = _numbers()
	if not _writing:
		extra["shortcuts"] = Array(block.raw(at, many)).filter(func(id: int) -> bool: return id != none and id < numbers.size()).map(func(id: int) -> int: return numbers[id])
		return
	var kept: Array = extra.get("shortcuts", []).map(func(kind: Variant) -> int: return numbers.find(int(kind))).filter(func(id: int) -> bool: return id >= 0)
	for place: int in many:
		block.put(at + place, 1, kept[place] if place < kept.size() else none)


func _sentences(extra: Dictionary, block: Gen5SramBlock) -> void:
	var kept: Dictionary = extra.get_or_add(Gen5ScriptScreens.GEAR_PHRASES, {})
	for index: int in range(1, SENTENCES):
		var name: String = str(index - 1)
		if not _writing:
			var said := Gen5Sentence.new().fill(block.bytes, index * Gen4Sentence.SIZE)
			kept[name] = {"kind": said.kind, "line": said.line, "words": said.words}
		elif kept.has(name) and kept[name].has("kind"):
			Gen4Sentence.create(int(kept[name]["kind"]), int(kept[name]["line"]), int(kept[name]["words"][0]), int(kept[name]["words"][1])).write(block.bytes, index * Gen4Sentence.SIZE)


func _powers(extra: Dictionary, block: Gen5SramBlock) -> void:
	if not _writing:
		extra["powers"] = Array(block.raw(POWERS_AT, POWERS)).filter(func(power: int) -> bool: return power != NO_POWER)
	elif extra.has("powers"):
		var held: Array = Array(block.raw(POWERS_AT, POWERS)).filter(func(power: int) -> bool: return power != NO_POWER)
		var now: Array = extra["powers"].map(func(power: Variant) -> int: return int(power))
		for slot: int in POWERS if now != held else 0:
			block.put(POWERS_AT + slot, 1, now[slot] if slot < now.size() else NO_POWER)
	block.numbers(extra.get_or_add(Gen5Funfest.RECORD, {}), "levels", LEVELS_AT, 2, 2)


func _funfest(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("funfest")
	block.fields(kept, FUNFEST, 0)
	block.numbers(kept, "points", POINTS_AT, 2)
	var missions: Dictionary = kept.get_or_add("missions", {})
	for number: int in MISSIONS:
		var one: Dictionary = missions.get(str(number), {}) if _writing else {}
		if _writing and one.is_empty():
			continue
		for name: String in MISSION:
			block.bits(one, name, number * 4, MISSION[name][0], MISSION[name][1])
		var fresh: Dictionary = {"new": not bool(one.get("seen", false))}
		block.switch(fresh, "new", number * 4, NEW_BIT, 4)
		one["seen"] = not fresh["new"]
		if not _writing and (one["seen"] or one["count"] != 0 or one["best"] != 0):
			missions[str(number)] = one
