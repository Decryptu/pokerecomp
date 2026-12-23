class_name Gen3PokeblockAssets
extends RefCounted # The Pokéblock case, its blocks' names and flavor table, and the scene a Pokémon eats one in, by [Gen3Assets]' `pokeblock` section.

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"tastes": [0x7D, 0x3F7E44, 0x3F7EA0, 0, 0, 0x5B25A0], # `gPokeblockFlavorCompatibilityTable`.
	"case_tiles": [LZ, 0xE77AE4, 0xE77AE4, 0, 0, 0xD9B2B4],
	"case_map": [LZ, 0xE78078, 0xE78078, 0, 0, 0xD9B7C8],
	"case_palette": [LZ, 0xE77D20, 0xE77D20, 0, 0, 0xD9B470],
	"device_tiles": [LZ, 0xE77D90, 0xE77D90, 0, 0, 0xD9B4E0],
	"device_palette": [LZ, 0xE78050, 0xE78050, 0, 0, 0xD9B7A0],
	"feed_tiles": [LZ, 0xE62514, 0xE62514, 0, 0, 0xD7C440],
	"feed_map": [LZ, 0xE782FC, 0xE782FC, 0, 0, 0xD9BA44],
	"feed_palette": [LZ, 0xE62AC0, 0xE62AC0, 0, 0, 0xD7C9EC],
	"feed_moves": [0x44C, 0x411A56, 0x411AB6, 0, 0, 0x5EFEEE], # `sMonPokeblockAnims`.
	"feed_natures": [0x32, 0x411A24, 0x411A84, 0, 0, 0x5EFEBC], # `sNatureToMonPokeblockAnim`.
	"block_tiles": [LZ, 0xE781C8, 0xE781C8, 0, 0, 0xD9B910],
	"case_throw": [0x58, 0x41215C, 0x4121BC, 0, 0, 0x5F060C],
}
const TEXTS: Dictionary = {
	"text_spicy": [0x40EC09, 0x40EC69, 0, 0, 0x5E931D],
	"text_dry": [0x40EC0F, 0x40EC6F, 0, 0, 0x5E9323],
	"text_sweet": [0x40EC13, 0x40EC73, 0, 0, 0x5E9327],
	"text_bitter": [0x40EC19, 0x40EC79, 0, 0, 0x5E932D],
	"text_sour": [0x40EC20, 0x40EC80, 0, 0, 0x5E9334],
	"text_stow_case": [0x40EC30, 0x40EC90, 0, 0, 0x5E9344],
	"text_level": [0, 0, 0, 0, 0x5E934F],
	"text_throw_away": [0x40EC3B, 0x40EC9B, 0, 0, 0x5E9353],
	"text_thrown_away": [0x40EC4F, 0x40ECAF, 0, 0, 0x5E9367],
	"text_ate": [0x40EC67, 0x40ECC7, 0, 0, 0x5E937F],
	"text_ate_happily": [0x40EC78, 0x40ECD8, 0, 0, 0x5E9390],
	"text_ate_disdainfully": [0x40EC91, 0x40ECF1, 0, 0, 0x5E93A9],
	"text_nature": [0x410E8D, 0x410EED, 0, 0, 0x5EBF8D],
	"text_gets": [0x411598, 0x4115F8, 0, 0, 0x5EC7A0],
	"text_wont_eat": [0x4115F8, 0x411658, 0, 0, 0x5EC800],
	"text_coolness": [0x4115A7, 0x411607, 0, 0, 0x5EC7AF],
	"text_beauty": [0x4115B1, 0x411611, 0, 0, 0x5EC7B9],
	"text_cuteness": [0x4115B9, 0x411619, 0, 0, 0x5EC7C1],
	"text_smartness": [0x4115C3, 0x411623, 0, 0, 0x5EC7CB],
	"text_toughness": [0x4115CE, 0x41162E, 0, 0, 0x5EC7D6],
	"text_was_enhanced": [0x4115D9, 0x411639, 0, 0, 0x5EC7E1],
	"text_nothing_changed": [0x4115E7, 0x411647, 0, 0, 0x5EC7EF],
}
const COLORS: int = 14
const NAMES: Array = [COLORS, 1, 0x3F7ED8, 0x3F7F34, 0, 0, 0x5B2630] # `gPokeblockNames` past its NULL.
const PALETTES: Array[int] = [0xE781E4, 0xE781E4, 0, 0, 0xD9B92C] # Each color's, one after the other.
const PALETTE_STEP: int = 0x14
const TURNS: Array[int] = [0x412064, 0x4120C4, 0, 0, 0x5F04FC] # `sAffineAnims_Mon`: ten, then the same for a picture that is flipped.
const TURN_COUNT: int = 17
const TURN_BYTES: int = 0x28


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if PALETTES[game] == 0:
		return ""
	for color: int in COLORS:
		var at: int = PALETTES[game] + color * PALETTE_STEP
		var run: PackedByteArray = GbaLz.decompress(rom.bytes(), at, Gen3Assets.LZ_LIMIT)
		if run.size() != 0x20:
			return "Pokéblock %d's palette is not at 0x%X." % [color + 1, at]
		put.call("block_palette_%d" % (color + 1), run, at)
	for turn: int in TURN_COUNT:
		var run: PackedByteArray = Gen3Assets.pointed(rom, TURNS[game], turn, TURN_BYTES)
		if run.is_empty():
			return "Feeding turn %d is not where its row says." % turn
		put.call("feed_turn_%d" % turn, run, TURNS[game] + turn * 4)
	var failed: String = Gen3SceneAssets.string_table(rom, game, "name", NAMES, put)
	return failed if not failed.is_empty() else Gen3SceneAssets.strings(rom, game, TEXTS, put)
