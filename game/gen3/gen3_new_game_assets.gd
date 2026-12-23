class_name Gen3NewGameAssets
extends RefCounted # Birch's and Oak's speeches, by [Gen3Assets]' `new_game` section.

const TABLE: Dictionary = {
	"birch": [0x800, 0x39DC2C, 0x39DA74, 0, 0, 0x553A90],
	"birch_palette": [0x20, 0x39E42C, 0x39E274, 0, 0, 0x55A950],
	"stage_tiles": [Gen3Assets.LZ, 0x1E76A4, 0x1E7634, 0, 0, 0x2FED3C],
	"stage_map": [Gen3Assets.LZ, 0x1E784C, 0x1E77DC, 0, 0, 0x2FEEF0],
	"stage_palettes": [0x40, 0x1E7664, 0x1E75F4, 0, 0, 0x2FECFC],
	"stage_gradient": [0x20, 0x1E7974, 0x1E7904, 0, 0, 0x2FF018],
	"oak_palettes": [0x80, 0, 0, 0x4605C8, 0x45FFF8, 0],
	"guide_tiles": [Gen3Assets.LZ, 0, 0, 0x460648, 0x460078, 0],
	"pikachu_map": [Gen3Assets.LZ, 0, 0, 0x460C08, 0x460638, 0],
	"oak_tiles": [Gen3Assets.LZ, 0, 0, 0x460D04, 0x460734, 0],
	"oak_map": [Gen3Assets.LZ, 0, 0, 0x460D48, 0x460778, 0],
	"guide_map_1": [0xA0, 0, 0, 0x460DF4, 0x460824, 0],
	"guide_map_2": [0xA0, 0, 0, 0x460E94, 0x4608C4, 0],
	"girl_palette": [0x40, 0, 0, 0x460F34, 0x460964, 0],
	"girl_tiles": [Gen3Assets.LZ, 0, 0, 0x460F74, 0x4609A4, 0],
	"boy_palette": [0x40, 0, 0, 0x46165C, 0x46108C, 0],
	"boy_tiles": [Gen3Assets.LZ, 0, 0, 0x46169C, 0x4610CC, 0],
	"oak_palette": [0x40, 0, 0, 0x461D34, 0x461764, 0],
	"oak_picture": [Gen3Assets.LZ, 0, 0, 0x461D74, 0x4617A4, 0],
	"rival_palette": [0x40, 0, 0, 0x46240C, 0x461E3C, 0],
	"rival_tiles": [Gen3Assets.LZ, 0, 0, 0x46244C, 0x461E7C, 0],
	"platform": [Gen3Assets.LZ, 0, 0, 0x462A70, 0x4624A0, 0],
	"platform_palette": [0x20, 0, 0, 0x462A30, 0x462460, 0],
	"pikachu_palette": [0x20, 0, 0, 0x462A50, 0x462480, 0],
	"pikachu_body": [Gen3Assets.LZ, 0, 0, 0x462BD4, 0x462604, 0],
	"pikachu_ears": [Gen3Assets.LZ, 0, 0, 0x462D94, 0x4627C4, 0],
	"font_normal": [0x8000, 0, 0, 0x20F688, 0x20F664, 0],
	"font_normal_widths": [0x200, 0, 0, 0x217688, 0x217664, 0],
	"pikachu_eyes": [Gen3Assets.LZ, 0, 0, 0x462E78, 0x4628A8, 0],
}
const TEXTS: Dictionary = {
	"welcome": [0x1C6D90, 0x1C6D20, 0x1C5CE8, 0x1C5CC4, 0x2C897B],
	"this_is": [0x1C6E10, 0x1C6DA0, 0x1C5D76, 0x1C5D52, 0x5E8692],
	"inhabited": [0x1C6E32, 0x1C6DC2, 0x1C5D82, 0x1C5D5E, 0x2C8A1F],
	"study": [0, 0, 0x1C5DBB, 0x1C5D97, 0],
	"and_you": [0x1C6FE3, 0x1C6F73, 0x1C5E2D, 0x1C5E09, 0x2C8BD0],
	"gender_question": [0x1C6FF0, 0x1C6F80, 0x1C5A45, 0x1C5A21, 0x2C8BDD],
	"name_question": [0x1C7012, 0x1C6FA2, 0x1C5E5A, 0x1C5E36, 0x2C8BFF],
	"so_its": [0x1C702F, 0x1C6FBF, 0x1C5E83, 0x1C5E5F, 0x2C8C1C],
	"okay": [0x1C703D, 0x1C6FCD, 0, 0, 0x2C8C2A],
	"rival_question": [0, 0, 0x1C5E9E, 0x1C5E7A, 0],
	"rival_again": [0, 0, 0x1C5F01, 0x1C5EDD, 0],
	"rival_confirm": [0, 0, 0x1C5F25, 0x1C5F01, 0],
	"rival_remember": [0, 0, 0x1C5F35, 0x1C5F11, 0],
	"ready": [0x1C708C, 0x1C701C, 0x1C5F64, 0x1C5F40, 0x2C8C7A],
	"boy": [0x40DFB3, 0x40E013, 0x415E03, 0x415C3F, 0x5E858F],
	"girl": [0x40DFB7, 0x40E017, 0x415E07, 0x415C43, 0x5E8593],
	"new_name": [0x40DFBC, 0x40E01C, 0x1C57BF, 0x1C579B, 0],
	"controls": [0, 0, 0x415D9C, 0x415BD8, 0],
	"next": [0, 0, 0x415DB8, 0x415BF4, 0],
	"next_back": [0, 0, 0x415DC0, 0x415BFC, 0],
	"guide_intro": [0, 0, 0x1C589D, 0x1C5879, 0],
	"guide_0": [0, 0, 0x1C58E5, 0x1C58C1, 0],
	"guide_1": [0, 0, 0x1C592A, 0x1C5906, 0],
	"guide_2": [0, 0, 0x1C5969, 0x1C5945, 0],
	"guide_3": [0, 0, 0x1C599B, 0x1C5977, 0],
	"guide_4": [0, 0, 0x1C59BF, 0x1C599B, 0],
	"guide_5": [0, 0, 0x1C59F1, 0x1C59CD, 0],
	"pikachu_0": [0, 0, 0x1C5A74, 0x1C5A50, 0],
	"pikachu_1": [0, 0, 0x1C5B5B, 0x1C5B37, 0],
	"pikachu_2": [0, 0, 0x1C5C29, 0x1C5C05, 0],
}
const NAMES: Dictionary = { # [method Gen3SceneAssets.string_table]'s rows, by count: Ruby's menu starts with NEW NAME.
	"male": [[5, 5, 19, 19, 20], [0x1E79D8, 0x1E7968, 0x4630EC, 0x462B1C, 0x2FF128]],
	"female": [[5, 5, 19, 19, 20], [0x1E7A00, 0x1E7990, 0x463138, 0x462B68, 0x2FF178]],
	"rival": [[0, 0, 4, 4, 0], [0, 0, 0x463184, 0x462BB4, 0]],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var failed: String = Gen3SceneAssets.strings(rom, game, TEXTS, put)
	for name: String in NAMES:
		if failed.is_empty():
			var row: Array = [NAMES[name][0][game], 2 if game < 2 else 1]
			failed = Gen3SceneAssets.string_table(rom, game, name, row + NAMES[name][1], put)
	return failed
