class_name Gen3ContestAssets
extends RefCounted # contest.c's rules, pictures and texts and the results' of contest_util.c, by [Gen3Assets]' `contest` section; Kanto holds no contests.

const TABLE: Dictionary = {
	"opponents": [[0xF00, 0xF00, 0, 0, 0x1800], 0x3C9424, 0x3C9480, 0, 0, 0x5880A4], # `struct ContestPokemon`.
	"opponent_filter": [0x60, 0, 0, 0, 0, 0x5898A4],
	"scripts": [0x9DC, 0x1DC130, 0x1DC0C0, 0, 0, 0x2DE350], # Thirty-two pointers, then what they lead to.
	"combo_starters": [0x3F, 0x3D0188, 0x3D01E4, 0, 0, 0x58CE8C],
	"excitement": [25, 0x3CC5D0, 0x3CC62C, 0, 0, 0x5899EC], # Signed, by the contest's category and the move's.
	"winners": [0x100, 0x3CC5EC, 0x3CC648, 0, 0, 0x587FA4], # `struct ContestWinner`.
	"palette": [Gen3Assets.LZ, 0xD17144, 0xD17144, 0, 0, 0xC16E90],
	"tiles": [Gen3Assets.LZ, 0xD17D6C, 0xD17D6C, 0, 0, 0xC17AB0],
	"map": [Gen3Assets.LZ, 0xD17424, 0xD17424, 0, 0, 0xC17170],
	"audience_tiles": [Gen3Assets.LZ, 0xD18818, 0xD18818, 0, 0, 0xC1850C],
	"audience_map": [Gen3Assets.LZ, 0xD1725C, 0xD1725C, 0, 0, 0xC16FA8],
	"curtain_map": [Gen3Assets.LZ, 0xD17C3C, 0xD17C3C, 0, 0, 0xC17980],
	"judge": [Gen3Assets.LZ, 0xD1C748, 0xD1C748, 0, 0, 0xC1C3E4],
	"judge_palette": [Gen3Assets.LZ, 0xD1CA1C, 0xD1CA1C, 0, 0, 0xC1C6B8],
	"symbols": [Gen3Assets.LZ, 0xD19590, 0xD19590, 0, 0, 0xC19284],
	"symbol_palette": [Gen3Assets.LZ, 0xD19734, 0xD19734, 0, 0, 0xC19428],
	"slider_heart": [0x20, 0xD1975C, 0xD1975C, 0, 0, 0xC19450],
	"next_turn": [Gen3Assets.LZ, 0xE69404, 0xE69404, 0, 0, 0xD8E93C],
	"next_turn_numbers": [[0x100, 0x100, 0, 0, 0x80], 0xE69478, 0xE69478, 0, 0, 0xD8E9B4],
	"next_turn_random": [[0x40, 0x40, 0, 0, 0x20], 0xE69578, 0xE69578, 0, 0, 0xD8EA34],
	"applause": [Gen3Assets.LZ, 0xE69648, 0xE69648, 0, 0, 0xD8EAE4],
	"applause_meter": [0x80, 0xE6978C, 0xE6978C, 0, 0, 0xD8EC24],
	"sprite_palette": [0x20, 0xE6980C, 0xE6980C, 0, 0, 0xD8ECA4],
	"text_palette": [0x20, 0, 0, 0, 0, 0x587C30],
	"results_tiles": [Gen3Assets.LZ, 0xD1977C, 0xD1977C, 0, 0, 0xC19588],
	"results_palette": [Gen3Assets.LZ, 0xD1A618, 0xD1A618, 0, 0, 0xC1A2B4],
	"results_map": [Gen3Assets.LZ, 0xD1A364, 0xD1A364, 0, 0, 0xC1A000],
	"results_back_map": [Gen3Assets.LZ, 0xD1A490, 0xD1A490, 0, 0, 0xC1A12C],
	"results_banner_map": [Gen3Assets.LZ, 0xD1A250, 0xD1A250, 0, 0, 0xC19EEC],
	"results_titles": [[0x200, 0x200, 0, 0, 0x130], 0xE964B8, 0xE964B8, 0, 0, 0xDC63F8],
	"results_box": [0x100, 0x3D1640, 0x3D169C, 0, 0, 0x58D6D0],
	"results_box_palette": [0x20, 0x3D1740, 0x3D179C, 0, 0, 0x58D7D0],
	"confetti": [Gen3Assets.LZ, 0xD2D7D4, 0xD2D7D4, 0, 0, 0xC2D428],
	"confetti_palette": [Gen3Assets.LZ, 0xD2D8F4, 0xD2D8F4, 0, 0, 0xC2D548],
}
const TEXTS: Dictionary = {
	"text_which_move": [0x3CAFA0, 0x3CAFFC, 0, 0, 0x27D507], "text_barred": [0x3CAFCA, 0x3CB026, 0, 0, 0x27D531],
	"text_appealed": [0x3CAFF3, 0x3CB04F, 0, 0, 0x27D55A], "text_watching": [0x3CB029, 0x3CB085, 0, 0, 0x27D56F],
	"text_time_up": [0x3CB048, 0x3CB0A4, 0, 0, 0x27D597], "text_expects": [0x3CBD6E, 0x3CBDCA, 0, 0, 0x27E2FE],
	"text_combo": [0x3CBD95, 0x3CBDF1, 0, 0, 0x27E32E], "text_nervous": [0x3CBF7C, 0x3CBFD8, 0, 0, 0x27E58A],
	"text_repeated": [0x3CC091, 0x3CC0ED, 0, 0, 0x27E6E3], "text_went_great": [0x3CC0BC, 0x3CC118, 0, 0, 0x27E717],
	"text_went_badly": [0x3CC0D8, 0x3CC134, 0, 0, 0x27E73C], "text_crowd_going": [0x3CC0FF, 0x3CC15B, 0, 0, 0x27E76A],
	"text_out_next": [0x3CC11F, 0x3CC17B, 0, 0, 0x27E793], "text_crowd_watches": [0x3CC166, 0x3CC1C2, 0, 0, 0x27E7EA],
	"text_move_ignored": [0x3CC18A, 0x3CC1E6, 0, 0, 0x27E817],
	"text_announcing": [0x42CE74, 0x42CED4, 0, 0, 0x5ED1B8], "text_preliminary": [0x42CE8C, 0x42CEEC, 0, 0, 0x5ED1D0],
	"text_second_round": [0x42CEA5, 0x42CF05, 0, 0, 0x5ED1E9], "text_won": [0x42CEB6, 0x42CF16, 0, 0, 0x5ED1FA],
}
const LISTS: Dictionary = { # A count, the words to a row, and where each game keeps its pointers.
	"text_appeal": [62, 1, 0x3CC1A4, 0x3CC200, 0, 0, 0x587E10],
	"text_round": [6, 1, 0x3CB30C, 0x3CB368, 0, 0, 0x587D90],
	"text_condition": [5, 1, 0x3CC2F4, 0x3CC350, 0, 0, 0x587F08],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	for name: String in LISTS:
		var fault: String = Gen3SceneAssets.string_table(rom, game, name, LISTS[name], put)
		if fault != "":
			return fault
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
