class_name Gen3BagAssets
extends RefCounted # The bag's, TM CASE's and BERRY POUCH's graphics, item icons and `gItems`' use functions, by [Gen3Assets]' `bag_ui` section.

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"screen_tiles": [LZ, 0xE76728, 0xE76728, 0xE830CC, 0xE8314C, 0xD9A620],
	"screen_map": [LZ, 0, 0, 0xE832C0, 0xE83340, 0xD9A88C],
	"screen_map_flat": [0x800, 0xE77004, 0xE77004, 0, 0, 0],
	"labels_map": [0x800, 0xE96EC8, 0xE96EC8, 0, 0, 0],
	"deposit_map": [LZ, 0, 0, 0xE83444, 0xE834C4, 0],
	"screen_palette": [LZ, 0xE76F94, 0xE76F94, 0xE835B4, 0xE83634, 0xD9A588],
	"female_palette": [LZ, 0xE76FCC, 0xE76FCC, 0xE83604, 0xE83684, 0xD9A5D4],
	"window_palette": [0x20, 0, 0, 0x4530F8, 0x452B28, 0],
	"bag_male": [LZ, 0xE75024, 0xE75024, 0xE8362C, 0xE836AC, 0xD98E84],
	"bag_female": [LZ, 0xE75BA0, 0xE75BA0, 0xE83DBC, 0xE83E3C, 0xD99A00],
	"battle_map": [LZ, 0, 0, 0, 0, 0xD9AE04],
	"battle_palette": [LZ, 0, 0, 0, 0, 0xD9AF44],
	"battle_bag": [LZ, 0, 0, 0, 0, 0xD9A9EC],
	"battle_bag_palettes": [LZ, 0, 0, 0, 0, 0xD9ADD0],
	"bag_palette": [LZ, 0xE76700, 0xE76700, 0xE84560, 0xE845E0, 0xD9A560],
	"spinner": [0x80, 0x3C1748, 0x3C17A4, 0, 0, 0x57F584],
	"spinner_palette": [0x20, 0x3C1728, 0x3C1784, 0, 0, 0x57F564],
	"swap_line": [LZ, 0, 0, 0xE84588, 0xE84608, 0xD9AF6C],
	"swap_palette": [LZ, 0, 0, 0xE845C8, 0xE84648, 0xD9AFAC],
	"hm_icon": [0x80, 0, 0, 0xE99118, 0xE99198, 0xDC6378],
	"select_icon": [0xC0, 0, 0, 0x452FDC, 0x452A0C, 0x6140A4],
	"arrows": [LZ, 0, 0, 0x463388, 0x462DB8, 0x6142C8],
	"arrows_palette": [0x20, 0x3E5964, 0x3E59C0, 0x463368, 0x462D98, 0x6142A8],
	"arrow_up": [0x40, 0x3E5824, 0x3E5880, 0, 0, 0],
	"arrow_down": [0x40, 0x3E5864, 0x3E58C0, 0, 0, 0],
	"arrow_left": [0x40, 0x3E58A4, 0x3E5900, 0, 0, 0],
	"arrow_right": [0x40, 0x3E58E4, 0x3E5940, 0, 0, 0],
	"info_icons": [0x2000, 0, 0, 0xE95DDC, 0xE95E5C, 0xDC4378],
	"info_palette_0": [0x20, 0, 0, 0xE95D9C, 0xE95E1C, 0xDC4318],
	"info_palette_1": [0x20, 0, 0, 0xE95DBC, 0xE95E3C, 0xDC4338],
	"money_label": [LZ, 0xE77A5C, 0xE77A5C, 0, 0, 0xD9B230],
	"money_palette": [LZ, 0xE77900, 0xE77900, 0, 0, 0xD9B0C8],
	"item_pc_tiles": [LZ, 0, 0, 0xE85090, 0xE85110, 0],
	"item_pc_map": [LZ, 0, 0, 0xE85458, 0xE854D8, 0],
	"item_pc_palette": [LZ, 0, 0, 0xE85408, 0xE85488, 0],
	"case_tiles": [LZ, 0, 0, 0xE845D8, 0xE84658, 0],
	"case_menu_map": [LZ, 0, 0, 0xE84A24, 0xE84AA4, 0],
	"case_map": [LZ, 0, 0, 0xE84B70, 0xE84BF0, 0],
	"case_male_palette": [LZ, 0, 0, 0xE84CB0, 0xE84D30, 0],
	"case_female_palette": [LZ, 0, 0, 0xE84D20, 0xE84DA0, 0],
	"disc": [LZ, 0, 0, 0xE84D90, 0xE84E10, 0],
	"disc_palettes": [LZ, 0, 0, 0xE84F20, 0xE84FA0, 0],
	"disc_dragon_palette": [LZ, 0, 0, 0xE85068, 0xE850E8, 0],
	"pouch_tiles": [LZ, 0, 0, 0xE859D0, 0xE85A50, 0],
	"pouch_map": [LZ, 0, 0, 0xE85C44, 0xE85CC4, 0],
	"pouch_palette": [LZ, 0, 0, 0xE85BA4, 0xE85C24, 0],
	"pouch_female_palette": [LZ, 0, 0, 0xE85BF4, 0xE85C74, 0],
	"pouch": [LZ, 0, 0, 0xE8560C, 0xE8568C, 0],
	"pouch_sprite_palette": [LZ, 0, 0, 0xE85C1C, 0xE85C9C, 0],
}
const ICONS: Array = [[0, 0], [0, 0], [0x3D4304, 376], [0x3D4140, 376], [0x614410, 378]] # `gItemIconTable` and its rows, the last being the list's own arrow.
const ICON_BYTES: int = 0x120
const PALETTE_BYTES: int = 0x20
const FIELD_USE_AT: int = 28
const BATTLE_USE_AT: int = 36
const FIELD_USES: Dictionary = { # `fieldUseFunc` by what it does, in [Gen3ItemUse]'s names and the order its bytes count.
	"none": [0xCA710, 0xCA710, 0xA224C, 0xA2220, 0xFE820],
	"mail": [0xC91B4, 0xC91B4, 0xA11FC, 0xA11D0, 0xFD278],
	"bike": [0xC91EC, 0xC91EC, 0xA1240, 0xA1214, 0xFD298],
	"rod": [0xC9398, 0xC9398, 0xA134C, 0xA1320, 0xFD428],
	"itemfinder": [0xC9400, 0xC9400, 0xA144C, 0xA1420, 0xFD490],
	"pokeblock_case": [0xC9AE8, 0xC9AE8, 0, 0, 0xFDB6C],
	"coin_case": [0xC9B58, 0xC9B58, 0xA1474, 0xA1448, 0xFDC34],
	"powder_jar": [0, 0, 0xA14FC, 0xA14D0, 0xFDCA4],
	"wailmer_pail": [0xC9D50, 0xC9D50, 0, 0, 0xFDDA4],
	"medicine": [0xC9DD0, 0xC9DD0, 0xA16F4, 0xA16C8, 0xFDEA0],
	"reduce_ev": [0, 0, 0, 0, 0xFDEBC],
	"sacred_ash": [0xC9DEC, 0xC9DEC, 0xA1780, 0xA1754, 0xFDED8],
	"pp_recovery": [0xC9E5C, 0xC9E5C, 0xA1710, 0xA16E4, 0xFDEF4],
	"pp_up": [0xC9E78, 0xC9E78, 0xA172C, 0xA1700, 0xFDF10],
	"rare_candy": [0xC9E94, 0xC9E94, 0xA1748, 0xA171C, 0xFDF2C],
	"machine": [0xC9EB0, 0xC9EB0, 0, 0, 0xFDF48],
	"repel": [0xCA034, 0xCA034, 0xA19AC, 0xA1980, 0xFE0BC],
	"flute": [0xCA0FC, 0xCA0FC, 0xA1AA8, 0xA1A7C, 0xFE234],
	"escape_rope": [0xCA204, 0xCA204, 0xA1BC0, 0xA1B94, 0xFE334],
	"stone": [0xCA248, 0xCA248, 0xA1764, 0xA1738, 0xFE378],
	"enigma_berry": [0xCA540, 0xCA540, 0xA207C, 0xA2050, 0xFE650],
	"poke_flute": [0, 0, 0xA1580, 0xA1554, 0],
	"tm_case": [0, 0, 0xA179C, 0xA1770, 0],
	"berry_pouch": [0, 0, 0xA1834, 0xA1808, 0],
	"teachy_tv": [0, 0, 0xA1900, 0xA18D4, 0],
	"town_map": [0, 0, 0xA1C74, 0xA1C48, 0],
	"fame_checker": [0, 0, 0xA1D0C, 0xA1CE0, 0],
	"vs_seeker": [0, 0, 0xA1DB0, 0xA1D84, 0],
}
const BATTLE_USES: Dictionary = { # `battleUseFunc`.
	"none": [0, 0, 0, 0, 0],
	"ball": [0xCA264, 0xCA264, 0xA1E30, 0xA1E04, 0xFE394],
	"medicine": [0xCA414, 0xCA414, 0xA1FD0, 0xA1FA4, 0xFE590],
	"pp_recovery": [0xCA44C, 0xCA44C, 0xA2008, 0xA1FDC, 0xFE5C8],
	"stat_increase": [0xCA330, 0xCA330, 0xA1E90, 0xA1E64, 0xFE4B8],
	"escape": [0xCA4E8, 0xCA4E8, 0xA2024, 0xA1FF8, 0xFE5E4],
	"enigma_berry": [0xCA66C, 0xCA66C, 0xA21A8, 0xA217C, 0xFE77C],
	"sacred_ash": [0, 0, 0xA1FEC, 0xA1FC0, 0xFE5AC],
	"poke_flute": [0, 0, 0xA1E78, 0xA1E4C, 0],
	"berry_pouch": [0, 0, 0xA18CC, 0xA18A0, 0],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var layout: Dictionary = Gen3Layout.for_id(rom.id)
	var items: int = int(layout["items"])
	put.call("field_uses", _uses(rom, game, items + FIELD_USE_AT, int(layout["item_count"]), FIELD_USES), items)
	put.call("battle_uses", _uses(rom, game, items + BATTLE_USE_AT, int(layout["item_count"]), BATTLE_USES), items)
	var tiles := PackedByteArray()
	var palettes := PackedByteArray()
	for item: int in int(ICONS[game][1]):
		var icon: PackedByteArray = Gen3Assets.pointed(rom, int(ICONS[game][0]), item * 2, LZ)
		var palette: PackedByteArray = Gen3Assets.pointed(rom, int(ICONS[game][0]), item * 2 + 1, LZ)
		if icon.size() < ICON_BYTES or palette.size() < PALETTE_BYTES:
			return "item icon %d is not at 0x%X." % [item, int(ICONS[game][0]) + item * 8]
		tiles.append_array(icon.slice(0, ICON_BYTES))
		palettes.append_array(palette.slice(0, PALETTE_BYTES))
	if not tiles.is_empty():
		put.call("icon_tiles", tiles, int(ICONS[game][0]))
		put.call("icon_palettes", palettes, int(ICONS[game][0]))
	return ""


static func _uses(rom: RomFile, game: int, at: int, count: int, uses: Dictionary) -> PackedByteArray: # A byte per item, the number of its function's row.
	var rows: Dictionary = {}
	for number: int in uses.size():
		var function: int = int(uses.values()[number][game])
		if function != 0:
			rows[0x08000001 + function] = number
	var bytes := PackedByteArray()
	for item: int in count:
		bytes.append(int(rows.get(rom.u32le(at + item * Gen3Layout.ITEM_SIZE), 0)))
	return bytes
