class_name Gen3CreditsAssets
extends RefCounted # credits.c's pages and pictures, by [Gen3Assets]' `credits` section. Every line of the credits is in the `lines` run, one after the other with its EOS; Hoenn's `titles` has a byte for each.

const TABLE: Dictionary = {
	"text_palettes": [0x40, 0x40B7D8, 0x40B834, 0, 0, 0x5E56F0],
	"letters": [0x4B, 0x40B858, 0x40B8B4, 0, 0, 0x5E5BAC],
	"end_palette": [0x20, 0xE9CA24, 0xE9CA24, 0, 0, 0xDC3D54],
	"end_tiles": [Gen3Assets.LZ, 0xEA260C, 0xEA27B8, 0, 0, 0x5E5770],
	"closing_0_palette": [0x20, 0, 0, 0xEAE528, 0xEAE81C, 0],
	"closing_0_tiles": [Gen3Assets.LZ, 0, 0, 0xEAE548, 0xEAE83C, 0],
	"closing_0_map": [Gen3Assets.LZ, 0, 0, 0xEAE900, 0xEAEBF4, 0],
	"closing_1_palette": [0x20, 0, 0, 0x410B70, 0x4109AC, 0],
	"closing_1_tiles": [Gen3Assets.LZ, 0, 0, 0x410B90, 0x4109CC, 0],
	"closing_1_map": [Gen3Assets.LZ, 0, 0, 0x410C04, 0x410A40, 0],
	"script": [0x108, 0, 0, 0x410D64, 0x410BA0, 0],
	"ball_palettes": [0x80, 0, 0, 0xEAAB18, 0xEAAB98, 0],
	"ball_tiles": [Gen3Assets.LZ, 0, 0, 0xEAAB98, 0xEAAC18, 0],
	"ball_map": [Gen3Assets.LZ, 0, 0, 0xEAB30C, 0xEAB38C, 0],
	"circle_palette": [0x20, 0, 0, 0x40C6A0, 0x40C4DC, 0],
	"circle_tiles": [Gen3Assets.LZ, 0, 0, 0x40C6C0, 0x40C4FC, 0],
	"circle_map": [Gen3Assets.LZ, 0, 0, 0x40CAC4, 0x40C900, 0],
	"mon_0_1": [Gen3Assets.LZ, 0, 0, 0x40CBFC, 0x40CA38, 0],
	"mon_0_2": [Gen3Assets.LZ, 0, 0, 0x40D298, 0x40D0D4, 0],
	"mon_1_1": [Gen3Assets.LZ, 0, 0, 0x40E1C8, 0x40E004, 0],
	"mon_1_2": [Gen3Assets.LZ, 0, 0, 0x40E974, 0x40E7B0, 0],
	"mon_2_1": [Gen3Assets.LZ, 0, 0, 0x40F2B0, 0x40F0EC, 0],
	"mon_2_2": [Gen3Assets.LZ, 0, 0, 0x40F9B4, 0x40F7F0, 0],
	"mon_3_1": [Gen3Assets.LZ, 0, 0, 0x410208, 0x410044, 0],
	"mon_3_2": [Gen3Assets.LZ, 0, 0, 0x410624, 0x410460, 0],
	"red_palette": [0x20, 0, 0, 0x410E80, 0x410CBC, 0],
	"red": [Gen3Assets.LZ, 0, 0, 0x410EA0, 0x410CDC, 0],
	"leaf_palette": [0x20, 0, 0, 0x411C68, 0x411AA4, 0],
	"leaf": [Gen3Assets.LZ, 0, 0, 0x411C88, 0x411AC4, 0],
	"rival_palette": [0x20, 0, 0, 0x412A10, 0x41284C, 0],
	"rival": [Gen3Assets.LZ, 0, 0, 0x412A30, 0x41286C, 0],
	"grass_palette": [0x20, 0, 0, 0x413388, 0x4131C4, 0],
	"grass": [Gen3Assets.LZ, 0, 0, 0x4133A8, 0x4131E4, 0],
	"dirt_palette": [0x20, 0, 0, 0x4138C4, 0x413700, 0],
	"dirt": [Gen3Assets.LZ, 0, 0, 0x4138E4, 0x413720, 0],
	"city_palette": [0x20, 0, 0, 0x413E08, 0x413C44, 0],
	"city": [Gen3Assets.LZ, 0, 0, 0x413E28, 0x413C64, 0],
}
const PAGES: Array = [[0x40C60C, 52], [0x40C66C, 52], [0x41462C, 43], [0x414468, 43], [0x5E6AF4, 57]] # `sCreditsEntryPointerTable` and `sCreditsTexts`, with their rows.
const LINES: int = 5
const TITLE_CODES: PackedByteArray = [0xFC, 5, 9] # Ruby's `{PALETTE 9}`.
const VIEWS: Array[int] = [0, 0, 0x4145F8, 0x414434, 0] # `sOverworldMapScenes`: the map, the place and how the view moves, each three halfwords in eight bytes; an end follows.
const VIEW_COUNT: int = 13
const VIEW_BYTES: int = 24
const TEXTS: Dictionary = {
	"staff": [0, 0, 0x41D208, 0x41D064, 0],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var table: int = int(PAGES[game][0])
	var lines := PackedByteArray()
	var titles := PackedByteArray()
	var kanto: bool = VIEWS[game] != 0
	for index: int in int(PAGES[game][1]) * (2 if kanto else LINES):
		var entry: int = table + index / 2 * 12 + index % 2 * 4 if kanto else Gen3Layout.rom_offset(rom.u32le(table + index * 4)) + 4
		var at: int = Gen3Layout.rom_offset(rom.u32le(entry)) if rom.in_bounds(entry, 4) else -1
		var size: int = Gen3Text.span(rom.id, rom.bytes(), at, Gen3SceneAssets.STRING_LIMIT) if at >= 0 else 0
		if size <= 0:
			return "The credits have no text at 0x%X." % entry
		var text: PackedByteArray = rom.slice(at, size)
		var marked: bool = text.slice(0, TITLE_CODES.size()) == TITLE_CODES
		titles.append(int(marked) if game != Gen3Assets.GAMES.find(RomRegistry.EMERALD) else rom.u8(entry - 3))
		lines.append_array(text.slice(TITLE_CODES.size()) if marked else text)
	put.call("lines", lines, table)
	put.call("titles", titles, table)
	if kanto:
		var views := PackedByteArray()
		for index: int in VIEW_COUNT:
			views.append_array(Gen3Assets.pointed(rom, VIEWS[game], index, VIEW_BYTES))
		put.call("views", views, VIEWS[game])
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
