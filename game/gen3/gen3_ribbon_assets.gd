class_name Gen3RibbonAssets
extends RefCounted # Provider `ribbons`: the PokéNav's list of ribbon winners, the page of a Pokémon's ribbons and each ribbon's two lines, for Ruby, Sapphire and Emerald.

const LZ: int = Gen3Assets.LZ
const TABLE: Dictionary = {
	"list_tiles": [LZ, 0xE9FA08, 0xE9FBB4, 0, 0, 0x623604],
	"list_map": [LZ, 0xE9FC64, 0xE9FE10, 0, 0, 0x6236CC],
	"list_palette": [0x20, 0x3E0290, 0x3E02EC, 0, 0, 0x6235E4],
	"list_box": [0x48, 0xE9FD1C, 0xE9FEC8, 0, 0, 0],
	"list_ink": [0x20, 0x3E02D0, 0x3E032C, 0, 0, 0x623790],
	"tiles": [LZ, 0xE9FB1C, 0xE9FCC8, 0, 0, 0xDDE030],
	"map": [LZ, 0xE9FBA0, 0xE9FD4C, 0, 0, 0xDDE12C],
	"palette": [0x20, 0xE9FAFC, 0xE9FCA8, 0, 0, 0xDDE010],
	"text_palette": [0x20, 0x1E66AA, 0x1E663A, 0, 0, 0x624098],
	"back_tiles": [0xE0, 0xEA0028, 0xEA01D4, 0, 0, 0],
	"back_map": [LZ, 0xE9FF58, 0xEA0104, 0, 0, 0],
	"back_palette": [0x20, 0x3E0160, 0x3E01BC, 0, 0, 0],
	"small_tiles": [LZ, 0x3E0428, 0x3E0484, 0, 0, 0x6240B8],
	"big_tiles": [LZ, 0x3E3D1C, 0x3E3D78, 0, 0, 0x624280],
	"icon_palettes": [0xA0, 0x3E3C7C, 0x3E3CD8, 0, 0, 0x623FF8],
	"icons": [0x80, 0x3E46B4, 0x3E4710, 0, 0, 0x624BF8], # `sRibbonGfxData`: each ribbon's picture and palette.
	"text_ribbons": [7, 0x410EA3, 0x410F03, 0, 0, 0x5EC030], # Without the end, or Emerald's number.
}
const LINES: Dictionary = { # `gRibbonDescriptionPointers` and the gift ribbons', two lines each: how many ribbons, then the tables.
	"ribbon": [25, 0x3E1158, 0x3E11B4, 0, 0, 0x6239AC],
	"gift": [64, 0x3E15A8, 0x3E1604, 0, 0, 0x623DF8],
}
const LONGEST: int = 40


static func extra(rom: RomFile, game: int, put: Callable) -> String: # `ribbon_<number>_<line>`, and `gift_<number>_<line>` by the number a gift is kept as, less one.
	for name: String in LINES:
		var table: int = int(LINES[name][game + 1])
		for index: int in int(LINES[name][0]) * 2 if table != 0 else 0:
			var words: PackedByteArray = Gen3Assets.pointed(rom, table, index, LONGEST)
			var end: int = words.find(Gen3Text.EOS)
			if end < 0:
				return "Ribbon text %s %d is not at 0x%X." % [name, index, table]
			put.call("%s_%d_%d" % [name, index / 2, index % 2], words.slice(0, end + 1), Gen3Layout.rom_offset(rom.u32le(table + index * 4)))
	return ""
