class_name Gen3BattleBackdrop
extends RefCounted # `battle_bg.c`: which background and entry strip a battle uses, by runs of the `battle_ui` section.

enum {GRASS, LONG_GRASS, SAND, UNDERWATER, WATER, POND, MOUNTAIN, CAVE, BUILDING, PLAIN, LINK, GYM, LEADER, INDOOR_2, INDOOR_1, LORELEI, BRUNO, AGATHA, LANCE, CHAMPION}

const TRAINER: int = 8 # `BATTLE_TYPE_*` in Emerald's numbering.
const POKEDUDE: int = 0x100000000
const KYOGRE_GROUDON: int = 0x1000
const GROUDON: int = 0x10000000
const KYOGRE: int = 0x20000000
const RAYQUAZA: int = 0x40000000
const LINKED: Dictionary = {&"emerald": 0x023F0902, &"firered": 0x800000902, &"ruby": 0x00000902} # Link, e-Reader and Battle Tower or Frontier battles, FireRed's Trainer Tower too.
const STADIUM: Array[String] = ["", "", "magma", "aqua", "sidney", "phoebe", "glacia", "drake"] # By `MAP_BATTLE_SCENE_*`.
const SCENE_GYM: int = 1
const SCENE_FRONTIER: int = 8
const FIRERED_SCENES: Array[int] = [-1, GYM, INDOOR_1, INDOOR_2, LORELEI, BRUNO, AGATHA, LANCE, LINK] # `sMapBattleSceneMapping`.
const CLASSES: Dictionary = {&"emerald": [0x20, 0x26], &"firered": [84, 90], &"ruby": [0x19, 0x20]} # `TRAINER_CLASS_LEADER` and `_CHAMPION`.


static func pick(engine: StringName, setup: Dictionary, trainer_class: int, sapphire: bool = false) -> Dictionary: # `tiles`, `map`, `palette`, `entry` run names and the `slide` environment.
	var environment: int = clampi(int(setup.get("environment", 0)), 0, PLAIN)
	var flags: int = int(setup.get("flags", 0))
	var scene: int = int(setup.get("battle_scene", 0))
	var rank: int = (CLASSES[engine] as Array).find(trainer_class) if flags & TRAINER != 0 or String(setup.get("kind", "")) == "trainer" else -1
	if engine == &"firered":
		return _firered(environment, flags, scene, rank)
	var legend: Dictionary = _legend(engine, flags, environment, sapphire)
	if not legend.is_empty():
		return legend
	if flags & int(LINKED[engine]) != 0:
		return _row(BUILDING, "palette_frontier", BUILDING)
	if rank == 0:
		return _row(BUILDING, "palette_leader", BUILDING, environment)
	if rank == 1:
		return _stadium("champion", environment)
	if scene == SCENE_GYM or scene == SCENE_FRONTIER:
		return _row(BUILDING, "palette_gym" if scene == SCENE_GYM else "palette_frontier", BUILDING, environment)
	if scene > SCENE_GYM and scene < STADIUM.size():
		return _stadium(STADIUM[scene], environment)
	return _row(environment, "", environment)


static func _legend(engine: StringName, flags: int, environment: int, sapphire: bool) -> Dictionary:
	if engine == &"ruby":
		if flags & KYOGRE_GROUDON == 0:
			return {}
		return _row(WATER, "palette_kyogre", UNDERWATER) if sapphire else _row(CAVE, "palette_groudon", CAVE, environment)
	if flags & GROUDON != 0:
		return _row(CAVE, "palette_groudon", CAVE, environment)
	if flags & KYOGRE != 0:
		return _row(WATER, "palette_kyogre", UNDERWATER, environment)
	if flags & RAYQUAZA != 0:
		return {"tiles": "rayquaza_tiles", "map": "rayquaza_map", "palette": "palette_rayquaza", "entry": "rayquaza_entry", "slide": environment}
	return {}


static func _firered(environment: int, flags: int, scene: int, rank: int) -> Dictionary:
	if flags & int(LINKED[&"firered"]) != 0:
		return _row(LINK, "", BUILDING, environment)
	if flags & POKEDUDE != 0:
		return _row(GRASS, "", GRASS)
	if rank >= 0:
		return _row(LEADER if rank == 0 else CHAMPION, "", BUILDING, environment)
	if scene == 0:
		return _row(environment, "", environment)
	return _row(FIRERED_SCENES[scene] if scene < FIRERED_SCENES.size() else PLAIN, "", BUILDING, environment)


static func _row(row: int, palette: String, entry: int, slide: int = -1) -> Dictionary:
	return {"tiles": "environment_%d_tiles" % row, "map": "environment_%d_map" % row, "palette": "environment_%d_palette" % row if palette.is_empty() else palette,
		"entry": "environment_%d_entry" % entry, "slide": entry if slide < 0 else slide}


static func _stadium(name: String, slide: int) -> Dictionary:
	return {"tiles": "stadium_tiles", "map": "stadium_map", "palette": "palette_" + name, "entry": "environment_%d_entry" % BUILDING, "slide": slide}
