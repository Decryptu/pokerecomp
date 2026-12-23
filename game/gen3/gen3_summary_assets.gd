class_name Gen3SummaryAssets
extends RefCounted # The summary screens' graphics and the move relearner's, the balls and markings they show, and the move, nature and contest tables they print, by [Gen3Assets]' `summary_ui` section.

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"tiles": [LZ, 0xE72A78, 0xE72A78, 0xE9A460, 0xE9A4E0, 0xD97D0C],
	"palette": [[LZ, LZ, 0xE0, 0xE0, LZ], 0xE73468, 0xE73468, 0xE9B310, 0xE9B390, 0xD9853C],
	"info_map": [[0x800, 0x800, LZ, LZ, LZ], 0xE73508, 0xE73508, 0xE9B598, 0xE9B618, 0xD9862C],
	"egg_map": [LZ, 0xE74E88, 0xE74E88, 0xE9BBCC, 0xE9BC4C, 0xD98CC8],
	"skills_map": [LZ, 0xE73D08, 0xE73D08, 0xE9B750, 0xE9B7D0, 0xD987FC],
	"moves_map": [[0x800, 0x800, LZ, LZ, LZ], 0xE73E88, 0xE73E88, 0xE9B950, 0xE9B9D0, 0xD9898C],
	"contest_map": [[0x800, 0x800, 0x800, 0x800, LZ], 0xE74688, 0xE74688, 0, 0, 0xD98B28],
	"detail_map": [LZ, 0, 0, 0xE9BA9C, 0xE9BB1C, 0],
	"base_map": [LZ, 0, 0, 0x463BE8, 0x463618, 0],
	"base_detail_map": [LZ, 0, 0, 0x463CE0, 0x463710, 0],
	"power_map": [0xA0, 0, 0, 0, 0, 0xDC3B94],
	"appeal_map": [0xA0, 0, 0, 0, 0, 0xDC3C34],
	"cancel_map": [0x78, 0, 0, 0, 0, 0xDC3CD4],
	"row_open": [0x40, 0xE94510, 0xE94510, 0, 0, 0],
	"row_middle": [0x40, 0xE94550, 0xE94550, 0, 0, 0],
	"row_close": [0x40, 0xE94590, 0xE94590, 0, 0, 0],
	"status_map": [0x28, 0, 0, 0, 0, 0x61CBC4],
	"pp_palette": [0x20, 0, 0, 0xD2FBB4, 0xD2FBB4, 0xD85620],
	"header_palette": [0x20, 0, 0, 0x463720, 0x463150, 0],
	"moves_palette": [0x20, 0, 0, 0x463760, 0x463190, 0],
	"text_palette": [0x20, 0x1E66AA, 0x1E663A, 0, 0, 0],
	"font_palette": [0x20, 0x1E66CA, 0x1E665A, 0, 0, 0],
	"text_tiles": [0x240, 0x3C1358, 0x3C13B4, 0, 0, 0],
	"buttons": [0x100, 0, 0, 0, 0, 0x61CD53],
	"types": [LZ, 0xE71D10, 0xE71D10, 0, 0, 0xD971B0],
	"types_palette": [LZ, 0xE726E4, 0xE726E4, 0, 0, 0xD97B84],
	"selector": [LZ, 0xE7274C, 0xE7274C, 0, 0, 0xD97BEC],
	"selector_palette": [LZ, 0xE72848, 0xE72848, 0, 0, 0xD97CF4],
	"cursor_left": [LZ, 0, 0, 0x4637A0, 0x4631D0, 0],
	"cursor_right": [LZ, 0, 0, 0x4638CC, 0x4632FC, 0],
	"cursor_palette": [0x20, 0, 0, 0x463780, 0x4631B0, 0],
	"status_icons": [LZ, 0xE72860, 0xE72860, 0xE9BF48, 0xE9BFC8, 0xD96F90],
	"status_palette": [[LZ, LZ, 0x20, 0x20, LZ], 0xE72A50, 0xE72A50, 0xE9BF28, 0xE9BFA8, 0xD97188],
	"hp_bar": [LZ, 0, 0, 0xE9B4B8, 0xE9B538, 0],
	"exp_bar": [LZ, 0, 0, 0xE9B3F0, 0xE9B470, 0],
	"bar_palette": [0x20, 0, 0, 0xE9B578, 0xE9B5F8, 0],
	"bar_yellow": [0x20, 0, 0, 0x463B0C, 0x46353C, 0],
	"bar_red": [0x20, 0, 0, 0x463B2C, 0x46355C, 0],
	"cured": [LZ, 0, 0, 0x463B80, 0x4635B0, 0],
	"cured_palette": [0x20, 0, 0, 0x463B60, 0x463590, 0],
	"star": [LZ, 0, 0, 0x463BC4, 0x4635F4, 0],
	"star_palette": [0x20, 0, 0, 0x463BA4, 0x4635D4, 0],
	"markings": [0x800, 0x3E4A30, 0x3E4A8C, 0x3EE098, 0x3EDED4, 0x59E67C],
	"markings_palette": [0x20, 0x3C1338, 0x3C1394, 0x463740, 0x463170, 0x61D120],
	"contest_moves": [0xB18, 0x3CF5B0, 0x3CF60C, 0, 0, 0x58C2B4],
	"contest_effects": [0xC0, 0x3D00C8, 0x3D0124, 0, 0, 0x58CDCC],
	"relearner_sprites": [0x180, 0x402B94, 0x402BF0, 0x3FF868, 0x3FF6A4, 0x5CEA18],
	"relearner_sprites_palette": [0x20, 0x402B74, 0x402BD0, 0x3FF848, 0x3FF684, 0x5CE9F8],
	"relearner_tiles": [LZ, 0, 0, 0xE97DFC, 0xE97E7C, 0],
	"relearner_palette": [0x20, 0, 0, 0xE97DDC, 0xE97E5C, 0],
	"relearner_map": [LZ, 0, 0, 0xE97EC4, 0xE97F44, 0],
}
const POINTERS: Dictionary = { # Tables of texts: how many and where each game keeps their pointers.
	"move_text": [354, [0x3C09F4, 0x3C0A50, 0x488748, 0x488034, 0x61C524]],
	"natures": [25, [0x3C1020, 0x3C107C, 0x463EC0, 0x4638F0, 0x61CB50]],
	"contest_text": [48, [0x3CADF0, 0x3CAE4C, 0, 0, 0x587C50]],
	"categories": [5, [0x3CAF8C, 0x3CAFE8, 0, 0, 0x587D48]],
}
const BALLS: Array = [[0x20A944, 0x20A9A4], [0x20A8D4, 0x20A934], [0x2605DC, 0x26063C], [0x2605BC, 0x26061C], [0x32C400, 0x32C460]] # `gBallSpriteSheets` and `gBallSpritePalettes`.
const BALL_COUNT: int = 12
const BALL_BYTES: int = 0x80 # The closed frame's four tiles.
const PALETTE_BYTES: int = 0x20
const TEXT_LIMIT: int = 0x100


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	for name: String in POINTERS:
		var at: int = int(POINTERS[name][1][game])
		if at != 0:
			var texts: PackedByteArray = _texts(rom, at, int(POINTERS[name][0]))
			if texts.is_empty():
				return "%s is not at 0x%X." % [name, at]
			put.call(name, texts, at)
	return _balls(rom, game, put)


static func _texts(rom: RomFile, at: int, count: int) -> PackedByteArray: # Each row's text with its EOS, one after another; empty where a pointer is not one to text.
	var out := PackedByteArray()
	for index: int in count:
		var row: int = at + index * 4
		var from: int = Gen3Layout.rom_offset(rom.u32le(row)) if rom.in_bounds(row, 4) else -1
		var length: int = Gen3Text.span(rom.id, rom.bytes(), from, TEXT_LIMIT) if from >= 0 else -1
		if length <= 0:
			return PackedByteArray()
		out.append_array(rom.slice(from, length))
	return out


static func _balls(rom: RomFile, game: int, put: Callable) -> String:
	var tiles := PackedByteArray()
	var palettes := PackedByteArray()
	for ball: int in BALL_COUNT:
		var sheet: PackedByteArray = Gen3Assets.pointed(rom, int(BALLS[game][0]) + ball * 8, 0, LZ)
		var palette: PackedByteArray = Gen3Assets.pointed(rom, int(BALLS[game][1]) + ball * 8, 0, LZ)
		if sheet.size() < BALL_BYTES or palette.size() < PALETTE_BYTES:
			return "ball %d is not at 0x%X." % [ball, int(BALLS[game][0])]
		tiles.append_array(sheet.slice(0, BALL_BYTES))
		palettes.append_array(palette.slice(0, PALETTE_BYTES))
	put.call("balls", tiles, int(BALLS[game][0]))
	put.call("ball_palettes", palettes, int(BALLS[game][1]))
	return ""
