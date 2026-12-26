class_name Gen2WorldEncounter
extends RefCounted

## Resolves Generation 2 encounter records into the battle request shape used
## by Gen2WorldBattleAdapter. The roll order follows the source routines:
## encounter rate, roaming selection on land, slot selection, surf level
## variance, then the repel level check.

const METHOD_GRASS: StringName = &"grass"
const METHOD_SURF: StringName = &"surf"
const GEN3_SLOTS: Dictionary = {&"land": 12, &"surf": 5, &"rock_smash": 5, &"old_rod": 2, &"good_rod": 3, &"super_rod": 5, &"swarm_grass": 1}
const METHOD_OLD_ROD: StringName = &"old_rod"
const METHOD_GOOD_ROD: StringName = &"good_rod"
const METHOD_SUPER_ROD: StringName = &"super_rod"
## TreeMonEncounter's own method, which reads no rate, slot table or repel step,
## so resolve() never sees it.
const METHOD_HEADBUTT: StringName = &"headbutt"
## RockMonEncounter's own method, which reads no rate and no slot table either.
const METHOD_ROCK_SMASH: StringName = &"rock_smash"

## `FindNest` calls `.RoamMon1` and `.RoamMon2` and nothing after them, so Gold
## and Silver's third roamer has no nest.
const ROAM_NEST_MONS: int = 2

## `CheckEncounterRoamMon`'s `cp 100`, out of the 256 a `Random` byte spans.
const ROAM_CHANCE: int = 100

const SOURCE_NORMAL: StringName = &"normal"
const SOURCE_SWARM: StringName = &"swarm"
const SOURCE_ROAMING: StringName = &"roaming"
const SOURCE_FISHING: StringName = &"fishing"
const SOURCE_TREE: StringName = &"tree"
const SOURCE_ROCK: StringName = &"rock"
const SOURCE_MOD: StringName = &"mod"


static func resolve(
	record: Dictionary,
	method: StringName,
	time_of_day: int,
	random: RandomNumberGenerator = null,
	force_encounter: bool = false,
	options: Dictionary = {},
) -> Dictionary:
	if record.is_empty() or method not in [METHOD_GRASS, METHOD_SURF]:
		return {}
	var generator := random if random != null else RandomNumberGenerator.new()
	if random == null:
		generator.randomize()

	var gen1: bool = int(options.get("generation", RomRegistry.GEN2)) == RomRegistry.GEN1
	var rate: int = _rate(record, method, time_of_day, gen1)
	rate = apply_music_effect(rate, int(options.get("map_music", 0)))
	if bool(options.get("cleanse_tag", false)):
		rate >>= 1
	if rate <= 0:
		return {}
	var encounter_roll: int = -1
	if not force_encounter:
		encounter_roll = generator.randi_range(0, 255)
		if encounter_roll >= rate:
			return {}

	var roaming_roll: int = -1
	var roaming_index: int = -1
	if method == METHOD_GRASS and options.has("roaming_mons"):
		var roaming: Dictionary = _resolve_roaming(
			options.get("roaming_mons", []),
			int(options.get("map_group", -1)), int(options.get("map_number", -1)),
			generator, _roam_chance(options)
		)
		roaming_roll = int(roaming.get("roll", -1))
		roaming_index = int(roaming.get("index", -1))
		if roaming.has("species") and roaming.has("level"):
			var roaming_level: int = int(roaming["level"])
			if blocked_by_repel(roaming_level, options):
				return {}
			var roamer: Dictionary = _wild_result(
				method, SOURCE_ROAMING, -1, int(roaming["species"]), roaming_level,
				rate, encounter_roll, -1, force_encounter, roaming_roll, roaming_index
			)
			## `ld a, BATTLETYPE_ROAMING`, and the two struct fields `LoadEnemyMon`
			## branches on it for: a roamer whose HP byte is still zero rolls its
			## DVs here and keeps them, and one already fought comes back on the
			## HP that fight left it at.
			var values: Dictionary = roamer["values"]
			values["battle_type"] = Gen2Battle.BATTLETYPE_ROAMING
			if int(roaming.get("hp", 0)) > 0:
				values["hp"] = int(roaming["hp"])
				values["dvs"] = int(roaming.get("dvs", 0))
			return roamer

	var mon: Dictionary = _wild_mon(record, method, time_of_day, generator, options, gen1)
	if mon.is_empty():
		return {}
	var level: int = int(mon["level"])
	if blocked_by_repel(level, options):
		return {}
	var source: StringName = StringName(options.get("source", SOURCE_NORMAL))
	return _wild_result(
		method, source, int(mon["slot"]), int(mon["species"]), level, rate,
		encounter_roll, int(mon["level_roll"]), force_encounter, roaming_roll, roaming_index
	)


## `ChooseWildEncounter`: the drawn slot, with `.surfmon`'s variance spent.
static func _wild_mon(
	record: Dictionary, method: StringName, time_of_day: int,
	generator: RandomNumberGenerator, options: Dictionary, gen1: bool = false
) -> Dictionary:
	var slots: Array = _slots(record, method, time_of_day, gen1)
	var slot: int = _choose_slot(generator, method, gen1)
	if slot < 0 or slot >= slots.size():
		return {}
	var selected: Variant = slots[slot]
	if not selected is Dictionary:
		return {}
	var species: int = int((selected as Dictionary).get("species", 0))
	var level: int = int((selected as Dictionary).get("level", 0))
	if not valid_mon(species, level, gen1):
		return {}
	## The last test, after `ValidateTempWildMonSpecies` and on the drawn slot
	## rather than the table: a wild UNOWN is refused outright while
	## `wUnlockedUnowns` is zero, so on every save before the first Alph puzzle.
	if not species_available(species, int(options.get("unlocked_unowns", -1))):
		return {}
	var level_roll: int = -1
	## `.surfmon`'s variance is Generation 2's: a Generation 1 water slot carries
	## its own level and `TryDoWildEncounter` reads it unchanged.
	if method == METHOD_SURF and not gen1:
		level_roll = generator.randi_range(0, 255)
		level = mini(level + _surf_level_bonus(level_roll), Gen2Layout.MAX_LEVEL)
	return {"slot": slot, "species": species, "level": level, "level_roll": level_roll}


## A cartridge or mod-defined species at a legal level; both generations store dex numbers.
static func valid_mon(species: int, level: int, gen1: bool = false) -> bool:
	if level < 1 or level > Gen2Layout.MAX_LEVEL:
		return false
	var highest: int = Gen1Layout.SPECIES_COUNT if gen1 else Gen2Layout.SPECIES_COUNT
	return (species >= 1 and species <= highest) \
		or Gen2ContentOverlay.shared().defines(Gen2ContentOverlay.KIND_SPECIES, species)


## The patch field off the importer's shape, or empty: a short `slots` makes every
## roll past its end find nothing. [param generation] 0 takes either one's shape.
static func patch_error(fields: Dictionary, method: StringName, generation: int) -> String:
	if generation == RomRegistry.GEN4: # How many a map has is its own: [method Gen4EncounterTables._written] compares them.
		var slots: Variant = fields.get("slots", [])
		return "slots" if not slots is Array or not _fits(slots, Vector2i((slots as Array).size(), 0)) else ""
	if fields.has("slots") and not _slot_shapes(method, generation).any(
		func(shape: Vector2i) -> bool: return _fits(fields["slots"], shape)
	):
		return "slots"
	if fields.has("rates") and not _fits_bytes(fields["rates"], Gen2Layout.WILD_TIME_COUNT):
		return "rates"
	if fields.has("rate") and not _fits_bytes([fields["rate"]], 1):
		return "rate"
	return ""


## `_read_record`'s 3 lists of 7 on grass and 3 flat on water; 10 flat on Generation 1.
static func _slot_shapes(method: StringName, generation: int) -> Array[Vector2i]:
	var gen3 := Vector2i(GEN3_SLOTS.get(method, -1), 0)
	if generation == RomRegistry.GEN3 or method not in [METHOD_GRASS, METHOD_SURF, &"swarm_grass", &"swarm_water"]:
		return [gen3]
	var gen1 := Vector2i(Gen1Layout.WILD_SLOT_COUNT, 0)
	var gen2 := Vector2i(Gen2Layout.WILD_WATER_SLOT_COUNT, 0)
	if method in [METHOD_GRASS, &"swarm_grass"]:
		gen2 = Vector2i(Gen2Layout.WILD_TIME_COUNT, Gen2Layout.WILD_GRASS_SLOT_COUNT)
	if generation == RomRegistry.GEN1:
		return [gen1]
	if generation == RomRegistry.GEN2:
		return [gen2]
	return [gen1, gen2, gen3]


static func _fits(slots: Variant, shape: Vector2i) -> bool:
	if not slots is Array or (slots as Array).size() != shape.x:
		return false
	for entry: Variant in slots as Array:
		if shape.y > 0 and not _fits(entry, Vector2i(shape.y, 0)):
			return false
		if shape.y == 0 and not (entry is Dictionary and _slot_in_range(entry)):
			return false
	return true


## Only the floor: a mod species may be defined after its patch lands.
static func _slot_in_range(entry: Dictionary) -> bool:
	var levels: Array = [entry.get("min_level", 0), entry.get("max_level", 0)] if entry.has("min_level") else [entry.get("level", 0)]
	return int(entry.get("species", 0)) >= 1 and levels.all(func(level: Variant) -> bool: return int(level) >= 1 and int(level) <= Gen2Layout.MAX_LEVEL)


static func _fits_bytes(values: Variant, count: int) -> bool:
	if not values is Array or (values as Array).size() != count:
		return false
	for value: Variant in values as Array:
		if not (value is int or value is float) or int(value) < 0 or int(value) > 0xFF:
			return false
	return true


static func _fishing_slot(entries: Array, slot_roll: int) -> Dictionary:
	for index: int in entries.size():
		var entry: Variant = entries[index]
		if not entry is Dictionary:
			continue
		if slot_roll <= int((entry as Dictionary).get("threshold", -1)):
			return {"slot": index, "entry": (entry as Dictionary).duplicate(true)}
	return {}


## `.TimeGroups`: a row may name a time-of-day pair rather than a species.
static func _fishing_mon(entry: Dictionary, time_groups: Array, time_of_day: int) -> Dictionary:
	if not entry.has("time_group"):
		return {
			"species": int(entry.get("species", 0)),
			"level": int(entry.get("level", 0)),
			"time_group": -1,
		}
	var time_group: int = int(entry["time_group"])
	if time_group < 0 or time_group >= time_groups.size():
		return {}
	var time_entry: Variant = time_groups[time_group]
	if not time_entry is Dictionary:
		return {}
	var time_key: String = "night" if time_of_day >= Gen2WorldPalette.TIME_NIGHT else "day"
	var chosen: Variant = (time_entry as Dictionary).get(time_key, {})
	if not chosen is Dictionary:
		return {}
	return {
		"species": int((chosen as Dictionary).get("species", 0)),
		"level": int((chosen as Dictionary).get("level", 0)),
		"time_group": time_group,
	}


static func resolve_fishing(
	record: Dictionary,
	rod: StringName,
	time_of_day: int,
	time_groups: Array,
	random: RandomNumberGenerator = null,
	force_encounter: bool = false,
) -> Dictionary:
	if record.is_empty() or rod not in [METHOD_OLD_ROD, METHOD_GOOD_ROD, METHOD_SUPER_ROD]:
		return {}
	if record.has("slots"):
		return resolve_gen1_fishing(record, rod, random, force_encounter)
	var generator := random if random != null else RandomNumberGenerator.new()
	if random == null:
		generator.randomize()
	var chance: int = int(record.get("chance", 0))
	if chance <= 0:
		return {}
	var encounter_roll: int = -1
	if not force_encounter:
		encounter_roll = generator.randi_range(0, 255)
		if encounter_roll >= chance:
			return {}
	var rods: Variant = record.get("rods", [])
	var rod_index: int = _rod_index(rod)
	if not rods is Array or rod_index < 0 or rod_index >= (rods as Array).size():
		return {}
	var entries: Variant = (rods as Array)[rod_index]
	if not entries is Array or (entries as Array).is_empty():
		return {}
	var slot_roll: int = generator.randi_range(0, 255)
	var picked: Dictionary = _fishing_slot(entries as Array, slot_roll)
	if picked.is_empty():
		return {}
	var slot: int = int(picked["slot"])
	var mon: Dictionary = _fishing_mon(picked["entry"], time_groups, time_of_day)
	if mon.is_empty():
		return {}
	var time_group: int = int(mon["time_group"])
	var species: int = int(mon["species"])
	var level: int = int(mon["level"])
	if not valid_mon(species, level):
		return {}
	return {
		"kind": &"wild_encounter_requested",
		"method": rod,
		"source": SOURCE_FISHING,
		"slot": slot,
		"pokemon": species,
		"level": level,
		"rate": chance,
		"encounter_roll": encounter_roll,
		"slot_roll": slot_roll,
		"time_group": time_group,
		"forced": force_encounter,
		## `.goodtofish`'s own `ld a, BATTLETYPE_FISH`, which names the
		## battle-start line and is what `LureBallMultiplier` boosts on.
		"values": {
			"kind": &"wild", "pokemon": species, "level": level,
			"battle_type": Gen2Battle.BATTLETYPE_FISH,
		},
	}


static func _wild_result(
	method: StringName,
	source: StringName,
	slot: int,
	species: int,
	level: int,
	rate: int,
	encounter_roll: int,
	level_roll: int,
	forced: bool,
	roaming_roll: int,
	roaming_index: int,
) -> Dictionary:
	return {
		"kind": &"wild_encounter_requested",
		"method": method,
		"source": source,
		"slot": slot,
		"pokemon": species,
		"level": level,
		"rate": rate,
		"encounter_roll": encounter_roll,
		"level_roll": level_roll,
		"roaming_roll": roaming_roll,
		"roaming_index": roaming_index,
		"forced": forced,
		"values": {"kind": &"wild", "pokemon": species, "level": level},
	}


## `FindNest`: every landmark one region holds [param species] at, in table order
## and each landmark once. [param region] is the cache's name for `FindNest`'s
## `e`, [param roaming_mons] the live [method Gen2WorldState.roaming_mons].
## Neither swarm table is read, and only the Johto walk reads the roamers, and
## only `wRoamMon1` and `wRoamMon2`, so Gold and Silver's third has no nest.
static func nests(
	data: GameData, species: int, region: String, roaming_mons: Array = []
) -> Array:
	var out: Array = []
	if data == null or species < 1:
		return out
	for method: StringName in [METHOD_GRASS, &"water"]:
		for row: Dictionary in data.world_encounter_region_rows(method, region):
			if _holds_species(row, species):
				_append_nest(out, data, String(row.get("map", "")))
	if region == Gen2TownMap.region_name(Gen2TownMap.REGION_JOHTO):
		for index: int in mini(ROAM_NEST_MONS, roaming_mons.size()):
			var mon: Dictionary = roaming_mons[index]
			if int(mon.get("species", 0)) != species:
				continue
			_append_nest(out, data, "%d:%d" % [
				int(mon.get("map_group", 0)), int(mon.get("map_number", 0)),
			])
	return out


## `FindWildLocationsOfMon` with `ZeroOutDuplicatesInList` behind it: the maps
## whose grass or water table holds the species, in `WildDataPointers`' own
## order and once each. The duplicate pass writes a zero, which is PALLET_TOWN's
## id, so `DisplayWildLocations` refuses that map its icon.
static func gen1_nests(data: GameData, species: int) -> Array:
	var out: Array = []
	if data == null or species < 1:
		return out
	for map: int in Gen1Layout.map_count(data.id):
		for method: StringName in [METHOD_GRASS, &"water"]:
			if out.has(map):
				continue
			if _holds_species(data.world_encounter(method, 0, map), species):
				out.append(map)
	return out


## `.SearchMapForMon` over every slot the record carries: `NUM_GRASSMON * 3`
## walks the three times of day as one run, and water's own three follow.
static func _holds_species(row: Dictionary, species: int) -> bool:
	var slots: Variant = row.get("slots", [])
	if not slots is Array:
		return false
	for entry: Variant in slots as Array:
		if entry is Array:
			for slot: Variant in entry as Array:
				if slot is Dictionary and int((slot as Dictionary).get("species", 0)) == species:
					return true
		elif entry is Dictionary and int((entry as Dictionary).get("species", 0)) == species:
			return true
	return false


## `.AppendNest`: `GetWorldMapLocation` for the map, appended unless the list
## already holds it. The list it searches is zero-filled and `LANDMARK_SPECIAL`
## is zero, so a map with no landmark of its own is never appended.
static func _append_nest(out: Array, data: GameData, map_key: String) -> void:
	var parts: PackedStringArray = map_key.split(":")
	if parts.size() != 2:
		return
	var map: Gen2WorldMap = data.world_map(int(parts[0]), int(parts[1]))
	if map == null or map.location == Gen2WorldRadio.LANDMARK_SPECIAL:
		return
	if not out.has(map.location):
		out.append(map.location)


static func _rate(
	record: Dictionary, method: StringName, time_of_day: int, gen1: bool = false
) -> int:
	## One `def_grass_wildmons` rate byte a block, with no time of day behind it.
	if gen1 or method == METHOD_SURF:
		return int(record.get("rate", 0))
	var rates: Variant = record.get("rates", [])
	if not rates is Array or (rates as Array).is_empty():
		return 0
	var index: int = mini(2, maxi(0, time_of_day))
	return int((rates as Array)[index]) if index < (rates as Array).size() else 0


## `ApplyMusicEffectOnEncounterRate`: the two radio-shaped tracks double the rate
## and Pokemon Lullaby halves it. Both shifts are on the byte the source holds
## the rate in, so a doubled rate above 127 wraps rather than saturating.
const MUSIC_RUINS_OF_ALPH_RADIO: int = 0x4B
const MUSIC_POKEMON_LULLABY: int = 0x50
const MUSIC_POKEMON_MARCH: int = 0x51


static func apply_music_effect(rate: int, map_music: int) -> int:
	if map_music == MUSIC_POKEMON_MARCH or map_music == MUSIC_RUINS_OF_ALPH_RADIO:
		return (rate << 1) & 0xFF
	if map_music == MUSIC_POKEMON_LULLABY:
		return rate >> 1
	return rate


static func _slots(
	record: Dictionary, method: StringName, time_of_day: int, gen1: bool = false
) -> Array:
	var value: Variant = record.get("slots", [])
	if not value is Array:
		return []
	if gen1 or method == METHOD_SURF:
		return value as Array
	var index: int = mini(2, maxi(0, time_of_day))
	return (value as Array)[index] if index < (value as Array).size() and (value as Array)[index] is Array else []


static func species_available(species: int, unlocked_unowns: int = -1) -> bool:
	return species != Gen2Layout.UNOWN_SPECIES or unlocked_unowns != 0


## [method resolve]'s slots in the Bug Contest's `{species, min_level, max_level}`
## shape; a cartridge slot names one level, so its two bounds are equal.
static func active_slots(
	record: Dictionary, method: StringName, time_of_day: int, gen1: bool = false,
	unlocked_unowns: int = -1
) -> Array:
	var out: Array = []
	var slots: Array = _slots(record, method, time_of_day, gen1)
	for index: int in slots.size():
		if not slots[index] is Dictionary:
			continue
		var level: int = int((slots[index] as Dictionary).get("level", 0))
		if not gen1 and not species_available(int(slots[index].get("species", 0)), unlocked_unowns):
			continue
		out.append({
			"species": int((slots[index] as Dictionary).get("species", 0)),
			"min_level": level,
			"max_level": level,
			"chance": slot_chance(index, method, gen1),
		})
	return out


## What one slot weighs in [method _choose_slot]'s roll, in the cartridge's own
## units: a share of 100 on Generation 2, of 256 on Generation 1.
static func slot_chance(index: int, method: StringName, gen1: bool = false) -> int:
	var cumulative: Array[int] = Gen1Layout.WILD_SLOT_CHANCES if gen1 \
		else (Gen2Layout.WILD_WATER_PROBABILITIES if method == METHOD_SURF
			else Gen2Layout.WILD_GRASS_PROBABILITIES)
	if index < 0 or index >= cumulative.size():
		return 0
	var below: int = cumulative[index - 1] if index > 0 else (-1 if gen1 else 0)
	return cumulative[index] - below


static func _choose_slot(
	random: RandomNumberGenerator, method: StringName, gen1: bool = false
) -> int:
	## `.determineEncounterSlot`: one byte of the generator against
	## `WildMonEncounterSlotChances`' cumulative column, which sums to 256, so
	## there is nothing to reject and grass and water draw from one table.
	if gen1:
		var roll: int = random.randi_range(0, 255)
		for slot: int in Gen1Layout.WILD_SLOT_CHANCES.size():
			if roll <= Gen1Layout.WILD_SLOT_CHANCES[slot]:
				return slot
		return -1
	var probabilities: Array[int] = (
		Gen2Layout.WILD_WATER_PROBABILITIES if method == METHOD_SURF
		else Gen2Layout.WILD_GRASS_PROBABILITIES
	)
	for _attempt: int in 128:
		var roll: int = random.randi_range(0, 255)
		if roll >= 100:
			continue
		var one_based: int = roll + 1
		for slot: int in probabilities.size():
			if one_based <= probabilities[slot]:
				return slot
	return -1


## `CheckEncounterRoamMon`'s `cp 100`; a Callable is asked only on a grass wild.
static func _roam_chance(options: Dictionary) -> int:
	var chance: Variant = options.get("roam_chance", ROAM_CHANCE)
	return int((chance as Callable).call()) if chance is Callable else int(chance)


static func _resolve_roaming(
	mons: Variant, map_group: int, map_number: int, random: RandomNumberGenerator,
	chance: int = ROAM_CHANCE
) -> Dictionary:
	var roll: int = random.randi_range(0, 255)
	var result: Dictionary = {"roll": roll}
	if roll >= chance:
		return result
	var selected_index: int = roll & 0x03
	if selected_index == 0:
		return result
	selected_index -= 1
	if not mons is Array or selected_index >= (mons as Array).size():
		return result
	var mon: Variant = (mons as Array)[selected_index]
	if not mon is Dictionary:
		return result
	## `CheckEncounterRoamMon` compares the map bytes alone, and an emptied slot
	## carries `GROUP_N_A` in them, so the compare is what keeps it out. The
	## species test is this port's own, for a record the cache seeded blank.
	if int((mon as Dictionary).get("species", 0)) <= 0:
		return result
	if int((mon as Dictionary).get("map_group", -1)) != map_group \
		or int((mon as Dictionary).get("map_number", -1)) != map_number:
		return result
	result["index"] = selected_index
	result["species"] = int((mon as Dictionary).get("species", 0))
	result["level"] = int((mon as Dictionary).get("level", 0))
	result["hp"] = int((mon as Dictionary).get("hp", 0))
	result["dvs"] = int((mon as Dictionary).get("dvs", 0))
	return result


## `CheckRepelEffect`, and Generation 1's compare in `TryDoWildEncounter`.
static func blocked_by_repel(level: int, options: Dictionary) -> bool:
	var steps: int = int(options.get("repel_steps", 0))
	var lead_level: int = int(options.get("lead_level", -1))
	return steps > 0 and lead_level > 0 and level < lead_level


## `ItemUseOldRod`, `ItemUseGoodRod` and `ItemUseSuperRod`, which share only
## `RodResponse`. The Old Rod never rolls and always bites; the other two spend a
## `Random` on it and, on Red and Blue, re-roll the slot until it is in the list.
## An empty answer is `wRodResponse` 0; a record with no slots is response 2.
static func resolve_gen1_fishing(
	record: Dictionary,
	rod: StringName,
	random: RandomNumberGenerator = null,
	force_encounter: bool = false,
) -> Dictionary:
	var slots: Array = record.get("slots", [])
	if slots.is_empty():
		return {}
	var generator := random if random != null else RandomNumberGenerator.new()
	if random == null:
		generator.randomize()
	var rolls: Array[int] = []
	var picked: int = 0
	if rod != Gen2WorldEncounter.METHOD_OLD_ROD:
		var flat: bool = (slots[0] as Dictionary).has("threshold")
		picked = _gen1_rod_slot(slots, generator, rolls, flat, force_encounter)
		if picked < 0:
			return {}
	var slot: Dictionary = slots[picked]
	var species: int = int(slot.get("species", 0))
	var level: int = int(slot.get("level", 0))
	if not valid_mon(species, level, true):
		return {}
	return {
		"kind": &"wild_encounter_requested",
		"method": rod,
		"source": SOURCE_FISHING,
		"slot": picked,
		"pokemon": species,
		"level": level,
		"rate": 0,
		"encounter_roll": -1,
		"slot_roll": rolls[0] if not rolls.is_empty() else -1,
		"rolls": rolls,
		"time_group": 0,
		"forced": force_encounter,
		"values": {
			"kind": &"wild", "pokemon": species, "level": level,
			"battle_type": Gen2Battle.BATTLETYPE_FISH,
		},
	}


## Which slot bites, or -1. [param flat] is Yellow's Super Rod, whose
## `GenerateRandomFishingEncounter` walks four thresholds with one roll and whose
## bite is the caller's own `Random / and $1`.
static func _gen1_rod_slot(
	slots: Array, generator: RandomNumberGenerator, rolls: Array[int],
	flat: bool, force_encounter: bool
) -> int:
	if flat:
		var roll: int = generator.randi_range(0, 255)
		rolls.append(roll)
		var index: int = slots.size() - 1
		for slot: int in slots.size():
			if roll <= int((slots[slot] as Dictionary).get("threshold", 0xFF)):
				index = slot
				break
		var bite: int = generator.randi_range(0, 255)
		rolls.append(bite)
		return index if force_encounter or bite % 2 == 1 else -1
	## `.RandomLoop`: `srl a` drops bit 0 into carry and a set carry answers
	## nothing. The two bits left name the slot, and a value at or above the list
	## re-rolls the whole byte.
	for _attempt: int in GEN1_ROD_ROLL_LIMIT:
		var roll: int = generator.randi_range(0, 255)
		rolls.append(roll)
		if roll % 2 == 1:
			if not force_encounter:
				return -1
			continue
		var index: int = (roll >> 1) & 0x03
		if index < slots.size():
			return index
	return -1


## `.RandomLoop` has no bound of its own; this is the port's, and a run reaching
## it answers no nibble rather than spinning.
const GEN1_ROD_ROLL_LIMIT: int = 64


static func _rod_index(rod: StringName) -> int:
	match rod:
		METHOD_OLD_ROD:
			return 0
		METHOD_GOOD_ROD:
			return 1
		METHOD_SUPER_ROD:
			return 2
	return -1


static func _surf_level_bonus(roll: int) -> int:
	for bonus: int in Gen2Layout.WILD_SURF_LEVEL_THRESHOLDS.size():
		if roll < Gen2Layout.WILD_SURF_LEVEL_THRESHOLDS[bonus]:
			return bonus
	return Gen2Layout.WILD_SURF_LEVEL_THRESHOLDS.size()
