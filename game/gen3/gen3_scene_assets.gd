class_name Gen3SceneAssets
extends RefCounted # What the scenes outside the field share, by [Gen3Assets]' `scene` section, and the string reader their own providers use.

const STRING_LIMIT: int = 0x800
const FRAME_TILES: int = 0x120
const FRAME_BYTES: int = 0x140 # Nine tiles, then their palette.
const FRAMES: Array = [[0x376208, 20], [0x376198, 20], [0x471EEC, 10], [0x4717D8, 10], [0x51021C, 20]] # `sWindowFrames`, `gUserFrames` and Ruby's own: tile and palette pointers.
const TABLE: Dictionary = {
	"keypad_icons": [0x34, 0, 0, 0x1EA73C, 0x1EA718, 0x2E9D5C],
	"keypad_tiles": [0x800, 0, 0, 0x1EA770, 0x1EA74C, 0x2E9D90],
	"std_window": [0x120, 0, 0, 0x471AAC, 0x471398, 0],
	"window_palettes": [0xA0, 0, 0, 0x471E4C, 0x471738, 0x51017C],
	"cursor_tiles": [0x80, 0, 0, 0x1EA5BC, 0x1EA598, 0],
	"cursor_palette": [0x20, 0, 0, 0x41F478, 0x41F2B4, 0],
	"ball": [Gen3Assets.LZ, 0xD02508, 0xD02508, 0xD01724, 0xD01724, 0xC0173C],
	"ball_palette": [Gen3Assets.LZ, 0xD025C4, 0xD025C4, 0xD017E0, 0xD017E0, 0xC017F8],
	"particles": [Gen3Assets.LZ, 0xD1A7F4, 0xD1A7F4, 0xD1A608, 0xD1A608, 0xC1A490],
	"particles_palette": [Gen3Assets.LZ, 0xD1A8C8, 0xD1A8C8, 0xD1A6DC, 0xD1A6DC, 0xC1A564],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var frames := PackedByteArray()
	var table: int = int(FRAMES[game][0])
	for index: int in int(FRAMES[game][1]):
		frames.append_array(Gen3Assets.pointed(rom, table, index * 2, FRAME_TILES))
		frames.append_array(Gen3Assets.pointed(rom, table, index * 2 + 1, FRAME_BYTES - FRAME_TILES))
	if frames.size() != int(FRAMES[game][1]) * FRAME_BYTES:
		return "The window frames are not at 0x%X." % table
	put.call("frames", frames, table)
	return ""


static func strings(rom: RomFile, game: int, rows: Dictionary, put: Callable) -> String: # Each row is one offset per [constant Gen3Assets.GAMES]; the run keeps its EOS.
	for name: String in rows:
		var at: int = int(rows[name][game])
		if at == 0:
			continue
		var size: int = Gen3Text.span(rom.id, rom.bytes(), at, STRING_LIMIT)
		if size <= 0:
			return "%s is not text at 0x%X." % [name, at]
		put.call(name, rom.slice(at, size), at)
	return ""


static func string_table(rom: RomFile, game: int, name: String, row: Array, put: Callable) -> String: # [param row] is `[count, words a row, one offset per game]`; each text becomes `name_0`, `name_1` and so on.
	var table: int = int(row[game + 2])
	for index: int in int(row[0]) if table != 0 else 0:
		var pointer: int = table + index * int(row[1]) * 4
		var at: int = Gen3Layout.rom_offset(rom.u32le(pointer)) if rom.in_bounds(pointer, 4) else -1
		var size: int = Gen3Text.span(rom.id, rom.bytes(), at, STRING_LIMIT) if at >= 0 else 0
		if size <= 0:
			return "%s has no text at 0x%X." % [name, pointer]
		put.call("%s_%d" % [name, index], rom.slice(at, size), at)
	return ""
