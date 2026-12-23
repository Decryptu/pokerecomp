class_name Gen3PokenavAssets
extends RefCounted # Provider `pokenav`: the PokéNav's menu, headers, city maps, landmarks and texts, for Ruby, Sapphire and Emerald.

const LZ: int = Gen3Assets.LZ
const TEXT_LIMIT: int = 64
const CITY_MAPS: Array[int] = [0x3E320C, 0x3E3268, 0, 0, 0x623118]
const GAMES_KEYED: Array[bool] = [false, false, false, false, true]
const TOWNS: int = 16 # Ruby's `gPokenavCityMaps`: two pointers a section, the second one null for a single cell.
const CITY_ROWS: int = 22 # Emerald's `sPokenavCityMaps`: section, part and pointer.
const LANDMARKS: Array[int] = [0x3FBA34, 0x3FBA90, 0, 0, 0x5B91B8] # Section, part and a null-ended list of name and flag.
const LANDMARK_ROWS: Array[int] = [45, 45, 0, 0, 46]
const LANDMARK_LIMIT: int = 8
const TEXTS: Dictionary = {
	"map": [0x410C6F, 0x410CCF, 0, 0, 0x5EBCC5],
	"condition": [0x410C95, 0x410CF5, 0, 0, 0x5EBCE8],
	"trainers": [0x410CB1, 0x410D11, 0, 0, 0x5EBD01],
	"ribbons": [0x410CCF, 0x410D2F, 0, 0, 0x5EBD1C],
	"off": [0x410CEA, 0x410D4A, 0, 0, 0x5EBD34],
	"party": [0x410D42, 0x410DA2, 0, 0, 0x5EBD83],
	"search": [0x410D64, 0x410DC4, 0, 0, 0x5EBDA2],
	"cancel": [0x410D84, 0x410DE4, 0, 0, 0x5EBDBF],
	"cool": [0x410DA3, 0x410E03, 0, 0, 0x5EBDDB],
	"beauty": [0x410DB9, 0x410E19, 0, 0, 0x5EBDEE],
	"cute": [0x410DD4, 0x410E34, 0, 0, 0x5EBE06],
	"smart": [0x410DEA, 0x410E4A, 0, 0, 0x5EBE19],
	"tough": [0x410E01, 0x410E61, 0, 0, 0x5EBE2D],
	"back": [0x410E18, 0x410E78, 0, 0, 0x5EBE41],
	"no_ribbons": [0x410D03, 0x410D63, 0, 0, 0x5EBD4A],
	"no_trainers": [0x410D23, 0x410D83, 0, 0, 0],
	"help_full": [0, 0, 0, 0, 0x5EBED9],
	"help_zoomed": [0, 0, 0, 0, 0x5EBEE9],
	"help_contacts": [0, 0, 0, 0, 0x5EBF39],
	"help_choices": [0, 0, 0, 0, 0x5EBF49],
	"help_contact": [0, 0, 0, 0, 0x5EBF57],
	"help_mons": [0, 0, 0, 0, 0x5EBEF9],
	"help_mon": [0, 0, 0, 0, 0x5EBF0E],
	"help_marking": [0, 0, 0, 0, 0x5EBF22],
	"help_winners": [0, 0, 0, 0, 0x5EBF60],
	"help_ribbons": [0, 0, 0, 0, 0x5EBF73],
	"help_ribbon": [0, 0, 0, 0, 0x5EBF84],
}
const TABLE: Dictionary = {
	"header_tiles": [LZ, 0xE88D4C, 0xE88D4C, 0, 0, 0xDC7B80],
	"header_map": [LZ, 0xE99FB0, 0xE99FB0, 0, 0, 0xDC7D84],
	"header_palette": [0x20, 0xE89628, 0xE89628, 0, 0, 0xDC7B60],
	"help_map": [0x200, 0xE9A100, 0xE9A100, 0, 0, 0],
	"message_tiles": [[0xA0, 0xA0, 0, 0, LZ], 0x3DFF08, 0x3DFF64, 0, 0, 0xDC90E0],
	"message_map": [LZ, 0x3DFFA8, 0x3E0004, 0, 0, 0xDC9130],
	"message_palette": [0x20, 0x3DFEE8, 0x3DFF44, 0, 0, 0xDC90C0],
	"outline_tiles": [LZ, 0x3E0610, 0x3E066C, 0, 0, 0x61FD6C],
	"outline_map": [LZ, 0x3E0820, 0x3E087C, 0, 0, 0x61FFF4],
	"outline_palette": [0x20, 0x3E05F0, 0x3E064C, 0, 0, 0x61FD4C],
	"dots_tiles": [[0x20, 0x20, 0, 0, LZ], 0x3E0078, 0x3E00D4, 0, 0, 0x61FC98],
	"dots_map": [LZ, 0x3E0098, 0x3E00F4, 0, 0, 0x61FCAC],
	"dots_palette": [0x20, 0x3E0058, 0x3E00B4, 0, 0, 0x61FC78],
	"options": [LZ, 0xE884CC, 0xE884CC, 0, 0, 0xDC70B8],
	"options_condition": [LZ, 0xE89668, 0xE89668, 0, 0, 0],
	"options_search": [LZ, 0xE8AD04, 0xE8AD04, 0, 0, 0],
	"options_palette": [[0x40, 0x40, 0, 0, 0xA0], 0xE88A28, 0xE88A28, 0, 0, 0xDC7AC0],
	"options_condition_palette": [0x20, 0xE89958, 0xE89958, 0, 0, 0],
	"options_search_palette": [0x40, 0xE8B1C4, 0xE8B1C4, 0, 0, 0],
	"title_main": [LZ, 0xE88358, 0xE88358, 0, 0, 0xDC864C],
	"title_condition": [LZ, 0xE89978, 0xE89978, 0, 0, 0xDC8208],
	"title_map": [LZ, 0xE88A88, 0xE88A88, 0, 0, 0xDC87F8],
	"title_search": [LZ, 0xE8A1E0, 0xE8A1E0, 0, 0, 0xDC8C14],
	"title_ribbons": [LZ, 0xE8B3A0, 0xE8B3A0, 0, 0, 0xDC8AA4],
	"title_kinds": [LZ, 0xE8A5D8, 0xE8A5D8, 0, 0, 0],
	"title_party": [LZ, 0, 0, 0, 0, 0xDC8F64],
	"title_cool": [LZ, 0, 0, 0, 0, 0xDC8E64],
	"title_beauty": [LZ, 0, 0, 0, 0, 0xDC7FA0],
	"title_cute": [LZ, 0, 0, 0, 0, 0xDC838C],
	"title_smart": [LZ, 0, 0, 0, 0, 0xDC80DC],
	"title_tough": [LZ, 0, 0, 0, 0, 0xDC8D50],
	"title_trainers": [LZ, 0xE8B204, 0xE8B204, 0, 0, 0xDC84AC],
	"title_colors": [0x20, 0xE8ACE4, 0xE8ACE4, 0, 0, 0],
	"title_palette": [[0x20, 0x20, 0, 0, 0xA0], 0xE88A68, 0xE88A68, 0, 0, 0xDC7F00],
	"list_tiles": [[0x40, 0x40, 0, 0, LZ], 0xE9F9A8, 0xE9FB54, 0, 0, 0x61FB7C],
	"list_palette": [0x20, 0xE9F988, 0xE9FB34, 0, 0, 0x61FB5C],
	"arrow_tiles": [0x80, 0x3E3B5C, 0x3E3BB8, 0, 0, 0],
	"light_tiles": [[0x100, 0x100, 0, 0, LZ], 0x3E41F4, 0x3E4250, 0, 0, 0x620124],
	"light_palette": [0x20, 0x3E41D4, 0x3E4230, 0, 0, 0x620104],
	"spinner_tiles": [LZ, 0x3E32B8, 0x3E3314, 0, 0, 0x61F5B0],
	"spinner_palette": [0x20, 0x3E3298, 0x3E32F4, 0, 0, 0x61F590],
	"town_tiles": [LZ, 0xE892C4, 0xE892C4, 0, 0, 0x622888],
	"town_palette": [0x20, 0xE89648, 0xE89648, 0, 0, 0xDC91E8],
	"town_text_map": [0x78, 0xE9ABB4, 0xE9ABB4, 0, 0, 0],
	"town_text_tiles": [LZ, 0, 0, 0, 0, 0xDC9208],
	"town_blank_map": [0x20, 0xE9AC2C, 0xE9AC2C, 0, 0, 0],
	"info_palette": [0x20, 0, 0, 0, 0, 0x622868],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if CITY_MAPS[game] == 0:
		return ""
	for name: String in TEXTS:
		var at: int = int(TEXTS[name][game])
		var length: int = Gen3Text.span(rom.id, rom.bytes(), at, TEXT_LIMIT) if at != 0 else 0
		if length < 0:
			return "PokéNav text %s is not at 0x%X." % [name, at]
		if length > 0:
			put.call("text_%s" % name, rom.slice(at, length), at)
	var problem: String = _cities(rom, game, put)
	return problem if problem != "" else _landmarks(rom, game, put)


static func _cities(rom: RomFile, game: int, put: Callable) -> String: # `city_<section>_<part>`: ten rows of ten halfwords.
	var table: int = CITY_MAPS[game]
	var keyed: bool = GAMES_KEYED[game]
	for row: int in CITY_ROWS if keyed else TOWNS * 2:
		var pointer: int = row * 2 + 1 if keyed else row
		if rom.u32le(table + pointer * 4) == 0:
			continue
		var map: PackedByteArray = Gen3Assets.pointed(rom, table, pointer, LZ)
		if map.size() != 200:
			return "PokéNav city map %d is not ten cells square." % row
		var name: String = "city_%d_%d" % ([rom.u16le(table + row * 8), rom.u16le(table + row * 8 + 2)] if keyed else [row / 2, row % 2])
		put.call(name, map, table + pointer * 4)
	return ""


static func _landmarks(rom: RomFile, game: int, put: Callable) -> String: # `landmark_<section>_<part>`: each landmark's flag, then its name and EOS.
	var last: int = 0
	for row: int in LANDMARK_ROWS[game]:
		var at: int = LANDMARKS[game] + row * 8
		if rom.u8(at) < last: # `GetLandmarks` gives up at a later section, so a row out of order is never found.
			continue
		last = rom.u8(at)
		var list: int = Gen3Layout.rom_offset(rom.u32le(at + 4))
		var run := PackedByteArray()
		for index: int in LANDMARK_LIMIT:
			var landmark: int = Gen3Layout.rom_offset(rom.u32le(list + index * 4)) if list >= 0 else -1
			if landmark < 0:
				break
			var text: int = Gen3Layout.rom_offset(rom.u32le(landmark))
			var length: int = Gen3Text.span(rom.id, rom.bytes(), text, TEXT_LIMIT) if text >= 0 else 0
			if length <= 0:
				return "Landmark list %d has a landmark with no name." % row
			run.append_array(rom.slice(landmark + 4, 2))
			run.append_array(rom.slice(text, length))
		if run.is_empty():
			return "Landmark list %d is empty." % row
		put.call("landmark_%d_%d" % [rom.u8(at), rom.u8(at + 1)], run, at)
	return ""
