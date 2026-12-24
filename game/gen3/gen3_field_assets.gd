class_name Gen3FieldAssets
extends RefCounted # What field_specials.c, trade.c, roamer.c and mirage_tower.c read for the scripts, by [Gen3Assets]' `field` section.

const TRADE_BYTES: int = 60
const TABLE: Dictionary = {
	"trades": [[0xB4, 0xB4, 0x21C, 0x21C, 0xF0], 0x215ADC, 0x215A6C, 0x26CFFC, 0x26CFDC, 0x338ED0],
	"decorations": [[0xF20, 0xF20, 0xF20, 0xF20, 0xF20], 0x3EB6E0, 0x3EB73C, 0x455758, 0x455188, 0x5A5C08],
	"deoxys_rock": [[0, 0, 0x160, 0x160, 0x160], 0, 0, 0x3F6276, 0x3F60B2, 0x5B3280], # A palette to each stage of Birth Island's puzzle.
	"league_lights": [[0, 0, 0x180, 0x180, 0], 0, 0, 0x3F5FC0, 0x3F5DFC, 0],
	"champion_lights": [[0, 0, 0x120, 0x120, 0], 0, 0, 0x3F6140, 0x3F5F7C, 0],
	"kabutops_fossil": [[0, 0, 0x800, 0x800, 0], 0, 0, 0x3E1010, 0x3E0E4C, 0],
	"kabutops_fossil_palette": [[0, 0, 0x20, 0x20, 0], 0, 0, 0x3E1810, 0x3E164C, 0],
	"aerodactyl_fossil": [[0, 0, 0x800, 0x800, 0], 0, 0, 0x3E07F0, 0x3E062C, 0],
	"aerodactyl_fossil_palette": [[0, 0, 0x20, 0x20, 0], 0, 0, 0x3E0FF0, 0x3E0E2C, 0],
	"mirage_tower": [[0, 0, 0, 0, 0x920], 0, 0, 0, 0, 0x617274],
	"mirage_fossil": [[0, 0, 0, 0, 0x80], 0, 0, 0, 0, 0x617C44],
	"mirage_crumbles": [[0, 0, 0, 0, 0x80], 0, 0, 0, 0, 0x617CC4],
	"outbreaks": [[0x3C, 0x3C, 0, 0, 0x3C], 0x3D1414, 0x3D1470, 0, 0, 0x58D094], # Five swarms of [constant Gen3Television.OUTBREAK_BYTES].
	"bard": [[0x15244, 0x15244, 0, 0, 0x15018], 0x41701C, 0x41707C, 0, 0, 0x5F5494], # Of [Gen3BardSong]: every word's sounds, their lengths and their pitches.
	"stories": [[0x240, 0x240, 0, 0, 0x240], 0x3E53FC, 0x3E5458, 0, 0, 0x59F048], # Of [Gen3MauvilleMan]; the texts below are its own pointers'.
	"lady_looks": [[0, 0, 0, 0, 0x10], 0, 0, 0, 0, 0x60B074], # Of [Gen3LilycoveLady].
	"lady_questions": [[0, 0, 0, 0, 0x120], 0, 0, 0, 0, 0x60B084],
	"lady_answers": [[0, 0, 0, 0, 0x20], 0, 0, 0, 0, 0x60B1E4],
	"lady_prizes": [[0, 0, 0, 0, 0x20], 0, 0, 0, 0, 0x60B204],
	"lady_wishes": [[0, 0, 0, 0, 0xB0], 0, 0, 0, 0, 0x60B23C],
	"lady_rewards": [[0, 0, 0, 0, 0xC], 0, 0, 0, 0, 0x60B304],
	"lady_species": [[0, 0, 0, 0, 0xA], 0, 0, 0, 0, 0x60B34C],
	"trader_goods": [[4, 4, 0, 0, 4], 0x3F6304, 0x3F6360, 0, 0, 0x5B09F4], # Of [Gen3MauvilleMan].
	"exchange_goods": [[0, 0, 0, 0, 0x44], 0, 0, 0, 0, 0x5B312C], # What each of the four corners shows by row, its last row none.
	"frontier_tutors": [[0, 0, 0, 0, 0x28], 0, 0, 0, 0, 0x5B31F8], # Ten moves to each of the two.
	"gate_0": [[0x200, 0x200, 0, 0, 0x200], 0x3D5A28, 0x3D5A84, 0, 0, 0x58E948], # rotating_gate.c, by `GATE_SHAPE_*`.
	"gate_1": [[0x800, 0x800, 0, 0, 0x800], 0x3D2A28, 0x3D2A84, 0, 0, 0x58EB48],
	"gate_2": [[0x800, 0x800, 0, 0, 0x800], 0x3D3228, 0x3D3284, 0, 0, 0x58F348],
	"gate_3": [[0x800, 0x800, 0, 0, 0x800], 0x3D3A28, 0x3D3A84, 0, 0, 0x58FB48],
	"gate_4": [[0x200, 0x200, 0, 0, 0x200], 0x3D5C28, 0x3D5C84, 0, 0, 0x590348],
	"gate_5": [[0x800, 0x800, 0, 0, 0x800], 0x3D4228, 0x3D4284, 0, 0, 0x590548],
	"gate_6": [[0x800, 0x800, 0, 0, 0x800], 0x3D4A28, 0x3D4A84, 0, 0, 0x590D48],
	"gate_7": [[0x800, 0x800, 0, 0, 0x800], 0x3D5228, 0x3D5284, 0, 0, 0x591548],
	"finder_arrows": [0x280, 0, 0, 0x464530, 0x463F60, 0], # itemfinder.c's four arrows and star.
	"renewable_items": [0x1A4, 0, 0, 0x479D94, 0x479680, 0],
	"roamer_locations": [[0x7E, 0x7E, 0xB6, 0xB6, 0x7E], 0x402E9C, 0x402EF8, 0x466CB8, 0x4665A4, 0x5CEC30],
}
const DECOR_BYTES: int = 32
const DECOR_COUNT: int = 121
const DECOR_LIMITS: Array[int] = [10, 10, 10, 30, 30, 10, 40, 10] # Desks, chairs, plants, ornaments, mats, posters, dolls, cushions.
const RUNS: Dictionary = { # Texts that lie one after another: how many, then the first.
	"compatibility": [[4, 4, 4, 4, 4], 0x42CB9A, 0x42CBFA, 0x41E3AC, 0x41E1E8, 0x5EF7DA],
	"link_board": [[3, 3, 0, 0, 3], 0x42CA04, 0x42CA64, 0, 0, 0x5EF68D], # Whose results, the totals and the columns' heads.
	"tower_joints": [[7, 7, 0, 0, 7], 0x400E3F, 0x400E9B, 0, 0, 0x5CCB79], # What stands between the names of those kept out.
	"tower_records": [[7, 7, 0, 0, 0], 0x42CA5D, 0x42CABD, 0, 0, 0], # The title, both levels, the streak, and which one it is.
	"frontier_results": [[0, 0, 0, 0, 28], 0, 0, 0, 0, 0x5EE158], # Eleven titles by facility and mode, both levels, then the words around the numbers.
	"link_dashes": [[2, 2, 0, 0, 2], 0x42CA50, 0x42CAB0, 0, 0, 0x5B3D84],
	"crush_rankings": [[0, 0, 3, 3, 3], 0, 0, 0x41D188, 0x41CFC4, 0x5ED8D0], # The board's two titles, and whose speed a row holds.
	"jump_records": [[0, 0, 4, 4, 4], 0, 0, 0x41CBD3, 0x41CA0F, 0x5EDE8D], # A wireless game's title, then its three records.
	"dodrio_records": [[0, 0, 4, 4, 4], 0, 0, 0x41CD0F, 0x41CB4B, 0x5EDCE5],
	"crush_speed": [[0, 0, 1, 1, 1], 0, 0, 0x41D108, 0x41CF44, 0x5ED850],
	"powder": [[0, 0, 1, 1, 1], 0, 0, 0x4166C5, 0x416501, 0x5EDCDE],
	"pyramid_asks": [[0, 0, 0, 0, 2], 0, 0, 0, 0, 0x252CA7], # Whether to rest, then whether to leave for good.
	"level_modes": [[0, 0, 0, 0, 2], 0, 0, 0, 0, 0x5EAEB1],
	"apprentice_gift": [[0, 0, 0, 0, 2], 0, 0, 0, 0, 0x5ED193], # Whether to have a Pokémon hold something after all.
	"safari_window": [[1, 1, 1, 1, 1], 0x42C4BD, 0x42C51D, 0x416319, 0x416155, 0x5EE6FF], # The START menu's count of balls, and FireRed's of steps.
	"pyramid_window": [[0, 0, 0, 0, 1], 0, 0, 0, 0, 0x5EE716],
	"white_out": [[0, 0, 2, 2, 0], 0, 0, 0x41B5C4, 0x41B400, 0], # To the Center, then back home.
	"giddy_joints": [[2, 2, 0, 0, 2], 0x411362, 0x4113C2, 0, 0, 0x2942FD],
	"list_end": [[1, 1, 0, 0, 1], 0x41087D, 0x4108DD, 0, 0, 0x5EB7EA],
	"lady_name": [[0, 0, 0, 0, 1], 0, 0, 0, 0, 0x5EC6B2],
	"dex_ratings": [[21, 21, 16, 16, 21], 0x1C4536, 0x1C44C6, 0x1A6D8F, 0x1A6D6B, 0x2A5D6C],
}
const POINTERS: Dictionary = { # Tables of text pointers, where a null one reads empty; a seventh number is how far apart they lie.
	"floors": [[16, 16, 16, 16, 16], 0x3F839C, 0x3F83F8, 0x3F5BB4, 0x3F59F0, 0x5B2BB4],
	"seagallop": [[0, 0, 8, 8, 0], 0, 0, 0x3E1850, 0x3E168C, 0],
	"list_menus": [[0, 0, 84, 84, 208], 0, 0, 0x3F5C3C, 0x3F5A78, 0x5B2CF0],
	"glass_workshop": [[8, 8, 0, 0, 0], 0x3F83DC, 0x3F8438, 0, 0, 0],
	"brain_texts": [[0, 0, 0, 0, 28], 0, 0, 0, 0, 0x611D40], # Seven each: lost and won for silver, lost and won for gold.
	"ranking_hall": [[0, 0, 0, 0, 32], 0, 0, 0, 0, 0x611CB0], # Ten boards' title and mode, both levels, then each board's record.
	"pyramid_hints": [[0, 0, 0, 0, 126], 0, 0, 0, 0, 0x613C80], # Six ways of speaking: the exit's four directions, then zero to eight items and zero to seven trainers left.
	"pyramid_floor_names": [[0, 0, 0, 0, 8], 0, 0, 0, 0, 0x510510], # As the START menu has them, then as the banner does.
	"pyramid_banners": [[0, 0, 0, 0, 8], 0, 0, 0, 0, 0x57F544],
	"frontier_maniac": [[0, 0, 0, 0, 30], 0, 0, 0, 0, 0x5B2C50],
	"frontier_gambler": [[0, 0, 0, 0, 24], 0, 0, 0, 0, 0x5B30A4],
	"apprentice_texts": [[0, 0, 0, 0, 288], 0, 0, 0, 0, 0x610EF0], # Seven tables by apprentice, as [constant Gen3Apprentice.MESSAGES] finds its way in them.
	"apprentice_partners": [[0, 0, 0, 0, 80], 0, 0, 0, 0, 0x5DCFD8],
	"nature_girl": [[0, 0, 0, 0, 25], 0, 0, 0, 0, 0x5B3040],
	"exchange_notes": [[0, 0, 0, 0, 34], 0, 0, 0, 0, 0x5B3170],
	"giddy_adjectives": [[8, 8, 0, 0, 8], 0x3E53A4, 0x3E5400, 0, 0, 0x59EFF0],
	"giddy_questions": [[8, 8, 0, 0, 8], 0x3E53C4, 0x3E5420, 0, 0, 0x59F010],
	"story_titles": [[36, 36, 0, 0, 36], 0x3E5400, 0x3E545C, 0, 0, 0x59F04C, 16],
	"story_actions": [[36, 36, 0, 0, 36], 0x3E5404, 0x3E5460, 0, 0, 0x59F050, 16],
	"story_texts": [[36, 36, 0, 0, 36], 0x3E5408, 0x3E5464, 0, 0, 0x59F054, 16],
	"lady_requests": [[0, 0, 0, 0, 6], 0, 0, 0, 0, 0x60B224],
	"lady_friends": [[0, 0, 0, 0, 10], 0, 0, 0, 0, 0x60B310],
	"decor_kinds": [[8, 8, 0, 0, 8], 0x3EC600, 0x3EC65C, 0, 0, 0x5A6B28],
	"decor_actions": [[4, 4, 0, 0, 4], 0x3EC620, 0x3EC67C, 0, 0, 0x5A6B48, 8],
	"decor_action_notes": [[4, 4, 0, 0, 4], 0x3EC640, 0x3EC69C, 0, 0, 0x5A6B68],
	"trader_names": [[4, 4, 0, 0, 4], 0x3F62F4, 0x3F6350, 0, 0, 0x5B09E4],
	"tutor_notes": [[0, 0, 0, 0, 22], 0, 0, 0, 0, 0x5B3228],
	"tv_news_soon": [[4, 4, 0, 0, 5], 0x3D1450, 0x3D14AC, 0, 0, 0x58D108], # By [enum Gen3Television.News], as what follows is by the line a show has come to.
	"tv_news_now": [[4, 4, 0, 0, 5], 0x3D1460, 0x3D14BC, 0, 0, 0x58D11C],
	"tv_news_ending": [[4, 4, 0, 0, 5], 0x3D1470, 0x3D14CC, 0, 0, 0x58D130],
	"tv_fan_letter": [[8, 8, 0, 0, 8], 0x3D148C, 0x3D14E8, 0, 0, 0x58D150],
	"tv_happenings": [[6, 6, 0, 0, 6], 0x3D14AC, 0x3D1508, 0, 0, 0x58D170],
	"tv_opinions": [[5, 5, 0, 0, 5], 0x3D14C4, 0x3D1520, 0, 0, 0x58D188],
	"tv_contest_profile": [[9, 9, 0, 0, 9], 0x3D1540, 0x3D159C, 0, 0, 0x58D204],
	"tv_outbreak": [[1, 1, 0, 0, 1], 0x3D14D8, 0x3D1534, 0, 0, 0x58D19C],
	"tv_tower_profile": [[15, 15, 0, 0, 15], 0x3D1564, 0x3D15C0, 0, 0, 0x58D240],
	"tv_contest_lady": [[0, 0, 0, 0, 4], 0, 0, 0, 0, 0x58D384],
	"tv_name_rater": [[19, 19, 0, 0, 19], 0x3D15A0, 0x3D15FC, 0, 0, 0x58D338],
	"tv_tape": [[9, 9, 0, 0, 9], 0x3D161C, 0x3D1678, 0, 0, 0x58D66C],
}
const DECOR_TILES: int = 9 # Metatiles kept of each decoration; none covers more cells.
const TEXT_LIMIT: int = 0x280
const MONEY_LABEL: Array[int] = [0x3CF5A0, 0x3CF5FC, 0, 0, 0x58C2A4] # The sheet's and, eight bytes on, the palette's compressed rows; FRLG prints the word.


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	for name: String in RUNS:
		var at: int = int(RUNS[name][game + 1])
		var out := PackedByteArray()
		for index: int in int(RUNS[name][0][game]):
			var text: PackedByteArray = read_text(rom, at + out.size())
			if text.is_empty():
				return "%s row %d has no end." % [name, index]
			out.append_array(text)
		put.call(name, out, at)
	for name: String in POINTERS:
		var at: int = int(POINTERS[name][game + 1])
		var stride: int = int(POINTERS[name][6]) if POINTERS[name].size() > 6 else 4
		var out := PackedByteArray()
		for index: int in int(POINTERS[name][0][game]):
			var pointer: int = rom.u32le(at + index * stride)
			var text: PackedByteArray = PackedByteArray([Gen3Text.EOS]) if pointer == 0 else read_text(rom, Gen3Layout.rom_offset(pointer))
			if text.is_empty():
				return "%s row %d leaves the dump." % [name, index]
			out.append_array(text)
		put.call(name, out, at)
	var tiles := PackedByteArray()
	for id: int in DECOR_COUNT:
		tiles.append_array(rom.slice(Gen3Layout.rom_offset(rom.u32le(int(TABLE["decorations"][game + 1]) + id * DECOR_BYTES + 28)), DECOR_TILES * 2))
	put.call("decor_tiles", tiles, 0)
	if MONEY_LABEL[game] != 0:
		put.call("money_label", Gen3Assets.pointed(rom, MONEY_LABEL[game], 0, Gen3Assets.LZ), 0)
		put.call("money_label_palette", Gen3Assets.pointed(rom, MONEY_LABEL[game], 2, Gen3Assets.LZ), 0)
	return ""


static func money_label(data: GameData) -> Image:
	var assets: Gen3Assets = data.gen3_assets(&"field")
	if not assets.has("money_label"):
		return null
	return Gen3Canvas.tiles(assets.bytes("money_label"), Gen3Canvas.colors(assets.bytes("money_label_palette")), 4)


static func read_text(rom: RomFile, at: int) -> PackedByteArray: # With its `EOS`; empty when none is near.
	if not rom.in_bounds(at, 1):
		return PackedByteArray()
	var bytes: PackedByteArray = rom.slice(at, mini(TEXT_LIMIT, rom.size() - at))
	var end: int = bytes.find(Gen3Text.EOS)
	return bytes.slice(0, end + 1) if end >= 0 else PackedByteArray()


static func texts(data: GameData, name: String) -> Array[String]:
	var bytes: PackedByteArray = data.gen3_assets(&"field").bytes(name)
	var out: Array[String] = []
	var at: int = 0
	while at < bytes.size():
		var end: int = bytes.find(Gen3Text.EOS, at)
		out.append(Gen3Text.decode_fixed(data.id, bytes, at, end - at))
		at = end + 1
	return out


static func trade(data: GameData, index: int) -> Dictionary: # [method trade_row] as mods leave it.
	var out: Dictionary = trade_row(data, index)
	var site: Dictionary = data.gen3_sites().site_of(Gen2WorldCatalog.KIND_TRADE, "trade", index) if data.gen3_sites() != null else {}
	if not site.is_empty():
		out.merge({"species": int(site["species"]), "requested": int(site["requested_species"]), "item": int(site["item"])}, true)
	return out


static func trade_row(data: GameData, index: int) -> Dictionary: # `struct InGameTrade`, its species national.
	var bytes: PackedByteArray = data.gen3_assets(&"field").bytes("trades").slice(index * TRADE_BYTES, (index + 1) * TRADE_BYTES)
	if bytes.size() < TRADE_BYTES:
		return {}
	return {"nickname": Gen3Text.decode_fixed(data.id, bytes, 0, 11), "species": data.gen3_species_number(bytes.decode_u16(12)),
		"ivs": Array(bytes.slice(14, 20)), "ability_num": bytes[20], "ot_id": bytes.decode_u32(24), "contest": Array(bytes.slice(28, 33)) + [bytes[55]],
		"personality": bytes.decode_u32(36), "item": bytes.decode_u16(40), "ot_name": Gen3Text.decode_fixed(data.id, bytes, 43, 11),
		"ot_gender": bytes[54], "requested": data.gen3_species_number(bytes.decode_u16(56))}


static func decoration(data: GameData, id: int) -> Dictionary: # A `struct Decoration`; empty past the table and for none.
	if id < 1 or id >= DECOR_COUNT:
		return {}
	var row: PackedByteArray = data.gen3_assets(&"field").bytes("decorations").slice(id * DECOR_BYTES, (id + 1) * DECOR_BYTES)
	return {"name": Gen3Text.decode_fixed(data.id, row, 1, 16), "permission": row[17], "shape": row[18], "category": row[19], "price": row.decode_u16(20)}


static func decoration_tile(data: GameData, id: int, index: int) -> int: # One of its metatiles, from the top left, or a doll's `OBJ_EVENT_GFX_*`.
	return data.gen3_assets(&"field").bytes("decor_tiles").decode_u16((id * DECOR_TILES + index) * 2)
