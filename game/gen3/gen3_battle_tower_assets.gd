class_name Gen3BattleTowerAssets
extends RefCounted # battle_tower.c's tables in Ruby and Sapphire, by [Gen3Assets]' `battle_tower` section. FireRed keeps the Pokémon without a tower.

const CLASS_COUNT: int = 77
const TRAINER_BYTES: int = 24
const MON_BYTES: int = 16
const TABLE: Dictionary = {
	"trainers": [100 * TRAINER_BYTES, 0x402F1C, 0x402F78, 0, 0, 0],
	"mons_50": [300 * MON_BYTES, 0x4038FC, 0x403958, 0, 0, 0],
	"mons_100": [300 * MON_BYTES, 0x404BBC, 0x404C18, 0, 0, 0],
	"items": [63 * 2, 0x40387C, 0x4038D8, 0, 0, 0],
	"male_classes": [30, 0x405E7C, 0x405ED8, 0, 0, 0],
	"female_classes": [20, 0x405E9A, 0x405EF6, 0, 0, 0],
	"male_people": [30, 0x405EAE, 0x405F0A, 0, 0, 0],
	"female_people": [20, 0x405ECC, 0x405F28, 0, 0, 0],
	"banned": [10 * 2, 0x405EE0, 0x405F3C, 0, 0, 0],
	"short_prizes": [6 * 2, 0x405EF6, 0x405F52, 0, 0, 0],
	"long_prizes": [9 * 2, 0x405F02, 0x405F5E, 0, 0, 0],
	"class_pictures": [CLASS_COUNT, 0x1FDDE8, 0x1FDD78, 0, 0, 0],
	"class_numbers": [CLASS_COUNT, 0x1FDE35, 0x1FDDC5, 0, 0, 0],
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if TABLE["class_numbers"][game + 1] == 0:
		return ""
	var names := PackedByteArray()
	var first: int = int(Gen3Layout.for_id(rom.id)["trainer_class_names"])
	for index: int in CLASS_COUNT:
		var number: int = rom.u8(int(TABLE["class_numbers"][game + 1]) + index)
		names.append_array(rom.slice(first + number * Gen3Layout.TRAINER_CLASS_NAME_SIZE, Gen3Layout.TRAINER_CLASS_NAME_SIZE))
	put.call("class_names", names, first)
	return ""
