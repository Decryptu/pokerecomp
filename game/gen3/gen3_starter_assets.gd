class_name Gen3StarterAssets
extends RefCounted # Professor Birch's bag, by [Gen3Assets]' `starter` section; FireRed and LeafGreen have none.

const TABLE: Dictionary = {
	"grass_palette": [0x40, 0x3F6308, 0x3F6364, 0, 0, 0x5B0A00],
	"tiles": [Gen3Assets.LZ, 0x3F670C, 0x3F6768, 0, 0, 0x5B0E04],
	"bag_map": [Gen3Assets.LZ, 0x3F6388, 0x3F63E4, 0, 0, 0x5B0A80],
	"grass_map": [Gen3Assets.LZ, 0x3F6514, 0x3F6570, 0, 0, 0x5B0C0C],
	"balls": [Gen3Assets.LZ, 0x3F71B4, 0x3F7210, 0, 0, 0x5B18AC],
	"balls_palette": [0x20, 0x3F6348, 0x3F63A4, 0, 0, 0x5B0A40],
	"circle": [Gen3Assets.LZ, 0x3F74D4, 0x3F7530, 0, 0, 0x5B1BCC],
	"circle_palette": [0x20, 0x3F6368, 0x3F63C4, 0, 0, 0x5B0A60],
	"starters": [6, 0x3F76E0, 0x3F773C, 0, 0, 0x5B1DF8],
}
const TEXTS: Dictionary = {
	"trouble": [0x40E584, 0x40E5E3, 0, 0, 0x5E8C53],
	"confirm": [0x40E5C7, 0x40E626, 0, 0, 0x5E8C90],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	return Gen3SceneAssets.strings(rom, game, TEXTS, put)
