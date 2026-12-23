class_name Gen3EvolutionAssets
extends RefCounted # evolution_scene.c's pictures and texts with the battle's plain backdrop and text box, by [Gen3Assets]' `evolution` section. Ruby has no swirl.

const STRINGS: Array[int] = [0x400FA8, 0x401004, 0x3FDFAC, 0x3FDDE8, 0x5CC270] # `gBattleStringsTable`.
const LEARNING: Dictionary = {"learned": 3, "trying": 4, "full": 5, "delete": 6, "forgot": 7, "stop": 8, "refused": 9, "poof": 207, "and": 208, "hm": 307} # Its rows, from its own first.
const TABLE: Dictionary = {
	"textbox_tiles": [Gen3Assets.LZ, 0xD00000, 0xD00000, 0xD00000, 0xD00000, 0xC00000],
	"textbox_palette": [Gen3Assets.LZ, 0xD004E0, 0xD004E0, 0xD004D8, 0xD004D8, 0xC004E0],
	"textbox_map": [[0x1000, 0x1000, Gen3Assets.LZ, Gen3Assets.LZ, Gen3Assets.LZ], 0xD00524, 0xD00524, 0xD0051C, 0xD0051C, 0xC00524],
	"choice_palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD85600],
	"arrow": [0xC0, 0, 0, 0, 0, 0x2E974C],
	"ground_tiles": [Gen3Assets.LZ, 0xE62514, 0xE62514, 0x24DEA4, 0x24DE80, 0xD7C440],
	"ground_map": [Gen3Assets.LZ, 0xE62AFC, 0xE62AFC, 0x24E1DC, 0x24E1B8, 0xD7CA28],
	"ground_palette": [Gen3Assets.LZ, 0xE624D8, 0xE624D8, 0x24E88C, 0x24E868, 0xD7C404],
	"sparkle": [Gen3Assets.LZ, 0x416E78, 0x416ED8, 0x41EF14, 0x41ED50, 0x5F53EC],
	"sparkle_palette": [0x20, 0x416E58, 0x416EB8, 0x41EEF4, 0x41ED30, 0x5F53CC],
	"swirl_tiles": [Gen3Assets.LZ, 0, 0, 0x3F6D20, 0x3F6B5C, 0x5B4134],
	"swirl_inner": [Gen3Assets.LZ, 0, 0, 0x3F7418, 0x3F7254, 0x5B482C],
	"swirl_outer": [Gen3Assets.LZ, 0, 0, 0x3F78FC, 0x3F7738, 0x5B4D10],
	"swirl_start": [0x20, 0, 0, 0x3F7DD0, 0x3F7C0C, 0x5B51E4],
	"swirl_palette": [0x40, 0, 0, 0x3F8470, 0x3F82AC, 0x5B5884],
	"swirl_steps": [0x320, 0, 0, 0x3F84ED, 0x3F8329, 0x5B58D9],
	"swirl_control": [0x10, 0, 0, 0x3F84DD, 0x3F8319, 0x5B58C9],
}
const TEXTS: Dictionary = {
	"evolving": [0x400C66, 0x400CC2, 0x3FE6E2, 0x3FE51E, 0x5CC990],
	"evolved": [0x400C7C, 0x400CD8, 0x3FE6F8, 0x3FE534, 0x5CC9A6],
	"stopped": [0x400CA9, 0x400D05, 0x3FE725, 0x3FE561, 0x5CC9D3],
	"question": [0, 0, 0x3FE740, 0x3FE57C, 0x5CC9EE],
	"yes_no": [0x400D96, 0x400DF2, 0x3FE801, 0x3FE63D, 0x5CCABB],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var rows: Dictionary = TEXTS.duplicate()
	for name: String in LEARNING:
		var pointer: int = STRINGS[game] + int(LEARNING[name]) * 4
		var row: Array = [0, 0, 0, 0, 0]
		row[game] = Gen3Layout.rom_offset(rom.u32le(pointer)) if rom.in_bounds(pointer, 4) else -1
		if int(row[game]) <= 0:
			return "gBattleStringsTable has no %s at 0x%X." % [name, pointer]
		rows[name] = row
	return Gen3SceneAssets.strings(rom, game, rows, put)
