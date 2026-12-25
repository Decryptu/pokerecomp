class_name Gen3WildEncounter
extends RefCounted # `wild_encounter.c`'s standard encounters and `field_control_avatar.c`'s immunity steps.

const MAX_RATE: int = 1600
const IMMUNITY_STEPS: int = 4
const NEW_METATILE_ODDS: int = 60 # AllowWildCheckOnNewMetatile.
const BIKE_FLAGS: int = Gen3PlayerAvatar.Flag.MACH_BIKE | Gen3PlayerAvatar.Flag.ACRO_BIKE
const BRIDGES: Dictionary = { # `MetatileBehavior_IsBridgeOverWater` and Ruby's `_IsBridge`; FireRed's is a stub.
	&"ruby": [0x70, 0x71, 0x72, 0x73], &"firered": [], &"emerald": [0x70, 0x71, 0x72, 0x73, 0x7C, 0x7D, 0x7E, 0x7F]}
const FLUTE_FLAGS: Dictionary = {&"ruby": [0x84D, 0x84E], &"firered": [0x803, 0x804], &"emerald": [0x8AD, 0x8AE]} # `FLAG_SYS_ENC_UP_ITEM`, `_DOWN_ITEM`.
const ALTERING_CAVE_VAR: Dictionary = {&"firered": 0x4024, &"emerald": 0x403E}
const SOOTOPOLIS: Vector2i = Vector2i(0, 7)
const LEGENDARIES_IN_SOOTOPOLIS: int = 0x53
const ENCOUNTER_TYPE_SHIFT: int = 24 # METATILE_ATTRIBUTE_ENCOUNTER_TYPE.
const ENCOUNTER_LAND: int = 1
const ENCOUNTER_WATER: int = 2
const CLEANSE_TAG: int = 190
const SANDSTORM: int = 8
const TYPE_STEEL: int = 8
const TYPE_ELECTRIC: int = 13
const STENCH: int = 1
const SAND_VEIL: int = 8
const STATIC: int = 9
const INTIMIDATE: int = 22
const ILLUMINATE: int = 35
const MAGNET_PULL: int = 42
const PRESSURE: int = 46
const KEEN_EYE: int = 51
const HUSTLE: int = 55
const ARENA_TRAP: int = 71
const VITAL_SPIRIT: int = 72
const WHITE_SMOKE: int = 73
const SUCTION_CUPS: int = 21
const STICKY_HOLD: int = 60
const SYNCHRONIZE: int = 28
const CUTE_CHARM: int = 56
const TANOBY := Vector2i(2, 27) # The first of the ruins' chambers.
const TANOBY_LETTERS: Array[String] = ["AAAAAAAAAAA?", "CCCDDDHHHUUO", "NNNNSSSSIIEE", "PPLLJJRRRQQQ", "YYTTGGGFFFKK", "VVVWWWXXMMBB", "ZZZZZZZZZZZ!"] # `sUnownLetterSlots`.
const LETTERS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ!?" # By `GET_UNOWN_LETTER`.
const SWARM_CHANCE: int = 100 # Beside the map's own hundred, for `OUTBREAK_SHARE`.
const FEEDER_ODDS: int = 80 # Of 100, that a Safari Pokémon comes for the block it likes.

var disabled: bool = false # `sWildEncountersDisabled`.
var hall: Dictionary = {} # The `rate` and `slots` of a Frontier hall's own floor, and the `tune` that fits whoever comes to the challenge.
var _data: GameData
var _events: Gen3EventData
var _engine: StringName
var _steps: int = 0 # `sWildEncounterImmunitySteps`; FireRed's `stepsSinceLastEncounter`.
var _previous: int = 0
var _rate_buff: int = 0
var _frlg_rng: int = 0 # `sWildEncounterData.rngState`, its own stream on FireRed.


func _init(data: GameData, events: Gen3EventData, engine: StringName) -> void:
	_data = data
	_events = events
	_engine = engine
	_frlg_rng = events.random.next() # SeedWildEncounterRng(Random()).


func restart_immunity() -> void: # RestartWildEncounterImmunitySteps, after a warp or a battle.
	_rate_buff = 0
	_steps = 0


func rock_smash(map: Vector2i, avatar_flags: int) -> Dictionary:
	var info: Dictionary = _info(&"rock_smash", map)
	if info.is_empty() or not _rate_test(int(info["rate"]), avatar_flags, true):
		return {}
	return _generate(info, &"rock_smash")


func sweet_scent(map: Vector2i, behavior: int, attributes: int) -> Dictionary:
	if not hall.is_empty():
		return _meet_in_hall(false)
	var method: StringName = _tile_method(behavior, attributes)
	var info: Dictionary = _tile_info(method, map)
	return {} if info.is_empty() else _meet(info, method, map, false)


func fishing_bite(map: Vector2i, rod: StringName) -> bool:
	if _info(rod, map).is_empty():
		return false
	if _engine == &"emerald" and _ability() in [SUCTION_CUPS, STICKY_HOLD] and _events.random.next() % 100 > 14:
		return true
	return _events.random.next() & 1 == 0


func fishing(map: Vector2i, rod: StringName, grid: Gen3MapGrid, cell: Vector2i) -> Dictionary: # [param cell] is the water before the player.
	var slots: Array = _info(rod, map).get("slots", [])
	if _engine != &"firered" and map == Gen3DexArea.FEEBAS_MAP and Gen3Feebas.bites(_data, _events, grid, cell):
		return {"species": Gen3DexArea.FEEBAS, "level": _level(Gen3Feebas.SLOT), "area": String(rod)}
	if slots.is_empty():
		return {}
	var row: Dictionary = slots[_roll_slot(slots)]
	return {"species": int(row["species"]), "level": _level(row), "area": String(rod)}


func nature(map: Vector2i, cell: Vector2i) -> int: # Hoenn's `PickWildMonNature`: a block in a feeder near [param cell] draws one that likes it.
	if _events.flag_get(int(Gen3FieldInput.FLAGS[_engine]["safari"])) and _events.random.next() % 100 < FEEDER_ODDS:
		var feeder: int = _events.feeders.within_reach(map.y, cell)
		var drawn: int = _fed_nature(_events.feeders.block(feeder)) if feeder >= 0 else -1
		if drawn >= 0:
			return drawn
	if _engine == &"emerald" and _ability() == SYNCHRONIZE and _events.random.next() % 2 == 0:
		return Gen3Mon.nature(_lead())
	return _events.random.next() % Gen3Mon.NATURES


func _fed_nature(block: Array) -> int: # The first that likes [param block] of all natures in a shuffled order, -1 for a block nobody likes.
	var natures: Array = range(Gen3Mon.NATURES)
	for index: int in Gen3Mon.NATURES - 1:
		for other: int in range(index + 1, Gen3Mon.NATURES):
			if _events.random.next() & 1 == 1:
				var held: int = natures[index]
				natures[index] = natures[other]
				natures[other] = held
	var blocks := Gen3Pokeblocks.new(_data, _events)
	for drawn: int in natures:
		if blocks.gain(drawn, block) > 0:
			return drawn
	return -1


func gender(species: int) -> int: # Emerald's lead with Cute Charm calls the other gender; -1 leaves it to chance.
	if _engine != &"emerald" or _ability() != CUTE_CHARM or int(_data.species(species).get("gender_ratio", 255)) in [0, 254, 255] or _events.random.next() % 3 == 0:
		return -1
	var lead: Dictionary = _lead()
	return Gen3Mon.GENDER_MALE if Gen3Mon.gender_of(_data, int(lead["species"]), int(lead["personality"])) == Gen3Mon.GENDER_FEMALE else Gen3Mon.GENDER_FEMALE


func check(map: Vector2i, behavior: int, attributes: int, avatar_flags: int) -> Dictionary: # CheckStandardWildEncounter: the `species`, `level` and `area` to fight, empty for none.
	if _engine == &"firered":
		return _check_frlg(map, behavior, attributes, avatar_flags)
	if _steps < IMMUNITY_STEPS:
		_steps += 1
		_previous = behavior
		return {}
	var previous: int = _previous
	_previous = behavior
	var mon: Dictionary = _standard(map, behavior, previous, avatar_flags)
	if not mon.is_empty():
		_steps = 0
		if _engine == &"emerald":
			_previous = 0
	return mon


func _standard(map: Vector2i, behavior: int, previous: int, avatar_flags: int) -> Dictionary: # StandardWildEncounter.
	if disabled:
		return {}
	var method: StringName = _tile_method(behavior, 0)
	if method == &"" and avatar_flags & Gen3PlayerAvatar.Flag.SURFING and behavior in BRIDGES[_engine]:
		method = &"surf"
	var info: Dictionary = _tile_info(method, map) if hall.is_empty() else hall
	if info.is_empty() or previous != behavior and _events.random.next() % 100 >= NEW_METATILE_ODDS:
		return {}
	if not _rate_test(int(info["rate"]), avatar_flags):
		return {}
	return _meet(info, method, map) if hall.is_empty() else _meet_in_hall(true)


func _meet_in_hall(watched: bool) -> Dictionary: # On any of its tiles, and past any Repel; [param watched] by a lead with Keen Eye.
	var mon: Dictionary = _generate(hall, &"land", false)
	if watched and _keen_eye_refuses(int(mon["level"])):
		return {}
	mon.merge(hall["tune"].call(int(mon["species"])), true)
	return {} if watched and _keen_eye_refuses(int(mon["level"])) else mon


func _check_frlg(map: Vector2i, behavior: int, attributes: int, avatar_flags: int) -> Dictionary: # TryStandardWildEncounter.
	var method: StringName = _tile_method(behavior, attributes)
	var info: Dictionary = _tile_info(method, map)
	if info.is_empty() or disabled or not _cooldown_passed(int(info["rate"])):
		_previous = behavior
		return {}
	var previous: int = _previous
	_previous = behavior
	if previous != behavior and _events.random.next() % 100 >= NEW_METATILE_ODDS:
		return {}
	var rate: int = int(info["rate"])
	var mon: Dictionary = _meet(info, method, map) if _rate_test(rate, avatar_flags) else {}
	if mon.is_empty():
		_rate_buff += rate
	else:
		_rate_buff = 0
		_steps = 0
	return mon


func _tile_method(behavior: int, attributes: int) -> StringName:
	if _engine == &"firered":
		match (attributes >> ENCOUNTER_TYPE_SHIFT) & 7:
			ENCOUNTER_LAND: return &"land"
			ENCOUNTER_WATER: return &"surf"
	elif _data.world_encounter_tile(behavior):
		return &"surf" if _data.world_surfable(behavior) else &"land"
	return &""


func method_at(grid: Gen3MapGrid, at: Vector2i) -> StringName: # Whose Pokémon a cell of [param grid] has, by its ground alone.
	return _tile_method(grid.behavior_at(at.x, at.y) & 0xFF, grid.attributes_at(at.x, at.y))


func slots(method: StringName, map: Vector2i) -> Array: # Those a step on [param map] draws from, a swarm's among them at its own share.
	var out: Array = _tile_info(method, map).get("slots", [])
	var swarming: Dictionary = Gen3Television.new(_data, _events).outbreak() if method == &"land" and _engine != &"firered" and not out.is_empty() else {}
	if swarming.is_empty() or map != Vector2i(0, int(swarming["map"])):
		return out
	return out + [{"species": int(swarming["species"]), "min_level": int(swarming["level"]), "max_level": int(swarming["level"]), "chance": SWARM_CHANCE}]


func variant_key() -> Array: # Moves whenever [method slots] would for one map.
	return [_events.var_get(int(ALTERING_CAVE_VAR[_engine])) if ALTERING_CAVE_VAR.has(_engine) else 0, _engine == &"emerald" and _events.flag_get(LEGENDARIES_IN_SOOTOPOLIS),
		int(Gen3Television.new(_data, _events).outbreak().get("species", 0)) if _engine != &"firered" else 0]


func _tile_info(method: StringName, map: Vector2i) -> Dictionary:
	if method == &"" or (method == &"surf" and _engine == &"emerald" and map == SOOTOPOLIS
			and _events.flag_get(LEGENDARIES_IN_SOOTOPOLIS)):
		return {}
	return _info(method, map)


func _cooldown_passed(encounter_rate: int) -> bool: # HandleWildEncounterCooldown, in its 256ths.
	var base: int = 0 if encounter_rate >= 80 else (8 if encounter_rate < 10 else 8 - encounter_rate / 10)
	var min_steps: int = base * 256
	var odds: int = 5 * 256
	var flute: int = _flute()
	if flute > 0:
		min_steps -= min_steps / 2
		odds += odds / 2
	elif flute < 0:
		min_steps *= 2
		odds /= 2
	if int(_lead().get("item", 0)) == CLEANSE_TAG:
		min_steps += min_steps / 3
		odds -= odds / 3
	var ability: int = _ability()
	if ability == STENCH:
		min_steps *= 2
		odds /= 2
	elif ability == ILLUMINATE:
		min_steps /= 2
		odds *= 2
	if _steps >= min_steps / 256:
		return true
	_steps += 1
	return _events.random.next() % 100 < odds / 256


func _flute() -> int: # ApplyFluteEncounterRateMod's two flags: above zero the White Flute, below it the Black.
	var flags: Array = FLUTE_FLAGS[_engine]
	return 1 if _events.flag_get(int(flags[0])) else (-1 if _events.flag_get(int(flags[1])) else 0)


func _rate_test(base: int, avatar_flags: int, ignore_ability: bool = false) -> bool: # WildEncounterCheck.
	var rate: int = base * 16
	if avatar_flags & BIKE_FLAGS:
		rate = rate * 80 / 100
	if _engine == &"firered":
		rate += _rate_buff * 16 / 200
	var flute: int = _flute()
	rate += rate / 2 if flute > 0 else (-rate + rate / 2 if flute < 0 else 0)
	if int(_lead().get("item", 0)) == CLEANSE_TAG:
		rate = rate * 2 / 3
	if not ignore_ability:
		rate = _ability_rate(rate)
	return _rate_roll() % MAX_RATE < mini(rate, MAX_RATE)


func _ability_rate(rate: int) -> int:
	var ability: int = _ability()
	if ability == STENCH:
		var weakened: Vector2i = hall.get("stench", Vector2i(1, 2))
		return rate * weakened.x / weakened.y
	if ability == ILLUMINATE:
		return rate * 2
	if _engine != &"emerald":
		return rate
	if ability == WHITE_SMOKE:
		return rate / 2
	if ability == ARENA_TRAP:
		return rate * 2
	return rate / 2 if ability == SAND_VEIL and _events.weather == SANDSTORM else rate


func _rate_roll() -> int: # FireRed's WildEncounterRandom: ISO_RANDOMIZE2 on a stream of its own.
	if _engine != &"firered":
		return _events.random.next()
	_frlg_rng = (_frlg_rng * 0x41C64E6D + 12345) & 0xFFFFFFFF
	return _frlg_rng >> 16


func _meet(info: Dictionary, method: StringName, map: Vector2i, check_level: bool = true) -> Dictionary: # The roamer comes before the map's own rows.
	var roaming: Dictionary = Gen3Roamer.encounter(_data, _events, map)
	if roaming.is_empty():
		var swarming: Dictionary = Gen3Television.new(_data, _events).swarm(map) if method == &"land" and _engine != &"firered" else {}
		if swarming.is_empty() or check_level and (not _allowed_by_repel(int(swarming["level"])) or _engine == &"emerald" and _keen_eye_refuses(int(swarming["level"]))):
			return _replaced(_generate(info, method, check_level), map, Gen2WorldEncounter.SOURCE_NORMAL, check_level)
		return _replaced(swarming.merged({"area": String(method)}), map, Gen2WorldEncounter.SOURCE_SWARM, check_level)
	var level: int = int(roaming["level"])
	if check_level and not _allowed_by_repel(level):
		return {}
	return {"species": int(roaming["species"]), "level": level, "area": String(method), "roamer": roaming}


func _replaced(mon: Dictionary, map: Vector2i, source: StringName, check_level: bool) -> Dictionary: # [method Gen2ModHost.substitute_wild], once the roamer had its chance; its roll is drawn for a provider alone.
	if mon.is_empty() or not Gen2ModHost.has_wild_substitutes():
		return mon
	var answer: Dictionary = Gen2ModHost.substitute_wild({"method": StringName(mon["area"]), "source": source, "map_group": map.x, "map_number": map.y,
		"species": int(mon["species"]), "level": int(mon["level"]), "generation": RomRegistry.GEN3, "roll": _events.random.next() & 0xFF})
	if answer.is_empty():
		return mon
	var named: Dictionary = Gen2WorldBattleAdapter.mod_wild(_data, answer)
	if named.has("refused"):
		Gen2ModHost.instance().refuse(answer["id"], named["refused"], str(answer))
		return mon
	var values: Dictionary = named["values"]
	if check_level and not _allowed_by_repel(int(values["level"])):
		return {}
	values.merge({"species": int(answer["species"]), "area": mon["area"], "mod_tag": StringName(answer.get("tag", answer["id"]))})
	return values


func _generate(info: Dictionary, method: StringName, check_level: bool = true) -> Dictionary: # TryGenerateWildMon's WILD_CHECK_REPEL and Emerald's WILD_CHECK_KEEN_EYE.
	var slots: Array = info["slots"]
	var index: int = _influenced_slot(slots, method)
	if index < 0:
		index = _roll_slot(slots)
	var row: Dictionary = slots[index]
	var level: int = _level(row)
	if check_level and (not _allowed_by_repel(level) or _engine == &"emerald" and _keen_eye_refuses(level)):
		return {}
	var out: Dictionary = {"species": int(row["species"]), "level": level, "area": String(method)}
	return out.merged({"letter": row["letter"]}) if row.has("letter") else out


func _influenced_slot(slots: Array, method: StringName) -> int: # TryGetAbilityInfluencedWildMonIndex; pret's non-BUGFIX build scans 12 water rows, past the table's five.
	if _engine != &"emerald" or method == &"rock_smash":
		return -1
	if method == &"land":
		var pulled: int = _typed_slot(slots, TYPE_STEEL, MAGNET_PULL)
		if pulled >= 0:
			return pulled
	return _typed_slot(slots, TYPE_ELECTRIC, STATIC)


func _typed_slot(slots: Array, type: int, ability: int) -> int:
	if _ability() != ability or _events.random.next() % 2 != 0:
		return -1
	var matches: Array[int] = []
	for index: int in slots.size():
		var types: Array = _data.species(int(slots[index]["species"])).get("types", [0, 0])
		if int(types[0]) == type or int(types[1]) == type:
			matches.append(index)
	if matches.is_empty() or matches.size() == slots.size():
		return -1
	return matches[_events.random.next() % matches.size()]


func _roll_slot(slots: Array) -> int: # ChooseWildMonIndex_Land and _WaterRock: `gWildMon*Chances` total 100.
	var roll: int = _events.random.next() % 100
	var sum: int = 0
	for index: int in slots.size():
		sum += int(slots[index]["chance"])
		if roll < sum:
			return index
	return slots.size() - 1


func _level(row: Dictionary) -> int: # ChooseWildMonLevel.
	var low: int = mini(int(row["min_level"]), int(row["max_level"]))
	var high: int = maxi(int(row["min_level"]), int(row["max_level"]))
	var roll: int = _events.random.next() % (high - low + 1)
	if _engine == &"emerald" and _ability() in [HUSTLE, VITAL_SPIRIT, PRESSURE]:
		if _events.random.next() % 2 == 0:
			return high
		if roll != 0:
			roll -= 1
	return low + roll


func _allowed_by_repel(level: int) -> bool: # IsWildLevelAllowedByRepel.
	if _events.var_get(int(Gen3FieldInput.FLAGS[_engine]["repel"])) == 0:
		return true
	for mon: Dictionary in _events.party:
		if int(mon.get("hp", 0)) > 0 and not mon.get("egg", false):
			return level >= int(mon.get("level", 0))
	return false


func _keen_eye_refuses(level: int) -> bool: # IsAbilityAllowingEncounter.
	var ours: int = int(_lead().get("level", 0))
	return _ability() in [KEEN_EYE, INTIMIDATE] and ours > 5 and level <= ours - 5 and _events.random.next() % 2 == 0


func _info(method: StringName, map: Vector2i) -> Dictionary: # GetCurrentMapWildMonHeaderId, which offsets Altering Cave's row by its set.
	var variant: int = 0
	var count: int = _data.world_encounter_variant_count(method, map.x, map.y)
	if count > 1 and ALTERING_CAVE_VAR.has(_engine):
		variant = _events.var_get(int(ALTERING_CAVE_VAR[_engine]))
		variant = variant if variant < count else 0
	var out: Dictionary = _data.world_encounter(method, map.x, map.y, variant)
	var chamber: int = map.y - TANOBY.y if _engine == &"firered" and method == &"land" and map.x == TANOBY.x else -1
	if out.is_empty() or chamber < 0 or chamber >= TANOBY_LETTERS.size():
		return out
	var slots: Array = out["slots"]
	return out.merged({"slots": range(slots.size()).map(func(index: int) -> Dictionary: return (slots[index] as Dictionary).merged({"letter": LETTERS.find(TANOBY_LETTERS[chamber][index])}))}, true)


func _lead() -> Dictionary:
	return _events.party[0] if not _events.party.is_empty() else {}


func _ability() -> int: # GetMonAbility of the first slot, none for an egg.
	var lead: Dictionary = _lead()
	return 0 if lead.is_empty() or lead.get("egg", false) else Gen3Mon.ability(_data, lead)
