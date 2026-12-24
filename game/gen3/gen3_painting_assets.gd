class_name Gen3PaintingAssets
extends RefCounted # contest_painting.c's frames and captions, by [Gen3Assets]' `painting` section; Kanto holds no contests.

const TABLE: Dictionary = {
	"palettes": [0x100, 0x3EF1B4, 0x3EF210, 0, 0, 0x5A989C],
	"points": [0x2580, 0x3E7A6C, 0x3E7AC8, 0, 0, 0x5A1F94], # `sPointillismPoints`: a column, a row and what the brush does there.
	"tiles_0": [Gen3Assets.LZ, 0x3EF3B4, 0x3EF410, 0, 0, 0x5A9A9C], # A frame for each category, then the lobby's.
	"tiles_1": [Gen3Assets.LZ, 0x3F0438, 0x3F0494, 0, 0, 0x5AAB20],
	"tiles_2": [Gen3Assets.LZ, 0x3F1068, 0x3F10C4, 0, 0, 0x5AB750],
	"tiles_3": [Gen3Assets.LZ, 0x3F1BA0, 0x3F1BFC, 0, 0, 0x5AC288],
	"tiles_4": [Gen3Assets.LZ, 0x3F2B58, 0x3F2BB4, 0, 0, 0x5AD240],
	"tiles_5": [Gen3Assets.LZ, 0x3F3C88, 0x3F3CE4, 0, 0, 0x5AE370],
	"map_0": [Gen3Assets.LZ, 0x3F427C, 0x3F42D8, 0, 0, 0x5AE974],
	"map_1": [Gen3Assets.LZ, 0x3F4788, 0x3F47E4, 0, 0, 0x5AEE80],
	"map_2": [Gen3Assets.LZ, 0x3F4C94, 0x3F4CF0, 0, 0, 0x5AF38C],
	"map_3": [Gen3Assets.LZ, 0x3F51A0, 0x3F51FC, 0, 0, 0x5AF898],
	"map_4": [Gen3Assets.LZ, 0x3F56AC, 0x3F5708, 0, 0, 0x5AFDA4],
	"map_5": [Gen3Assets.LZ, 0x3F5BB8, 0x3F5C14, 0, 0, 0x5B02B0],
}
const TEXTS: Dictionary = {
	"text_lobby": [0, 0, 0, 0, 0x27EA0C], "text_winner": [0x40FF7C, 0x40FFDC, 0, 0, 0], "text_of": [0x40FF8C, 0x40FFEC, 0, 0, 0],
}
const LISTS: Dictionary = { # A count, the words to a row, and where each game keeps its pointers.
	"text_category": [5, 1, 0x3F60C8, 0x3F6124, 0, 0, 0],
	"text_rank": [5, 1, 0, 0, 0, 0, 0x5B07D4],
	"text_around": [30, 1, 0x3F60DC, 0x3F6138, 0, 0, 0], # What goes before the name and after it.
	"text_museum": [15, 1, 0, 0, 0, 0, 0x5B07F4],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	for name: String in LISTS:
		var fault: String = Gen3SceneAssets.string_table(rom, game, name, LISTS[name], put)
		if fault != "":
			return fault
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
