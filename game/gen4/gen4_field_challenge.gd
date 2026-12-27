class_name Gen4FieldChallenge
extends RefCounted
## Which picture and song a battle begins with (`enc_effects.c`; HeartGold's `unk_020517A4.s`).

enum Row { ROARK, GARDENIA, WAKE, MAYLENE, FANTINA, CANDICE, BYRON, VOLKNER, AARON, BERTHA, FLINT, LUCIAN, CYNTHIA, RIVAL, SHAYMIN, DRAGONS, UXIE_AZELF, MESPRIT, ARCEUS,
	MINOR_LEGENDS, CRESSELIA, BIRDS, GIRATINA, REGIS, GRUNT, COMMANDER, CYRUS, FRONTIER, LINK, DOUBLE, DOUBLE_WILD, FRONTIER_BRAIN, DOUBLE_LEADER, TRAINER, WILD } ## `ENCEFF_*`

const LOCAL: int = 0xFFFF ## The picture depends on the ground.
const PLATINUM_ONLY: Array[int] = [Row.BIRDS, Row.GIRATINA, Row.REGIS, Row.DOUBLE_LEADER]
const STAND_INS: Dictionary[int, int] = {Row.BIRDS: Row.WILD, Row.GIRATINA: Row.MINOR_LEGENDS, Row.REGIS: Row.WILD, Row.DOUBLE_LEADER: Row.DOUBLE}
const CLASSES: Dictionary[int, int] = { ## `TRAINER_CLASS_*`
	0x3E: Row.ROARK, 0x4A: Row.GARDENIA, 0x4B: Row.WAKE, 0x4C: Row.MAYLENE, 0x4D: Row.FANTINA, 0x4E: Row.CANDICE, 0x40: Row.BYRON, 0x4F: Row.VOLKNER,
	0x41: Row.AARON, 0x42: Row.BERTHA, 0x43: Row.FLINT, 0x44: Row.LUCIAN, 0x45: Row.CYNTHIA, 0x3F: Row.RIVAL, 0x56: Row.CYRUS,
	0x48: Row.COMMANDER, 0x57: Row.COMMANDER, 0x58: Row.COMMANDER, 0x49: Row.GRUNT, 0x59: Row.GRUNT,
	0x61: Row.FRONTIER_BRAIN, 0x63: Row.FRONTIER_BRAIN, 0x64: Row.FRONTIER_BRAIN, 0x65: Row.FRONTIER_BRAIN, 0x66: Row.FRONTIER_BRAIN,
}
const SPECIES: Dictionary[int, int] = {
	492: Row.SHAYMIN, 488: Row.CRESSELIA, 487: Row.GIRATINA, 377: Row.REGIS, 378: Row.REGIS, 379: Row.REGIS, 486: Row.MINOR_LEGENDS, 485: Row.MINOR_LEGENDS,
	491: Row.MINOR_LEGENDS, 479: Row.MINOR_LEGENDS, 481: Row.MESPRIT, 480: Row.UXIE_AZELF, 482: Row.UXIE_AZELF, 483: Row.DRAGONS, 484: Row.DRAGONS,
	493: Row.ARCEUS, 144: Row.BIRDS, 145: Row.BIRDS, 146: Row.BIRDS,
}
const PAL_PARK_MAP: int = 251
const WATER: int = 7 ## `TERRAIN_*`
const CAVE: int = 5
const VERMILION: int = 5 ## HeartGold plays Kanto's songs once the player has flown the flag of this town, on a map of Kanto.
const KANTO_SONGS: Dictionary[int, int] = {1116: 1125, 1117: 1126}
const GOLD_TRAINER: int = 41
const GOLD_WILD: int = 42
const GOLD_ROCKETS: Array[int] = [29, 34]
const GOLD_KEEP: Array[int] = [39, 43, 44]
const DOUBLES: int = 2
const LINK: int = 4
const FACILITY: int = 0x80


static func of(field: Gen4Field, setup: Dictionary) -> Vector2i: ## The picture's number and the song's.
	var row: int = _gold_row(field, setup) if field.is_heartgold() else _row(field, setup)
	var table: PackedByteArray = field.files.member(&"table/battle_songs")
	if field.family == &"diamond":
		row = STAND_INS.get(row, row)
		row -= PLATINUM_ONLY.filter(func(missing: int) -> bool: return missing < row).size()
	var picture: int = table.decode_u16(row * 4)
	var song: int = table.decode_u16(row * 4 + 2)
	if field.header.get("kanto", false) and field.state.flag(Gen4FieldFlags.FLY_POINTS + VERMILION):
		song = KANTO_SONGS.get(song, song)
	var own: int = int(field.data.trainer(int(setup.get("trainer_a", 0))).get("battle_music", -1)) ## A mod's.
	song = own if own >= 0 else song
	return Vector2i(_local(setup) if picture == LOCAL else picture, song)


static func frontier_song(files: Gen4Files, family: StringName, brain: bool) -> int: ## In the Battle Frontier's own rooms, which show no transition of these.
	var row: int = (GOLD_KEEP[0] if brain else 35) if family == &"heartgold" else Row.FRONTIER_BRAIN if brain else Row.FRONTIER
	return files.member(&"table/battle_songs").decode_u16(row * 4 + 2)


static func _row(field: Gen4Field, setup: Dictionary) -> int: ## `EncEffects_GetEffectPair`
	var type: int = setup.type
	if type & 1 == 0:
		var row: int = SPECIES.get(int(setup.enemy[0].species), Row.WILD)
		if row in [Row.REGIS, Row.BIRDS] and field.map == PAL_PARK_MAP:
			row = Row.WILD
		return Row.DOUBLE_WILD if row == Row.WILD and type & DOUBLES != 0 else row
	var out: int = CLASSES.get(_class(field, setup), Row.TRAINER)
	if type & FACILITY != 0:
		return Row.FRONTIER_BRAIN if out == Row.FRONTIER_BRAIN else Row.FRONTIER
	if out in [Row.GRUNT, Row.COMMANDER, Row.CYRUS] or type & (DOUBLES | LINK) == 0:
		return out
	if type & DOUBLES != 0:
		return Row.DOUBLE_LEADER if out == Row.VOLKNER else Row.DOUBLE
	return Row.LINK


static func _gold_row(field: Gen4Field, setup: Dictionary) -> int: ## `BattleSetup_GetTransitionAndMusicParam`
	var type: int = setup.type
	if type & 1 == 0:
		var row: int = _listed(field, &"table/battle_species", int(setup.enemy[0].species), GOLD_WILD)
		return 38 if row == GOLD_WILD and type & DOUBLES != 0 else row
	var out: int = _listed(field, &"table/battle_classes", _class(field, setup), GOLD_TRAINER)
	if type & FACILITY != 0:
		return out if out == GOLD_KEEP[0] else (37 if type & DOUBLES != 0 else 35)
	if out >= GOLD_ROCKETS[0] and out <= GOLD_ROCKETS[1] or out in GOLD_KEEP:
		return out
	if type & DOUBLES != 0:
		return 37
	return 36 if type & LINK != 0 else out


static func _class(field: Gen4Field, setup: Dictionary) -> int: ## Those of the Battle Tower are no trainers of the maps.
	return int((setup.get("trainers", {}).get(1, field.data.trainer(int(setup.trainer_a))) as Dictionary).get("class", 0))


static func _listed(field: Gen4Field, table: StringName, number: int, other: int) -> int: ## Ten bits of a number, six of its row.
	var rows: PackedByteArray = field.files.member(table)
	for at: int in range(0, rows.size() - 1, 2):
		if rows.decode_u16(at) & 0x3FF == number:
			return rows.decode_u16(at) >> 10
	return other


static func _local(setup: Dictionary) -> int: ## `CutInEffects_ForBattle`
	var ground: int = {WATER: 2, CAVE: 4}.get(int(setup.terrain), 0)
	var stronger: bool = int(setup.enemy[0].level) > _able(setup.player)
	return (6 if int(setup.type) & 1 != 0 else 0) + ground + (1 if stronger else 0)


static func _able(party: Array) -> int: ## The level of whoever fights first.
	for mon: Dictionary in party:
		if int(mon.hp) > 0 and not mon.egg:
			return int(mon.level)
	return 0
