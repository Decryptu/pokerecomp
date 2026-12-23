class_name Gen3BerryBlenderAssets
extends RefCounted # Hoenn's Berry Blender: the machine, its marks and countdown, and what is said around it, by [Gen3Assets]' `berry_blender` section.

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"center_tiles": [LZ, 0xE6C100, 0xE6C100, 0, 0, 0xD91598],
	"center_map": [0x400, 0x215C44, 0x215BD4, 0, 0, 0x3390F4],
	"center_palette": [0x100, 0x215C24, 0x215BB4, 0, 0, 0x3390D4], # One bank of its own; the rest of what is loaded is the map after it.
	"outer_tiles": [LZ, 0xE6C920, 0xE6C920, 0, 0, 0xD91DB8],
	"outer_map": [LZ, 0xE6D354, 0xE6D354, 0, 0, 0xD927EC],
	"outer_palette": [0x20, 0x216044, 0x215FD4, 0, 0, 0x3394F4],
	"arrow_tiles": [0x800, 0xE91618, 0xE91618, 0, 0, 0xDCAB88],
	"arrow_palette": [0x20, 0xE920F8, 0xE920F8, 0, 0, 0xDC9968],
	"misc_palette": [0x20, 0xE920D8, 0xE920D8, 0, 0, 0xDC9948],
	"symbol_tiles": [0x200, 0xE90618, 0xE90618, 0, 0, 0xDC9B88],
	"particle_tiles": [0xE0, 0xE90818, 0xE90818, 0, 0, 0xDC9D88],
	"countdown_tiles": [0x600, 0xE90A18, 0xE90A18, 0, 0, 0xDC9F88],
	"start_tiles": [0x400, 0xE91018, 0xE91018, 0, 0, 0xDCA588],
	"berry_spin_0": [0x38, 0x3C1DA8, 0x3C1E04, 0, 0, 0x57FC04], # A thrown berry's affine rows, by the side it comes from.
	"berry_spin_1": [0x38, 0x3C1DE0, 0x3C1E3C, 0, 0, 0x57FC3C],
}
const TEXTS: Dictionary = {
	"text_start": [0x42D31B, 0x42D37B, 0, 0, 0x33973A],
	"text_was_made": [0x42D37C, 0x42D3DC, 0, 0, 0x33979D],
	"text_mister": [0x2162B8, 0x216248, 0, 0, 0x3397A8],
	"text_laddie": [0x2162BF, 0x21624F, 0, 0, 0x3397AF],
	"text_lassie": [0x2162C6, 0x216256, 0, 0, 0x3397B6],
	"text_master": [0, 0, 0, 0, 0x3397BD],
	"text_dude": [0, 0, 0, 0, 0x3397C4],
	"text_miss": [0, 0, 0, 0, 0x3397C9],
	"text_again": [0x42D3C9, 0x42D429, 0, 0, 0x339831],
	"text_out_of_berries": [0x42D3F0, 0x42D450, 0, 0, 0x339858],
	"text_case_full": [0x42D42E, 0x42D48E, 0, 0, 0x339896],
	"text_results": [0x42D48D, 0x42D4ED, 0, 0, 0x3398F5],
	"text_berry": [0x42D4AC, 0x42D50C, 0, 0, 0x339914],
	"text_time": [0x42D4B3, 0x42D513, 0, 0, 0x33991B],
	"text_min": [0x42D4C1, 0x42D521, 0, 0, 0x339921],
	"text_sec": [0x42D4C6, 0x42D526, 0, 0, 0x339928],
	"text_max_speed": [0x42D4CB, 0x42D52B, 0, 0, 0x33992E],
	"text_rpm": [0x42D4D9, 0x42D539, 0, 0, 0x33993C],
	"text_ranking": [0x42D4DF, 0x42D53F, 0, 0, 0x339947],
	"text_level_is": [0x42D4E7, 0x42D547, 0, 0, 0x33994F],
	"text_feel_is": [0x42D4F5, 0x42D555, 0, 0, 0x33995D],
	"text_period": [0x42D508, 0x42D568, 0, 0, 0x339970],
	"text_record": [0x42C2FA, 0x42C35A, 0, 0, 0x5EE44F],
	"text_players": [0x42C31E, 0x42C37E, 0, 0, 0x5EE473],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
