class_name Gen3TrainerTowerAssets
extends RefCounted # FireRed's trainer_tower.c and Emerald's trainer_hill.c: their tables, their built-in floors and the board of records both hang up, by [Gen3Assets]' `trainer_tower` section.

const TABLE: Dictionary = {
	"header": [8, 0, 0, 0x48280C, 0x4820F8, 0],
	"single_looks": [0x14C, 0, 0, 0x479F38, 0x479824, 0],
	"double_looks": [0x50, 0, 0, 0x47A084, 0x479970, 0],
	"class_music": [0x1A4, 0, 0, 0x47A0D4, 0x4799C0, 0],
	"layouts": [0x30, 0, 0, 0x47A2E4, 0x479BD0, 0],
	"prizes": [0x1E, 0, 0, 0x47A314, 0x479C00, 0],
	"music": [0x1C, 0, 0, 0x47A332, 0x479C1E, 0],
	"single_mons": [0x10, 0, 0, 0x47A34E, 0x479C3A, 0],
	"double_mons": [0x10, 0, 0, 0x47A35E, 0x479C4A, 0],
	"knockout_mons": [0x18, 0, 0, 0x47A36E, 0x479C5A, 0],
	"pictures": [0x96, 0, 0, 0x253918, 0x2538F4, 0],
	"classes": [0x96, 0, 0, 0x2539AE, 0x25398A, 0],
	"class_names": [0x56F, 0, 0, 0x23E5C8, 0x23E5A4, 0],
	"board_tiles": [0xC0, 0, 0, 0x3F63F8, 0x3F6234, 0x5B3484],
	"board_palette": [0x20, 0, 0, 0x3F64B8, 0x3F62F4, 0x5B3544],
	"board_map": [0x800, 0, 0, 0x3F64D8, 0x3F6314, 0x5B3564],
	"hill": [4 * 0xEE8, 0, 0, 0, 0, 0x626814], # `sChallenge_Normal` and its floors, then the three others.
	"hill_prizes": [20 * 12, 0, 0, 0, 0, 0x62A48C], # Two sets of ten lists of six.
}
const FLOORS: Array[int] = [0, 0, 0x482814, 0x482100, 0] # `gTrainerTowerFloors`, by challenge and then by floor.
const CHALLENGES: int = 4
const HEIGHT: int = 8 # `MAX_TRAINER_TOWER_FLOORS`.
const FLOOR_BYTES: int = 0x3E0


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var floors := PackedByteArray()
	for index: int in CHALLENGES * HEIGHT if FLOORS[game] != 0 else 0:
		var floor_bytes: PackedByteArray = Gen3Assets.pointed(rom, FLOORS[game], index, FLOOR_BYTES)
		if floor_bytes.is_empty():
			return "gTrainerTowerFloors row %d leaves the dump." % index
		floors.append_array(floor_bytes)
	if not floors.is_empty():
		put.call("floors", floors, FLOORS[game])
	return ""
