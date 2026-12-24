class_name Gen3BattleUiAssets
extends RefCounted # Battle backgrounds, the text box, healthboxes, balls and the players' back pictures, by [Gen3Assets]' `battle_ui` section.

const TABLE: Dictionary = {
	"box_tiles": [Gen3Assets.LZ, 0xD00000, 0xD00000, 0xD00000, 0xD00000, 0xC00000],
	"box_palette": [Gen3Assets.LZ, 0xD004E0, 0xD004E0, 0xD004D8, 0xD004D8, 0xC004E0],
	"window_palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD85600],
	"pp_palette": [0x20, 0, 0, 0xD2FBB4, 0xD2FBB4, 0xD85620],
	"dark_arrow": [0xC0, 0, 0, 0, 0, 0x2E974C],
	"judgment_marks": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD854E8],
	"judgment_palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD855E8],
	"status_palette": [0x20, 0xE903F8, 0xE903F8, 0, 0, 0],
	"menu_cursor": [0x1C0, 0x42EA30, 0x42EA90, 0, 0, 0],
	"banner_tiles": [Gen3Assets.LZ, 0, 0, 0x250760, 0x25073C, 0x31C2E8],
	"banner_palette": [0x20, 0, 0, 0x250740, 0x25071C, 0x31C2C8],
	"stadium_tiles": [Gen3Assets.LZ, 0xE62DAC, 0xE62DAC, 0, 0, 0xD7CCD8],
	"stadium_map": [Gen3Assets.LZ, 0xE633B4, 0xE633B4, 0, 0, 0xD7D2E0],
	"rayquaza_tiles": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD7D590],
	"rayquaza_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD7DC04],
	"rayquaza_entry_tiles": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD82608],
	"rayquaza_entry_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD82C70],
	"palette_frontier": [Gen3Assets.LZ, 0xE62AC0, 0xE62AC0, 0, 0, 0xD7C9EC],
	"palette_groudon": [Gen3Assets.LZ, 0xE636E0, 0xE636E0, 0, 0, 0xD7DF30],
	"palette_kyogre": [Gen3Assets.LZ, 0xE636A4, 0xE636A4, 0, 0, 0xD7DEF4],
	"palette_rayquaza": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD7E234],
	"palette_gym": [Gen3Assets.LZ, 0xE63738, 0xE63738, 0, 0, 0xD7DF88],
	"palette_leader": [Gen3Assets.LZ, 0xE63774, 0xE63774, 0, 0, 0xD7DFC4],
	"palette_magma": [Gen3Assets.LZ, 0xE63810, 0xE63810, 0, 0, 0xD7E060],
	"palette_aqua": [Gen3Assets.LZ, 0xE637B0, 0xE637B0, 0, 0, 0xD7E000],
	"palette_sidney": [Gen3Assets.LZ, 0xE6387C, 0xE6387C, 0, 0, 0xD7E0CC],
	"palette_phoebe": [Gen3Assets.LZ, 0xE638CC, 0xE638CC, 0, 0, 0xD7E11C],
	"palette_glacia": [Gen3Assets.LZ, 0xE63914, 0xE63914, 0, 0, 0xD7E164],
	"palette_drake": [Gen3Assets.LZ, 0xE63958, 0xE63958, 0, 0, 0xD7E1A8],
	"palette_champion": [Gen3Assets.LZ, 0xE639A8, 0xE639A8, 0, 0, 0xD7E1F8],
	"single_player": [Gen3Assets.LZ, 0xD1F52C, 0xD1F52C, 0xD1F340, 0xD1F340, 0xC1F1C8],
	"single_opponent": [Gen3Assets.LZ, 0xD1F7E0, 0xD1F7E0, 0xD1F604, 0xD1F604, 0xC1F46C],
	"double_player": [Gen3Assets.LZ, 0xD1F96C, 0xD1F96C, 0xD1F794, 0xD1F794, 0xC1F5E8],
	"double_opponent": [Gen3Assets.LZ, 0xD1FB04, 0xD1FB04, 0xD1F928, 0xD1F928, 0xC1F76C],
	"safari": [Gen3Assets.LZ, 0xD1FC94, 0xD1FC94, 0xD1FABC, 0xD1FABC, 0xC1F8E8],
	"elements": [[0xF00, 0xF00, 0xF00, 0xF00, 0xEC0], 0xD1216C, 0xD1216C, 0xD11BC4, 0xD11BC4, 0xC11BDC],
	"healthbox_palette": [0x20, 0xD1212C, 0xD1212C, 0xD11B84, 0xD11B84, 0xC11B9C],
	"healthbar_palette": [0x20, 0xD1214C, 0xD1214C, 0xD11BA4, 0xD11BA4, 0xC11BBC],
	"summary_bar": [Gen3Assets.LZ, 0xE6A758, 0xE6A758, 0xE7BB04, 0xE7BB84, 0xD8FBF0],
	"summary_balls": [0x80, 0xD129AC, 0xD129AC, 0, 0, 0],
	"shadow": [Gen3Assets.LZ, 0xE6A728, 0xE6A728, 0xE7BAD4, 0xE7BB54, 0xD8FBC0],
	"front_coords": [0x6E0, 0x1E7C8C, 0x1E7C1C, 0x234A3C, 0x234A18, 0x300D38],
	"back_coords": [0x6E0, 0x1E912C, 0x1E90BC, 0x235EDC, 0x235EB8, 0x3021D8],
	"elevations": [0x19C, 0x1ECB2C, 0x1ECABC, 0x23A074, 0x23A050, 0x305DCC],
	"battler_coords": [0x20, 0x37F590, 0x37F520, 0x3AE08C, 0x3AE06C, 0x525F58],
	"castform_coords": [0x10, 0x37F5B0, 0x37F540, 0x3AE0AC, 0x3AE08C, 0x525F78],
	"castform_elevations": [8, 0x37F5C0, 0x37F550, 0x3AE0BC, 0x3AE09C, 0x525F88],
	"trainer_back_coords": [[0xC, 0xC, 0x18, 0x18, 0x20], 0x1ECAF0, 0x1ECA80, 0x239FFC, 0x239FD8, 0x305D2C],
	"ghost_palette": [Gen3Assets.LZ, 0, 0, 0xE93B14, 0xE93B94, 0],
	"ghost_front": [Gen3Assets.LZ, 0, 0, 0xE93B38, 0xE93BB8, 0],
	"substitute_palette": [Gen3Assets.LZ, 0xD2D268, 0xD2D268, 0xD2D090, 0xD2D090, 0xC2CEBC],
	"substitute_front": [Gen3Assets.LZ, 0xD2D28C, 0xD2D28C, 0xD2D0B4, 0xD2D0B4, 0xC2CEE0],
	"substitute_back": [Gen3Assets.LZ, 0xD2D4CC, 0xD2D4CC, 0xD2D2F4, 0xD2D2F4, 0xC2D120],
}
const EMERALD: int = 4
const RAW_MAP_BYTES: int = 0x1000
const BOX_MAPS: Array[int] = [0xD00524, 0xD00524, 0xD0051C, 0xD0051C, 0xC00524] # Ruby and Sapphire store theirs uncompressed.
const ENVIRONMENTS: Array = [[0x1F95C4, 10], [0x1F9554, 10], [0x24EEA4, 20], [0x24EE80, 20], [0x31ABA8, 10]] # `sBattleEnvironmentTable` and its rows.
const ENVIRONMENT_RUNS: Array[String] = ["tiles", "map", "entry_tiles", "entry_map", "palette"]
const BALLS: Array = [[0x20A944, 0x20A9A4], [0x20A8D4, 0x20A934], [0x2605DC, 0x26063C], [0x2605BC, 0x26061C], [0x32C400, 0x32C460]] # `gBallSpriteSheets` and `gBallSpritePalettes`.
const PARTICLES: Array = [[0x40B274, 0x40B2D4], [0x40B2D0, 0x40B330], [0x40BFB8, 0x40C018], [0x40BDF4, 0x40BE54], [0x5E5094, 0x5E50F4]] # The same two tables of the opening burst.
const TEMPLATES: Dictionary = { # `gBallSpriteTemplates` and `sBallParticleSpriteTemplates`, twelve rows each.
	"ball_templates": [0x20AACC, 0x20AA5C, 0x260764, 0x260744, 0x32C588], "particle_templates": [0x40B3D0, 0x40B42C, 0x40C114, 0x40BF50, 0x5E51F0],
}
const BALL_COUNT: int = 12
const FRONT_ANIMS: int = 0x309AAC # Emerald's `gMonFrontAnimsPtrTable`, whose second sequence plays on entering.
const FRONT_ANIM_COUNT: int = 440
const AFFINE: Dictionary = { # `gAffineAnims_BattleSpritePlayerSide` and `_OpponentSide`.
	"player_affine": [0x1E7B88, 0x1E7B18, 0x234938, 0x234914, 0x2FF618], "opponent_affine": [0x1E7C04, 0x1E7B94, 0x2349B4, 0x234990, 0x2FF694],
}
const TRAINER_BACKS: Array = [[0x1ECAFC, 0x1ECB14, 0x1ECAE4, 3], [0x1ECA8C, 0x1ECAA4, 0x1ECA74, 3], [0x23A014, 0x23A044, 0x239FE4, 6],
	[0x239FF0, 0x23A020, 0x239FC0, 6], [0x305D4C, 0x305D8C, 0x305D0C, 8]] # Pictures, palettes, animation tables and their count.


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var ruby: bool = game < 2
	put.call("box_map", rom.slice(BOX_MAPS[game], RAW_MAP_BYTES) if ruby else GbaLz.decompress(rom.bytes(), BOX_MAPS[game]), 0)
	for row: int in int(ENVIRONMENTS[game][1]):
		for run: int in ENVIRONMENT_RUNS.size():
			var bytes: PackedByteArray = Gen3Assets.pointed(rom, int(ENVIRONMENTS[game][0]) + row * 20, run, Gen3Assets.LZ)
			if bytes.is_empty():
				return "battle environment %d leaves the dump." % row
			put.call("environment_%d_%s" % [row, ENVIRONMENT_RUNS[run]], bytes, 0)
	for ball: int in BALL_COUNT:
		for table: Array in [["ball", BALLS[game]], ["particle", PARTICLES[game]]]:
			var tiles: PackedByteArray = Gen3Assets.pointed(rom, int(table[1][0]), ball * 2, Gen3Assets.LZ)
			var palette: PackedByteArray = Gen3Assets.pointed(rom, int(table[1][1]), ball * 2, Gen3Assets.LZ)
			if tiles.is_empty() or palette.is_empty():
				return "%s %d leaves the dump." % [table[0], ball]
			put.call("%s_%d" % [table[0], ball], tiles, 0)
			put.call("%s_palette_%d" % [table[0], ball], palette, 0)
	for run: String in TEMPLATES:
		var rows: Array = []
		for ball: int in BALL_COUNT:
			rows.append(Gen3SpriteTemplate.read(rom, int(TEMPLATES[run][game]) + ball * Gen3SpriteTemplate.BYTES))
		if rows.has({}):
			return "%s leaves the dump." % run
		put.call(run, var_to_bytes(rows), 0)
	for run: String in AFFINE:
		put.call(run, var_to_bytes(Gen3SpriteTemplate.affine(rom, int(AFFINE[run][game]))), 0)
	if game == EMERALD:
		var sequences: Array = []
		for species: int in FRONT_ANIM_COUNT:
			sequences.append(Gen3SpriteTemplate.anims(rom, Gen3Layout.rom_offset(rom.u32le(FRONT_ANIMS + species * 4))).slice(1, 2))
		put.call("front_anims", var_to_bytes(sequences), 0)
	return _trainer_backs(rom, TRAINER_BACKS[game], ruby, put)


static func _trainer_backs(rom: RomFile, tables: Array, compressed: bool, put: Callable) -> String:
	for picture: int in int(tables[3]):
		var size: int = Gen3Assets.LZ if compressed else rom.u16le(int(tables[0]) + picture * 8 + 4)
		var tiles: PackedByteArray = Gen3Assets.pointed(rom, int(tables[0]), picture * 2, size)
		var palette: PackedByteArray = Gen3Assets.pointed(rom, int(tables[1]), picture * 2, Gen3Assets.LZ)
		if tiles.is_empty() or palette.is_empty():
			return "trainer back picture %d leaves the dump." % picture
		put.call("trainer_back_%d" % picture, tiles, 0)
		put.call("trainer_back_palette_%d" % picture, palette, 0)
		put.call("trainer_back_anims_%d" % picture, var_to_bytes(Gen3SpriteTemplate.anims(rom, Gen3Layout.rom_offset(rom.u32le(int(tables[2]) + picture * 4)))), 0)
	return ""
