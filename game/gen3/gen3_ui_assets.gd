class_name Gen3UiAssets
extends RefCounted # The fonts and window frames every menu shares, by [Gen3Assets]' `ui` section.

const FRAME_BYTES: int = 0x120
const TABLE: Dictionary = {
	"font_small": [[0x1B80, 0x1B80, 0x4000, 0x4000, 0x8000], 0xEA6BC4, 0xEA6D70, 0x1EAF70, 0x1EAF4C, 0x633CE4],
	"font_small_widths": [[0xDC, 0xDC, 0x200, 0x200, 0x200], 0x1E63D2, 0x1E6362, 0x1EEF70, 0x1EEF4C, 0x63BCE4],
	"font_small_map": [0x1EE, 0x1E6008, 0x1E5F98, 0, 0, 0],
	"font_normal": [[0x3F80, 0x3F80, 0x8000, 0x8000, 0x8000], 0xEA2C44, 0xEA2DF0, 0x1FF370, 0x1FF34C, 0x64C2E4],
	"font_normal_widths": [[0xFE, 0xFE, 0x200, 0x200, 0x200], 0x1E65AC, 0x1E653C, 0x207370, 0x20734C, 0x6542E4],
	"font_narrow": [0x8000, 0, 0, 0x1F3170, 0x1F314C, 0x63BEE4],
	"font_narrow_widths": [0x200, 0, 0, 0x1FB170, 0x1FB14C, 0x643EE4],
	"font_short": [0x8000, 0, 0, 0, 0, 0x6440E4],
	"font_short_widths": [0x200, 0, 0, 0, 0, 0x64C0E4],
	"keypad_tiles": [0x800, 0, 0, 0x1EA770, 0x1EA74C, 0x2E9D90],
	"menu_palette": [0x20, 0, 0, 0x41F478, 0x41F2B4, 0x60F074],
	"text_palette": [[0x20, 0x20, 0xA0, 0xA0, 0xA0], 0x1E66CA, 0x1E665A, 0x471E4C, 0x471738, 0x51017C],
}
const FRAMES: Array = [[0, 20], [0, 20], [0x471EEC, 10], [0x4717D8, 10], [0x51021C, 20]] # sTextWindowFrameGraphics, gUserFrames and sWindowFrames, and how many the OPTION screen offers.
const RUBY_FRAMES: int = 0xE9ADDC # Ruby's and Sapphire's twenty run on from each other, tiles then palette.


static func frame(data: GameData, index: int) -> Dictionary: # `LoadUserWindowBorderGfx`: the window the OPTION screen chose.
	var ui: Gen3Assets = data.gen3_assets(&"ui")
	return {"tiles": ui.bytes("frame_%d" % index), "palette": ui.bytes("frame_palette_%d" % index)}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	for frame: int in int(FRAMES[game][1]):
		var tiles := PackedByteArray()
		var palette := PackedByteArray()
		if int(FRAMES[game][0]) == 0:
			tiles = rom.slice(RUBY_FRAMES + frame * (FRAME_BYTES + Gen3Layout.PALETTE_BYTES), FRAME_BYTES)
			palette = rom.slice(RUBY_FRAMES + frame * (FRAME_BYTES + Gen3Layout.PALETTE_BYTES) + FRAME_BYTES, Gen3Layout.PALETTE_BYTES)
		else:
			tiles = Gen3Assets.pointed(rom, int(FRAMES[game][0]), frame * 2, FRAME_BYTES)
			palette = Gen3Assets.pointed(rom, int(FRAMES[game][0]), frame * 2 + 1, Gen3Layout.PALETTE_BYTES)
		if tiles.is_empty() or palette.is_empty():
			return "window frame %d leaves the dump." % frame
		put.call("frame_%d" % frame, tiles, 0)
		put.call("frame_palette_%d" % frame, palette, 0)
	return ""
