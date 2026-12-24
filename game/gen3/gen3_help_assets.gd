class_name Gen3HelpAssets
extends RefCounted # help_system.c's questions, answers and lists on FireRed and LeafGreen, by [Gen3Assets]' `help` section.

const CONTEXTS: int = 36 # `HELPCONTEXT_COUNT`.
const LISTED: int = 5 # The topics that hold questions; the sixth is EXIT.
const LIST_LIMIT: int = 64
const LISTS: Array[int] = [0, 0, 0x45BA40, 0x45B470, 0] # `sHelpSystemSubmenuItemLists`.
const TABLE: Dictionary = {
	"tiles": [0x120, 0, 0, 0x464068, 0x463A98, 0],
	"palette": [0x20, 0, 0, 0x464188, 0x463BB8, 0],
	"order": [6, 0, 0, 0x45C510, 0x45BF40, 0],
	"topics": [0xDE, 0, 0, 0x45C516, 0x45BF46, 0],
	"basic_terms": [0x20, 0, 0, 0x45BA1E, 0x45B44E, 0],
	"marts": [0x28, 0, 0, 0x45C5F4, 0x45C024, 0],
	"gyms": [0x12, 0, 0, 0x45C61C, 0x45C04C, 0],
	"dungeons": [0x30, 0, 0, 0x45C62E, 0x45C05E, 0],
	"centers": [0x56, 0, 0, 0x45309C, 0x452ACC, 0],
}
const TEXTS: Dictionary = {
	"cancel": [0, 0, 0x1B2EE7, 0x1B2EC3, 0],
	"greetings": [0, 0, 0x1B3041, 0x1B301D, 0],
	"bill": [0, 0, 0x41CBAC, 0x41C9E8, 0],
	"someone": [0, 0, 0x41CBB1, 0x41C9ED, 0],
	"help": [0, 0, 0x41CBB9, 0x41C9F5, 0],
	"keys_next": [0, 0, 0x41E015, 0x41DE51, 0],
	"keys_end": [0, 0, 0x41E01C, 0x41DE58, 0],
	"keys_back": [0, 0, 0x41E02E, 0x41DE6A, 0],
	"keys_cancel": [0, 0, 0x41E039, 0x41DE75, 0],
}
const TABLES: Dictionary = { # `[first, how many, one offset per game]`: each topic's names in `ask` and what it answers in `tell`, whose entry 0 is empty.
	"topic": [0, 6, 0, 0, 0x45B0E0, 0x45AB10, 0],
	"about": [0, 6, 0, 0, 0x45B0F8, 0x45AB28, 0],
	"ask_0": [1, 45, 0, 0, 0x45B110, 0x45AB40, 0],
	"tell_0": [1, 45, 0, 0, 0x45B1C4, 0x45ABF4, 0],
	"ask_1": [1, 49, 0, 0, 0x45B278, 0x45ACA8, 0],
	"tell_1": [1, 49, 0, 0, 0x45B33C, 0x45AD6C, 0],
	"ask_2": [1, 44, 0, 0, 0x45B400, 0x45AE30, 0],
	"tell_2": [1, 44, 0, 0, 0x45B4B0, 0x45AEE0, 0],
	"ask_3": [1, 8, 0, 0, 0x45B560, 0x45AF90, 0],
	"tell_3": [1, 8, 0, 0, 0x45B580, 0x45AFB0, 0],
	"ask_4": [1, 36, 0, 0, 0x45B5A0, 0x45AFD0, 0],
	"tell_4": [1, 36, 0, 0, 0x45B630, 0x45B060, 0],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if LISTS[game] == 0:
		return ""
	var problem: String = Gen3SceneAssets.strings(rom, game, TEXTS, put)
	for name: String in TABLES:
		var row: Array = TABLES[name]
		for index: int in range(int(row[0]), int(row[1])):
			if problem.is_empty():
				problem = _text(rom, "%s_%d" % [name, index], int(row[game + 2]) + index * 4, put)
	for index: int in CONTEXTS * LISTED:
		if problem.is_empty():
			problem = _list(rom, index, LISTS[game] + index * 4, put)
	return problem


static func _target(rom: RomFile, pointer: int) -> int:
	return Gen3Layout.rom_offset(rom.u32le(pointer)) if rom.in_bounds(pointer, 4) else -1


static func _text(rom: RomFile, name: String, pointer: int, put: Callable) -> String:
	var at: int = _target(rom, pointer)
	var size: int = Gen3Text.span(rom.id, rom.bytes(), at, Gen3SceneAssets.STRING_LIMIT) if at >= 0 else 0
	if size <= 0:
		return "%s has no text at 0x%X." % [name, pointer]
	put.call(name, rom.slice(at, size), at)
	return ""


static func _list(rom: RomFile, index: int, pointer: int, put: Callable) -> String: # One context's questions about one topic, up to `HELP_END`; most have none.
	if rom.in_bounds(pointer, 4) and rom.u32le(pointer) == 0:
		return ""
	var at: int = _target(rom, pointer)
	var run: PackedByteArray = rom.slice(at, LIST_LIMIT) if at >= 0 and rom.in_bounds(at, LIST_LIMIT) else PackedByteArray()
	if 0xFF not in run:
		return "The help list %d is not at 0x%X." % [index, pointer]
	put.call("list_%d_%d" % [index / LISTED, index % LISTED], run.slice(0, run.find(0xFF)), at)
	return ""
