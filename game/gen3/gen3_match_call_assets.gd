class_name Gen3MatchCallAssets
extends RefCounted # Provider `match_call`: who can be fought again and what they say, with the page that lists them, for Ruby, Sapphire and Emerald.

const LZ: int = Gen3Assets.LZ
const TEXT_LIMIT: int = 512
const ROW: int = 16 # A trainer's five teams, map group, map number and padding.
const LINES: int = 4
const CHECKS: Array[int] = [0x3E30B8, 0x3E3114, 0, 0, 0x622028] # Ruby points at the first of four strings in a row, Emerald at each.
const LEADERS: int = 13
const CONTACTS: int = 0x6252A8 # `sMatchCallHeaders`.
const CONTACT_COUNT: int = 21
const LAYOUTS: Dictionary = { # Where each kind of `sMatchCallHeaders` struct keeps its description, name and calls.
	0: [4, 8, 12], 1: [8, 12, 16], 2: [8, 0, 12], 3: [4, 8, 0], 4: [4, 8, 12], 5: [8, 12, 16],
}
const WALLY: int = 2
const WALLY_PLACES: int = 16
const CALL_LIMIT: int = 16
const OVERRIDES: Array[int] = [0x625388, 4, 24]
const CLASS_PICS: int = 0x31F578
const RATINGS: Array[int] = [0x60F020, 21]
const TEAM_NAMES: Array[int] = [0x60EFC4, 6]
const FACILITIES: Array[int] = [0x60EFF4, 7] # `sBattleFrontierFacilityNames`.
const SAYS: Dictionary = { # `MatchCallText` tables by the topic a caller's row names, and how many texts each has.
	"battle_1": [0x60E3B8, 15], "battle_2": [0x60E430, 14], "battle_3": [0x60E4A0, 14],
	"request_1": [0x60E510, 14], "request_2": [0x60E580, 14], "general_1": [0x60E5F0, 64],
	"general_2": [0x60E7F0, 14], "general_3": [0x60E860, 14], "general_4": [0x60E8D0, 14], "general_5": [0x60E940, 14], "general_6": [0x60E9B0, 14],
}
const TEXTS: Dictionary = {
	"registered": [0x410E39, 0x410E99, 0, 0, 0x5EBE5F],
	"battles": [0x410E48, 0x410EA8, 0, 0, 0x5EBE6E],
	"strategy": [0x410E57, 0x410EB7, 0, 0, 0x5EBEA8],
	"pokemon": [0x410E63, 0x410EC3, 0, 0, 0x5EBEB1],
	"introduction": [0x410E78, 0x410ED8, 0, 0, 0x5EBEC3],
	"unknown": [0, 0, 0, 0, 0x5EC00F],
	"call": [0, 0, 0, 0, 0x5EC017],
	"check": [0, 0, 0, 0, 0x5EC01C],
	"cancel": [0, 0, 0, 0, 0x5EC022],
	"close_by": [0, 0, 0, 0, 0x5EBF95],
	"no_signal": [0, 0, 0, 0, 0x5EEB0B],
	"curious": [0, 0, 0, 0, 0x2A5C9C],
	"seen": [0, 0, 0, 0, 0x2A5D2C],
	"national": [0, 0, 0, 0, 0x2A633D],
}
const TABLE: Dictionary = {
	"rematches": [[0x380, 0x380, 0xDD0, 0xDD0, 0x4E0], 0x39AE88, 0x39ACD0, 0x4531EC, 0x452C1C, 0x5500A4],
	"leaders": [LEADERS * 4, 0x3E49DC, 0x3E4A38, 0, 0, 0],
	"callers": [0x500, 0, 0, 0, 0, 0x60DEB8],
	"tiles": [LZ, 0xE9FA08, 0xE9FBB4, 0, 0, 0x622530],
	"map": [LZ, 0xE9FC64, 0xE9FE10, 0, 0, 0x6225D4],
	"map_place": [0x60, 0xE9FE54, 0xEA0000, 0, 0, 0],
	"map_status": [0xF0, 0xE9FD64, 0xE9FF10, 0, 0, 0],
	"palette": [0x20, 0xE9F9E8, 0xE9FB94, 0, 0, 0x622510],
	"list_palette": [0x20, 0x3E02D0, 0x3E032C, 0, 0, 0x622700],
	"field_palette": [0x20, 0x3E0330, 0x3E038C, 0, 0, 0],
	"name_palette": [0x20, 0x3E42F4, 0x3E4350, 0, 0, 0],
	"ball_tiles": [LZ, 0x3E0370, 0x3E03CC, 0, 0, 0x622760],
	"ball_palette": [[0x20, 0x20, 0, 0, 0x40], 0x3E0350, 0x3E03AC, 0, 0, 0x622720],
	"option_cursor_tiles": [LZ, 0, 0, 0, 0, 0x6226B8],
	"option_cursor_palette": [0x20, 0, 0, 0, 0, 0x622698],
	"call_palette": [0x20, 0, 0, 0, 0, 0x6226E0],
	"call_frame_tiles": [0x100, 0, 0, 0, 0, 0x60EA6C],
	"call_frame_palette": [0x20, 0, 0, 0, 0, 0x60EA4C],
	"ring_tiles": [LZ, 0, 0, 0, 0, 0x60EB8C],
	"ring_palette": [0x20, 0, 0, 0, 0, 0x60EB6C],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if CHECKS[game] == 0:
		return ""
	for name: String in TEXTS:
		var at: int = int(TEXTS[name][game])
		if at != 0 and not _text(rom, at, "text_%s" % name, PackedByteArray(), put):
			return "Match call text %s is not at 0x%X." % [name, at]
	var ruby: bool = TABLE["leaders"][game + 1] != 0
	var problem: String = _strips(rom, CHECKS[game], LEADERS + int(TABLE["rematches"][0][game]) / ROW, put) if ruby else _checks(rom, put)
	return problem if ruby or problem != "" else _calls(rom, put)


static func _text(rom: RomFile, at: int, name: String, before: PackedByteArray, put: Callable) -> bool:
	var length: int = Gen3Text.span(rom.id, rom.bytes(), at, TEXT_LIMIT) if at > 0 else -1
	if length <= 0:
		return false
	put.call(name, before + rom.slice(at, length), at)
	return true


static func _pointer(rom: RomFile, at: int) -> int:
	return Gen3Layout.rom_offset(rom.u32le(at))


static func _strips(rom: RomFile, table: int, count: int, put: Callable) -> String: # `check_<row>`: strategy, Pokémon and two lines of introduction, each with its EOS.
	for row: int in count:
		var first: int = _pointer(rom, table + row * 4)
		var at: int = first
		for line: int in LINES:
			var length: int = Gen3Text.span(rom.id, rom.bytes(), at, TEXT_LIMIT) if at > 0 else -1
			if length <= 0:
				return "Trainer's Eyes row %d has no line %d." % [row, line]
			at += length
		put.call("check_%d" % row, rom.slice(first, at - first), first)
	return ""


static func _lines(rom: RomFile, table: int) -> PackedByteArray:
	var out := PackedByteArray()
	for line: int in LINES:
		var at: int = _pointer(rom, table + line * 4)
		var length: int = Gen3Text.span(rom.id, rom.bytes(), at, TEXT_LIMIT) if at > 0 else -1
		if length <= 0:
			return PackedByteArray()
		out.append_array(rom.slice(at, length))
	return out


static func _checks(rom: RomFile, put: Callable) -> String: # `special_<n>`: its contact, picture and flag as halfwords, then the four lines.
	var table: int = CHECKS[CHECKS.size() - 1]
	for row: int in int(TABLE["rematches"][0][-1]) / ROW:
		var run: PackedByteArray = _lines(rom, table + row * LINES * 4)
		if run.is_empty():
			return "Match call check page %d is not four texts." % row
		put.call("check_%d" % row, run, table + row * LINES * 4)
	for row: int in OVERRIDES[1]:
		var at: int = OVERRIDES[0] + row * OVERRIDES[2]
		var run := PackedByteArray([rom.u8(at), rom.u8(at + 1), rom.u8(CLASS_PICS + rom.u16le(at + 2)), 0, rom.u8(at + 4), rom.u8(at + 5)])
		var lines: PackedByteArray = _lines(rom, at + 8)
		if lines.is_empty():
			return "Match call special check page %d is not four texts." % row
		put.call("special_%d" % row, run + lines, at)
	return ""


static func _calls(rom: RomFile, put: Callable) -> String:
	for row: int in CONTACT_COUNT:
		var problem: String = _contact(rom, row, _pointer(rom, CONTACTS + row * 4), put)
		if problem != "":
			return problem
	for table: String in SAYS:
		for row: int in int(SAYS[table][1]):
			var at: int = int(SAYS[table][0]) + row * 8
			if not _text(rom, _pointer(rom, at), "say_%s_%d" % [table, row + 1], rom.slice(at + 4, 3), put):
				return "Match call text %s %d is missing." % [table, row]
	for row: int in RATINGS[1]:
		if not _text(rom, _pointer(rom, RATINGS[0] + row * 4), "rating_%d" % row, PackedByteArray(), put):
			return "Birch's rating %d is missing." % row
	for row: int in FACILITIES[1]:
		if not _text(rom, _pointer(rom, FACILITIES[0] + row * 4), "facility_%d" % row, PackedByteArray(), put):
			return "Match call facility %d has no name." % row
	for row: int in TEAM_NAMES[1]:
		var at: int = TEAM_NAMES[0] + row * 8
		if not _text(rom, _pointer(rom, at + 4), "team_%d" % rom.u16le(at), PackedByteArray(), put):
			return "Match call pair %d has no name." % row
	return ""


static func _contact(rom: RomFile, row: int, at: int, put: Callable) -> String: # `contact_<n>`: kind, map section or player's gender, flag and rematch row; `_call_<m>` starts with the flag that allows it and the flag it sets.
	if at < 0 or not LAYOUTS.has(rom.u8(at)):
		return "Match call contact %d is not one." % row
	var name: String = "contact_%d" % row
	var layout: Array = LAYOUTS[rom.u8(at)]
	put.call(name, rom.slice(at, 6 if int(layout[0]) == 8 else 4), at)
	_text(rom, _pointer(rom, at + int(layout[0])), name + "_about", PackedByteArray(), put)
	if int(layout[1]) != 0:
		_text(rom, _pointer(rom, at + int(layout[1])), name + "_name", PackedByteArray(), put)
	if rom.u8(at) == WALLY:
		put.call(name + "_places", rom.slice(_pointer(rom, at + WALLY_PLACES), 16), at)
	if int(layout[2]) == 0:
		return ""
	var calls: int = _pointer(rom, at + int(layout[2]))
	for index: int in CALL_LIMIT:
		var call_at: int = calls + index * 8
		if rom.u32le(call_at) == 0:
			return "" if index > 0 else "Match call contact %d never speaks." % row
		if not _text(rom, _pointer(rom, call_at), "%s_call_%d" % [name, index], rom.slice(call_at + 4, 4), put):
			return "Match call contact %d has no call %d." % [row, index]
	return "Match call contact %d has no last call." % row
