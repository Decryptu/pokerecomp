class_name Gen3DexAssets
extends RefCounted # Provider `dex`: each engine's Pokédex pages, its orders, the footprints and FireRed's habitat pages.

const LZ: int = Gen3Assets.LZ
const TABLE: Dictionary = {
	"tiles": [LZ, 0xE86758, 0xE86758, 0, 0, 0xDC1934],
	"sprites": [LZ, 0xE874C8, 0xE874C8, 0, 0, 0xDC234C],
	"list_map": [LZ, 0xE96738, 0xE96738, 0, 0, 0xDC2C5C],
	"underlay_map": [LZ, 0xE9C6DC, 0xE9C6DC, 0, 0, 0xDC2DAC],
	"start_map": [LZ, 0xE96888, 0xE96888, 0, 0, 0xDC2A08],
	"results_map": [LZ, 0xE96994, 0xE96994, 0, 0, 0xDC2B1C],
	"bar_map": [LZ, 0xE96ACC, 0xE96ACC, 0, 0, 0xDC2F5C],
	"subbar_map": [LZ, 0xE96B58, 0xE96B58, 0, 0, 0xDC2FEC],
	"info_map": [LZ, 0xE96BD4, 0xE96BD4, 0, 0, 0xDC3080],
	"cry_map": [LZ, 0x39F8B8, 0x39F700, 0, 0, 0xDC3198],
	"size_map": [LZ, 0x39F9A0, 0x39F7E8, 0, 0, 0xDC2E6C],
	"palette": [0xC0, 0xE87AF4, 0xE87AF4, 0, 0, 0xDC16F4],
	"national_palette": [0xC0, 0x39F754, 0x39F59C, 0, 0, 0xDC1874],
	"results_palette": [0xC0, 0x39F694, 0x39F4DC, 0, 0, 0xDC17B4],
	"search_tiles": [LZ, 0xE87DB0, 0xE87DB0, 0, 0, 0xDC3304],
	"search_map": [LZ, 0xE96D2C, 0xE96D2C, 0, 0, 0xDC3870],
	"search_map_hoenn": [LZ, 0, 0, 0, 0, 0xDC3A0C],
	"search_palette": [0x80, 0xE882D8, 0xE882D8, 0, 0, 0xDC3284],
	"labels": [LZ, 0x39FA94, 0x39F8DC, 0, 0, 0],
	"ball": [0x40, 0, 0, 0, 0, 0x55D2BE],
	"order_name": [0x336, 0x39FADC, 0x39F924, 0x444030, 0x443E6C, 0x55C6A4],
	"order_weight": [0x304, 0x39FE12, 0x39FC5A, 0x444366, 0x4441A2, 0x55C9DA],
	"order_height": [0x304, 0x3A0116, 0x39FF5E, 0x44466A, 0x4444A6, 0x55CCDE],
	"order_type": [0x336, 0, 0, 0x44496E, 0x4447AA, 0],
	"area_tiles": [LZ, 0, 0, 0, 0, 0x61D1A0],
	"area_map": [LZ, 0, 0, 0, 0, 0x61DEF4],
	"area_palette": [0x60, 0, 0, 0, 0, 0x61D140],
	"glow_tiles": [LZ, 0x3F8454, 0x3F84B0, 0, 0, 0x5B3DB4],
	"glow_palette": [0x20, 0x3F8434, 0x3F8490, 0, 0, 0x5B3D94],
	"marker_tiles": [0x80, 0x3F85F8, 0x3F8654, 0, 0, 0x5B406C],
	"marker_palette": [0x20, 0x3F85D8, 0x3F8634, 0, 0, 0x5B404C],
	"unknown_tiles": [LZ, 0xE87BB4, 0xE87BB4, 0, 0, 0xDC4140],
	"unknown_palette": [0x20, 0xE87D90, 0xE87D90, 0, 0, 0xDC4120],
	"silhouette": [0x20, 0x3B4EE0, 0x3B4F3C, 0, 0, 0x56E610],
	"wave_tile": [0x20, 0x3FB734, 0x3FB790, 0, 0, 0x5B8C10],
	"wave_palette": [0x20, 0x3FB714, 0x3FB770, 0, 0, 0x5B8BF0],
	"wave_colors": [0x20, 0x3FB756, 0x3FB7B2, 0, 0, 0x5B8C32],
	"meter_tiles": [LZ, 0x3FAF58, 0x3FAFB4, 0, 0, 0x5B8438],
	"meter_map": [0xA0, 0x3FAE98, 0x3FAEF4, 0, 0, 0x5B8378],
	"meter_palette": [0x20, 0x3FAF38, 0x3FAF94, 0, 0, 0x5B8418],
	"needle_tiles": [0x800, 0x3FA698, 0x3FA6F4, 0, 0, 0x5B7B78],
	"needle_palette": [0x20, 0x3FA678, 0x3FA6D4, 0, 0, 0x5B7B58],
	"kanto_tiles": [LZ, 0, 0, 0x4402E4, 0x440120, 0],
	"national_tiles": [LZ, 0, 0, 0x44041C, 0x440258, 0],
	"kanto_colors": [0x200, 0, 0, 0x440538, 0x440374, 0],
	"national_colors": [0x200, 0, 0, 0x440750, 0x44058C, 0],
	"page_tiles": [LZ, 0, 0, 0x440194, 0x43FFD0, 0],
	"page_map": [0x80, 0, 0, 0x4522EC, 0x451D1C, 0],
	"cursor_colors": [0x18, 0, 0, 0x440738, 0x440574, 0],
	"caught": [0x40, 0, 0, 0x443670, 0x4434AC, 0],
	"ellipse": [0x2C0, 0, 0, 0x443D70, 0x443BAC, 0],
	"silhouette_colors": [0x20, 0, 0, 0x4523C8, 0x451DF8, 0],
	"area_markers": [0x140, 0, 0, 0x4635E0, 0x463010, 0],
	"icon_Cave": [LZ, 0, 0, 0x440950, 0x44078C, 0],
	"icon_Cave_palette": [0x20, 0, 0, 0x443490, 0x4432CC, 0],
	"icon_Urban": [LZ, 0, 0, 0x440C48, 0x440A84, 0],
	"icon_Urban_palette": [0x20, 0, 0, 0x4434B0, 0x4432EC, 0],
	"icon_Forest": [LZ, 0, 0, 0x44119C, 0x440FD8, 0],
	"icon_Forest_palette": [0x20, 0, 0, 0x4434F0, 0x44332C, 0],
	"icon_Grassland": [LZ, 0, 0, 0x44152C, 0x441368, 0],
	"icon_Grassland_palette": [0x20, 0, 0, 0x443510, 0x44334C, 0],
	"icon_QuestionMark": [LZ, 0, 0, 0x441878, 0x4416B4, 0],
	"icon_QuestionMark_palette": [0x20, 0, 0, 0x443530, 0x44336C, 0],
	"icon_Mountain": [LZ, 0, 0, 0x441AB0, 0x4418EC, 0],
	"icon_Mountain_palette": [0x20, 0, 0, 0x443550, 0x44338C, 0],
	"icon_Rare": [LZ, 0, 0, 0x441DC4, 0x441C00, 0],
	"icon_Rare_palette": [0x20, 0, 0, 0x443570, 0x4433AC, 0],
	"icon_Sea": [LZ, 0, 0, 0x442074, 0x441EB0, 0],
	"icon_Sea_palette": [0x20, 0, 0, 0x443590, 0x4433CC, 0],
	"icon_Numerical": [LZ, 0, 0, 0x4422AC, 0x4420E8, 0],
	"icon_Numerical_palette": [0x20, 0, 0, 0x4435B0, 0x4433EC, 0],
	"icon_RoughTerrain": [LZ, 0, 0, 0x442554, 0x442390, 0],
	"icon_RoughTerrain_palette": [0x20, 0, 0, 0x4435D0, 0x44340C, 0],
	"icon_WatersEdge": [LZ, 0, 0, 0x4428A8, 0x4426E4, 0],
	"icon_WatersEdge_palette": [0x20, 0, 0, 0x4435F0, 0x44342C, 0],
	"icon_Type": [LZ, 0, 0, 0x442C30, 0x442A6C, 0],
	"icon_Type_palette": [0x20, 0, 0, 0x443610, 0x44344C, 0],
	"icon_Lightest": [LZ, 0, 0, 0x442F68, 0x442DA4, 0],
	"icon_Lightest_palette": [0x20, 0, 0, 0x443630, 0x44346C, 0],
	"icon_Smallest": [LZ, 0, 0, 0x4431FC, 0x443038, 0],
	"icon_Smallest_palette": [0x20, 0, 0, 0x443650, 0x44348C, 0],
	"icon_Cancel": [LZ, 0, 0, 0x440F60, 0x440D9C, 0],
	"icon_Cancel_palette": [0x20, 0, 0, 0x4434D0, 0x44330C, 0],
	"icon_AtoZ": [LZ, 0, 0, 0xE9C16C, 0xE9C1EC, 0],
	"icon_AtoZ_palette": [0x20, 0, 0, 0xE9C14C, 0xE9C1CC, 0],
	"map_Kanto": [LZ, 0, 0, 0x443690, 0x4434CC, 0],
	"map_OneIsland": [LZ, 0, 0, 0x443980, 0x4437BC, 0],
	"map_TwoIsland": [LZ, 0, 0, 0x4439F8, 0x443834, 0],
	"map_ThreeIsland": [LZ, 0, 0, 0x443A6C, 0x4438A8, 0],
	"map_FourIsland": [LZ, 0, 0, 0x443AE8, 0x443924, 0],
	"map_FiveIsland": [LZ, 0, 0, 0x443B68, 0x4439A4, 0],
	"map_SixIsland": [LZ, 0, 0, 0x443C20, 0x443A5C, 0],
	"map_SevenIsland": [LZ, 0, 0, 0x443CC4, 0x443B00, 0],
	"area_tiles_kanto": [LZ, 0, 0, 0x46349C, 0x462ECC, 0],
	"area_colors": [0x20, 0, 0, 0x46347C, 0x462EAC, 0],
	"area_sections": [0x174, 0, 0, 0x4641A8, 0x463BD8, 0],
	"arrows": [LZ, 0, 0, 0x463388, 0x462DB8, 0],
	"arrows_palette": [0x20, 0, 0, 0x463368, 0x462D98, 0],
	"outline": [LZ, 0, 0, 0x4633F8, 0x462E28, 0],
	"info_icons": [0x2000, 0, 0, 0xE95DDC, 0xE95E5C, 0],
	"info_palette_0": [0x20, 0, 0, 0xE95D9C, 0xE95E1C, 0],
	"info_palette_1": [0x20, 0, 0, 0xE95DBC, 0xE95E3C, 0],
}
const FOOTPRINTS: Array[int] = [0x3B4F00, 0x3B4F5C, 0x43FB20, 0x43F95C, 0x56E694]
const FOOTPRINT_COUNT: int = 413
const FOOTPRINT_SIZE: int = 32
const UNKNOWN_PICTURES: Array[Vector2i] = [Vector2i(0x1E836C, 0x1EA5CC), Vector2i(0x1E82FC, 0x1EA55C), Vector2i(0x23511C, 0x23737C), Vector2i(0x2350F8, 0x237358), Vector2i(0x30A18C, 0x303678)] # `gMonFrontPicTable` and `gMonPaletteTable`, whose species 0 is the question mark.
const HABITATS: Array[int] = [0, 0, 0x452CAC, 0x4526DC, 0] # `gDexCategories`: pages and their count, each page up to four species.
const HABITAT_COUNT: int = 9
const PAGE_MONS: int = 4


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var footprints := PackedByteArray()
	for species: int in FOOTPRINT_COUNT:
		footprints.append_array(Gen3Assets.pointed(rom, FOOTPRINTS[game], species, FOOTPRINT_SIZE))
	if footprints.size() != FOOTPRINT_COUNT * FOOTPRINT_SIZE:
		return "A footprint leaves the dump."
	put.call("footprints", footprints, 0)
	put.call("unknown_tiles_pic", Gen3Assets.pointed(rom, UNKNOWN_PICTURES[game].x, 0, LZ), 0)
	put.call("unknown_palette_pic", Gen3Assets.pointed(rom, UNKNOWN_PICTURES[game].y, 0, LZ), 0)
	return _habitats(rom, HABITATS[game], put) if HABITATS[game] != 0 else ""


static func _habitats(rom: RomFile, table: int, put: Callable) -> String: # `habitat_%d` is five halfwords a page: the count, then its species.
	for habitat: int in HABITAT_COUNT:
		var pages: int = Gen3Layout.rom_offset(rom.u32le(table + habitat * 8))
		var out := PackedByteArray()
		for page: int in rom.u8(table + habitat * 8 + 4):
			var count: int = rom.u8(pages + page * 8 + 4)
			var row: PackedByteArray = Gen3Assets.pointed(rom, pages, page * 2, count * 2)
			if count < 1 or count > PAGE_MONS or row.is_empty():
				return "Habitat %d has no page %d." % [habitat, page]
			out.append_array([count, 0])
			row.resize(PAGE_MONS * 2)
			out.append_array(row)
		put.call("habitat_%d" % habitat, out, pages)
	return ""
