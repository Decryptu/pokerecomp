class_name Gen3RegionMapAssets
extends RefCounted # region_map.c's graphics, section tables and names, by [Gen3Assets]' `region_map` section.

const NAME_TABLES: Array[Array] = [ # The table naming each section, its stride, the name pointer's offset, its rows and the first row's section.
	[0x3E73E0, 8, 4, 88, 0], [0x3E743C, 8, 4, 88, 0], [0x3F1D1C, 4, 0, 109, 88], [0x3F1B58, 4, 0, 109, 88], [0x5A147C, 8, 4, 213, 0],
]
const NAME_LIMIT: int = 32
const PREVIEWS: Array[int] = [0, 0, 0x43EA58, 0x43E894, 0] # `sMapPreviewScreenData`: section, kind, flag and three pointers a row.
const PREVIEW_ROWS: int = 28
const GUIDES: Array[int] = [0, 0, 0x3F1BAC, 0x3F19E8, 0] # `sDungeonInfo`: section, name and description.
const GUIDE_ROWS: int = 19
const GUIDE_LIMIT: int = 200
const TABLE: Dictionary = {
	"map_tiles": [0, 0x3E5DBC, 0x3E5E18, 0x3EF68C, 0x3EF4C8, 0x59F77C],
	"map_palette": [[0x40, 0x40, 0xA0, 0xA0, 0x40], 0x3E5D7C, 0x3E5DD8, 0x3EF34C, 0x3EF188, 0x59F73C],
	"map_tilemap": [0, 0x3E6B20, 0x3E6B7C, 0x3F090C, 0x3F0748, 0x5A04E0],
	"map_tilemap_1": [0, 0, 0, 0x3F0B6C, 0x3F09A8, 0],
	"map_tilemap_2": [0, 0, 0, 0x3F0C7C, 0x3F0AB8, 0],
	"map_tilemap_3": [0, 0, 0, 0x3F0D60, 0x3F0B9C, 0],
	"layout": [[0x1A4, 0x1A4, 0x294, 0x294, 0x1A4], 0x3E6E6C, 0x3E6EC8, 0x3F2500, 0x3F233C, 0x5A096C],
	"layout_1": [0x294, 0, 0, 0x3F2794, 0x3F25D0, 0],
	"layout_2": [0x294, 0, 0, 0x3F2A28, 0x3F2864, 0],
	"layout_3": [0x294, 0, 0, 0x3F2CBC, 0x3F2AF8, 0],
	"entries": [[0x2C0, 0x2C0, 0, 0, 0x6A8], 0x3E73E0, 0x3E743C, 0, 0, 0x5A147C],
	"corners": [0x318, 0, 0, 0x3F1ED0, 0x3F1D0C, 0],
	"dimensions": [0x318, 0, 0, 0x3F21E8, 0x3F2024, 0],
	"cursor_tiles": [0, 0x3E5B0C, 0x3E5B68, 0x3EF550, 0x3EF38C, 0x59F60C],
	"cursor_large": [0, 0x3E5B50, 0x3E5BAC, 0, 0, 0x59F650],
	"cursor_palette": [0x20, 0x3E5AEC, 0x3E5B48, 0x3EF2CC, 0x3EF108, 0x59F5EC],
	"icon_0": [0x80, 0x3E5C5C, 0x3E5CB8, 0, 0, 0x5A084C],
	"icon_1": [0x80, 0x3E5CFC, 0x3E5D58, 0, 0, 0x5A08EC],
	"icon_lz_0": [0, 0, 0, 0x3EF594, 0x3EF3D0, 0],
	"icon_lz_1": [0, 0, 0, 0x3EF60C, 0x3EF448, 0],
	"icon_palette_0": [0x20, 0x3E5C3C, 0x3E5C98, 0x3EF2EC, 0x3EF128, 0x5A082C],
	"icon_palette_1": [0x20, 0x3E5CDC, 0x3E5D38, 0x3EF30C, 0x3EF148, 0x5A08CC],
	"frame_tiles": [0, 0x3E7758, 0x3E77B4, 0, 0, 0x5A1C58],
	"frame_palette": [0x20, 0x3E7738, 0x3E7794, 0, 0, 0x5A1C38],
	"frame_map": [0, 0x3E7790, 0x3E77EC, 0, 0, 0x5A1C90],
	"fly_tiles": [0, 0x3E7868, 0x3E78C4, 0x3F1978, 0x3F17B4, 0x5A1D68],
	"fly_palette": [0x20, 0x3E7848, 0x3E78A4, 0, 0, 0x5A1D48],
	"heal_locations": [[0x96, 0x96, 0x144, 0x144, 0x96], 0x3E793C, 0x3E7998, 0x3F2F50, 0x3F2D8C, 0x5A1E3C],
	"dungeon_tiles": [0, 0, 0, 0x3F1948, 0x3F1784, 0],
	"misc_palette": [0x20, 0, 0, 0x3EF32C, 0x3EF168, 0],
	"top_palette": [0x20, 0, 0, 0x3EF2AC, 0x3EF0E8, 0],
	"edge_tiles": [0, 0, 0, 0x3F03A0, 0x3F01DC, 0],
	"edge_map": [0, 0, 0, 0x3F0E7C, 0x3F0CB8, 0],
	"edge_palette": [0x20, 0, 0, 0x3EF414, 0x3EF250, 0],
	"edge_top_left": [0, 0, 0, 0x3F133C, 0x3F1178, 0],
	"edge_mid_left": [0, 0, 0, 0x3F15C0, 0x3F13FC, 0],
	"edge_bottom_left": [0, 0, 0, 0x3F17A8, 0x3F15E4, 0],
	"edge_top_right": [0, 0, 0, 0x3F145C, 0x3F1298, 0],
	"edge_mid_right": [0, 0, 0, 0x3F16B0, 0x3F14EC, 0],
	"edge_bottom_right": [0, 0, 0, 0x3F1874, 0x3F16B0, 0],
	"background_tiles": [0, 0, 0, 0x3F19E8, 0x3F1824, 0],
	"background_map": [0, 0, 0, 0x3F1A10, 0x3F184C, 0],
	"switch_tiles": [0, 0, 0, 0x3F05F0, 0x3F042C, 0],
	"switch_map_1": [0, 0, 0, 0x3F10F4, 0x3F0F30, 0],
	"switch_map_3": [0, 0, 0, 0x3F0F8C, 0x3F0DC8, 0],
	"switch_map_all": [0, 0, 0, 0x3F1200, 0x3F103C, 0],
	"popup_tiles": [0x1680, 0, 0, 0, 0, 0x57C684],
	"popup_edges": [0x1680, 0, 0, 0, 0, 0x57DD04],
	"popup_palettes": [0xC0, 0, 0, 0, 0, 0x57F384],
	"popup_underwater": [0x20, 0, 0, 0, 0, 0x57F444],
	"popup_themes": [0x68, 0, 0, 0, 0, 0x57F464],
	"switch_left": [0, 0, 0, 0x3EF434, 0x3EF270, 0],
	"switch_right": [0, 0, 0, 0x3EF4C0, 0x3EF2FC, 0],
	"switch_palette": [0x20, 0, 0, 0x3EF3F4, 0x3EF230, 0],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String: # `names`: every section's text in order, each with its EOS.
	var table: Array = NAME_TABLES[game]
	var names := PackedByteArray()
	names.resize(int(table[4]))
	names.fill(Gen3Text.EOS)
	for row: int in int(table[3]):
		var at: int = Gen3Layout.rom_offset(rom.u32le(int(table[0]) + row * int(table[1]) + int(table[2])))
		var length: int = Gen3Text.span(rom.id, rom.bytes(), at, NAME_LIMIT) if at >= 0 else 0
		if length <= 0:
			return "Region map section %d has no name." % row
		names.append_array(rom.slice(at, length))
	put.call("names", names, 0)
	return _dungeons(rom, game, put) if PREVIEWS[game] != 0 else ""


static func _dungeons(rom: RomFile, game: int, put: Callable) -> String:
	put.call("previews", rom.slice(PREVIEWS[game], PREVIEW_ROWS * 16), PREVIEWS[game])
	for row: int in PREVIEW_ROWS:
		var at: int = PREVIEWS[game] + row * 16
		var section: int = rom.u8(at)
		for part: int in 3:
			var run: PackedByteArray = Gen3Assets.pointed(rom, at, part + 1, 0x60 if part == 2 else Gen3Assets.LZ)
			if run.is_empty():
				return "Map preview %d is not a picture." % section
			put.call("preview_%s_%d" % [["tiles", "map", "palette"][part], section], run, at)
	for row: int in GUIDE_ROWS:
		var at: int = GUIDES[game] + row * 12
		var text: int = Gen3Layout.rom_offset(rom.u32le(at + 8))
		var length: int = Gen3Text.span(rom.id, rom.bytes(), text, GUIDE_LIMIT) if text >= 0 else 0
		if length <= 0:
			return "Dungeon guide %d has no text." % row
		put.call("guide_%d" % rom.u16le(at), rom.slice(text, length), text)
	return ""
