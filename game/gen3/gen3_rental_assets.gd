class_name Gen3RentalAssets
extends RefCounted # battle_factory_screen.c's pictures and texts, by [Gen3Assets]' `rental` section; only Emerald rents Pokémon out.

const TABLE: Dictionary = {
	"palette": [0x40, 0, 0, 0, 0, 0xDC0714],
	"tiles": [0x440, 0, 0, 0, 0, 0xDC0754],
	"map": [0x800, 0, 0, 0, 0, 0xDC0B94],
	"balls": [Gen3Assets.LZ, 0, 0, 0, 0, 0x5B18AC],
	"ball_palette": [0x20, 0, 0, 0, 0, 0x60F13C],
	"chosen_ball_palette": [0x20, 0, 0, 0, 0, 0x60F15C],
	"button_palette": [0x20, 0, 0, 0, 0, 0x60F17C],
	"arrow": [0x80, 0, 0, 0, 0, 0x60F3BC],
	"cursor_left": [0x100, 0, 0, 0, 0, 0x60F43C],
	"cursor_right": [0x100, 0, 0, 0, 0, 0x60F53C],
	"button_left": [0x80, 0, 0, 0, 0, 0x60F63C],
	"button_right": [0x100, 0, 0, 0, 0, 0x60F6BC],
	"lit_left": [0x80, 0, 0, 0, 0, 0x60F7BC],
	"lit_middle": [0x100, 0, 0, 0, 0, 0x60F83C],
	"lit_right": [0x100, 0, 0, 0, 0, 0x60F93C],
	"pane_map": [0x80, 0, 0, 0, 0, 0x61023C],
	"pane_tiles": [0x60, 0, 0, 0, 0, 0x61033C],
	"pane_palette": [4, 0, 0, 0, 0, 0x61039C],
	"text_palette": [10, 0, 0, 0, 0, 0x61046C],
}
const TEXTS: Dictionary = {
	"text_rental": [0, 0, 0, 0, 0x5EEBB2],
	"text_first": [0, 0, 0, 0, 0x5EEBC1],
	"text_second": [0, 0, 0, 0, 0x5EEBDB],
	"text_third": [0, 0, 0, 0, 0x5EEBF6],
	"text_rent": [0, 0, 0, 0, 0x5EEC10],
	"text_summary": [0, 0, 0, 0, 0x5EEC15],
	"text_others": [0, 0, 0, 0, 0x5EEC1D],
	"text_deselect": [0, 0, 0, 0, 0x5EEC24],
	"text_all_three": [0, 0, 0, 0, 0x5EEC2D],
	"text_yes": [0, 0, 0, 0, 0x5EEC49],
	"text_no": [0, 0, 0, 0, 0x5EEC4D],
	"text_same": [0, 0, 0, 0, 0x5EEC50],
	"text_swapping": [0, 0, 0, 0, 0x5EEC66],
	"text_give": [0, 0, 0, 0, 0x5EEC73],
	"text_take": [0, 0, 0, 0, 0x5EEC8B],
	"text_swap": [0, 0, 0, 0, 0x5EECA5],
	"text_rechoose": [0, 0, 0, 0, 0x5EECB2],
	"text_quit": [0, 0, 0, 0, 0x5EECBB],
	"text_for_swap": [0, 0, 0, 0, 0x5EECD1],
	"text_cancel": [0, 0, 0, 0, 0x5EECDD],
	"text_accept": [0, 0, 0, 0, 0x5EECF0],
	"text_already": [0, 0, 0, 0, 0x5EED0A],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
