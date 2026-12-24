class_name Gen3DomeAssets
extends RefCounted # battle_dome.c's pictures and texts, by [Gen3Assets]' `dome` section; only Emerald holds tourneys.

const TABLE: Dictionary = {
	"tree_tiles": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD82F10],
	"tree_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD83900],
	"line_tiles": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD834FC],
	"line_down_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD83B2C],
	"line_up_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD83C3C],
	"palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD85358],
	"buttons": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD85058],
	"button_palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD85444],
	"card_tiles": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD83D50],
	"card_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD84970],
	"card_back_map": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD84F00],
	"match_palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD854C8],
	"text_palette": [Gen3Assets.LZ, 0, 0, 0, 0, 0xD85600],
	"cursor_moves": [32 * 5 * 4, 0, 0, 0, 0, 0x60CBF1], # By place on the tree and round: where UP, DOWN, LEFT and RIGHT lead.
	"ball_places": [31 * 2, 0, 0, 0, 0, 0x60D411],
}
const TEXTS: Dictionary = {"text_title": [0, 0, 0, 0, 0x5CCCEE]}
const LISTS: Dictionary = { # A count, the words to a row, and where each game keeps its pointers.
	"text_round": [4, 1, 0, 0, 0, 0, 0x5CCD20],
	"text_potential": [17, 1, 0, 0, 0, 0, 0x60D1D0],
	"text_style": [32, 1, 0, 0, 0, 0, 0x60D214],
	"text_stats": [43, 1, 0, 0, 0, 0, 0x60D294],
	"text_match": [15, 1, 0, 0, 0, 0, 0x60D350],
	"text_win": [7, 1, 0, 0, 0, 0, 0x60D38C],
}
const LINES: int = 0x60DD10 # `sTourneyTreeLineSections`: sixteen seeds, a pointer for each round.
const PIECES: Array[int] = [4, 7, 11, 13] # A line's length by round.
const SEEDS: int = 16
const PIECE_BYTES: int = 4


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if TABLE["tree_tiles"][game + 1] == 0:
		return ""
	var lines := PackedByteArray()
	for at: int in SEEDS * PIECES.size():
		lines.append_array(Gen3Assets.pointed(rom, LINES, at, PIECES[at % PIECES.size()] * PIECE_BYTES))
	put.call("line_pieces", lines, LINES) # A cell and a tile each.
	for name: String in LISTS:
		var fault: String = Gen3SceneAssets.string_table(rom, game, name, LISTS[name], put)
		if fault != "":
			return fault
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
