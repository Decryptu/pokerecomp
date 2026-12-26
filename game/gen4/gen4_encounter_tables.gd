class_name Gen4EncounterTables
extends RefCounted

## A map's member of `enc_data` told as [method GameData.world_encounter] tells every generation's, and the same member
## with what [method Gen2ModHost.patch_encounter] changed in it, which is what the field draws from.

const ARCHIVE: StringName = &"enc_data"
const KINDS: Dictionary[StringName, int] = {
	&"grass": Gen4FieldWild.Kind.GRASS, &"surf": Gen4FieldWild.Kind.WATER, &"rock_smash": Gen4FieldWild.Kind.ROCK, &"old_rod": Gen4FieldWild.Kind.OLD_ROD,
	&"good_rod": Gen4FieldWild.Kind.GOOD_ROD, &"super_rod": Gen4FieldWild.Kind.SUPER_ROD,
}
const NOWHERE: int = -1

static var _patched: Dictionary[int, PackedByteArray] = {} ## By map, of the cartridge and the overlay's revision below.
static var _patched_for: Array = []


static func number_of(data: GameData, map: int) -> int: ## The map's member, or -1.
	var number: int = int(data.world_map_header(0, map).get("encounters", NOWHERE))
	return NOWHERE if number == (Gen4FieldGoldWild.GOLD_NO_TABLE if _is_gold(data) else Gen4FieldWild.NO_TABLE) else number


static func table(data: GameData, map: int) -> PackedByteArray: ## Empty when nobody lives there.
	var number: int = number_of(data, map)
	if number < 0:
		return PackedByteArray()
	var bytes: PackedByteArray = data.gen4_files().member(ARCHIVE, number)
	var overlay: Gen2ContentOverlay = Gen2ContentOverlay.shared()
	if not overlay.patches(Gen2ContentOverlay.KIND_ENCOUNTER):
		return bytes
	var stamp: Array = [data.get_instance_id(), overlay.revision]
	if stamp != _patched_for:
		_patched_for = stamp
		_patched.clear()
	if not _patched.has(map):
		_patched[map] = _written(data, map, bytes.duplicate())
	return _patched[map]


static func row(data: GameData, method: StringName, map: int) -> Dictionary: ## The cartridge's own `{rate, slots}`; a slot that waits for an hour or a sound says so in `when`.
	var number: int = number_of(data, map)
	return _read(data.gen4_files().member(ARCHIVE, number), method, _is_gold(data)) if number >= 0 else {}


static func sites(data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for map: int in data.map_count():
		for method: StringName in Gen2ContentOverlay.ENCOUNTER_METHODS if number_of(data, map) >= 0 else []:
			if not row(data, method, map).is_empty():
				out.append({"method": method, "group": 0, "number": map, "variant": 0})
	return out


static func trees(data: GameData, map: int) -> Dictionary: ## HeartGold's own lists for [method GameData.treemon_set]; empty where nobody sits in a tree.
	var bytes: PackedByteArray = data.gen4_files().member(&"headbutt", map) if _is_gold(data) and map >= 0 and map < data.gen4_files().count(&"headbutt") else PackedByteArray()
	var out: Dictionary = {}
	for tree: String in Gen4FieldGoldWild.TREE_LISTS if bytes.size() >= Gen4FieldGoldWild.TREE_SQUARES else {}:
		var rows: Array = []
		for slot: int in Gen4FieldGoldWild.TREE_ODDS.size():
			var at: int = int(Gen4FieldGoldWild.TREE_LISTS[tree]) + slot * 4
			rows.append({"species": bytes.decode_u16(at), "min_level": bytes[at + 2], "max_level": bytes[at + 3], "percent": _chance(Gen4FieldGoldWild.TREE_ODDS, slot)})
		out[tree] = rows
	return out


static func contest(data: GameData) -> Array: ## Each set of the Bug-Catching Contest after the last, `score` being what a catch is worth.
	var table: PackedByteArray = data.gen4_files().member(&"mushi_encount.bin") if _is_gold(data) else PackedByteArray()
	var out: Array = []
	for at: int in range(0, table.size(), Gen4FieldBugContest.ROW):
		var over: int = 100 if out.size() % Gen4FieldBugContest.WILD == 0 else table[at - Gen4FieldBugContest.ROW + 4]
		out.append({"species": table.decode_u16(at), "min_level": table[at + 2], "max_level": table[at + 3], "percent": over - table[at + 4], "score": table[at + 5]})
	return out


static func _is_gold(data: GameData) -> bool:
	return Gen4Layout.family(data.id) == &"heartgold"


static func _read(bytes: PackedByteArray, method: StringName, gold: bool) -> Dictionary:
	var rate: int = _rate(bytes, method, gold)
	var slots: Array = []
	for place: Dictionary in _places(method, gold) if rate > 0 else []:
		var species: int = _number(bytes, place["at"], gold)
		if species == 0:
			continue
		var out: Dictionary = {"slot": slots.size(), "min_level": bytes[place["low"]], "max_level": bytes[place["high"]], "species": species, "chance": int(place["chance"])}
		if place.has("when"):
			out["when"] = place["when"]
		slots.append(out)
	return {"rate": rate, "slots": slots} if not slots.is_empty() else {}


static func _rate(bytes: PackedByteArray, method: StringName, gold: bool) -> int: ## Of a swarm, that of the place it comes to.
	var at: int = _rate_at({&"swarm_grass": &"grass", &"swarm_water": &"surf"}.get(method, method), gold)
	return 0 if at < 0 or bytes.is_empty() else bytes[at] if gold else bytes.decode_u32(at)


static func _rate_at(method: StringName, gold: bool) -> int:
	if not KINDS.has(method):
		return NOWHERE
	return Gen4FieldGoldWild.RATES[KINDS[method]] if gold else 0 if method == &"grass" else Gen4FieldWild.WATER_TABLES.get(KINDS[method], NOWHERE)


static func _number(bytes: PackedByteArray, at: int, gold: bool) -> int:
	return bytes.decode_u16(at) if gold else bytes.decode_u32(at)


static func _places(method: StringName, gold: bool) -> Array[Dictionary]: ## Where each slot's species and levels are, as `{at, low, high, chance, when}`.
	if method in [&"grass", &"swarm_grass"]:
		return _gold_grass(method) if gold else _grass(method)
	return _gold_water(method) if gold else _water(method)


static func _place(at: int, low: int, high: int, chance: int, when: StringName = &"") -> Dictionary:
	var out: Dictionary = {"at": at, "low": low, "high": high, "chance": chance}
	return out if when == &"" else out.merged({"when": when})


static func _chance(odds: Array, slot: int) -> int:
	return int(odds[slot]) - (int(odds[slot - 1]) if slot > 0 else 0)


static func _grass(method: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var odds: Array[int] = Gen4FieldWild.GRASS_ODDS
	var level := func(slot: int) -> int: return 4 + slot * 8
	if method == &"swarm_grass":
		for index: int in 2:
			out.append(_place(Gen4FieldWild.SWARM + index * 4, level.call(index), level.call(index), _chance(odds, index)))
		return out
	for slot: int in odds.size():
		out.append(_place(8 + slot * 8, level.call(slot), level.call(slot), _chance(odds, slot)))
	var extras: Array = [[Gen4FieldWild.DAY, [2, 3], &"day"], [Gen4FieldWild.NIGHT, [2, 3], &"night"], [Gen4FieldWild.RADAR, Gen4FieldWild.RADAR_SLOTS, &"radar"]]
	for game: StringName in Gen4FieldWild.LOWER_SLOT:
		extras.append([Gen4FieldWild.LOWER_SLOT[game], Gen4FieldWild.LOWER_SLOTS, game])
	for extra: Array in extras:
		for index: int in (extra[1] as Array).size():
			var slot: int = extra[1][index]
			out.append(_place(int(extra[0]) + index * 4, level.call(slot), level.call(slot), _chance(odds, slot), extra[2]))
	return out


static func _water(method: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var from: int = Gen4FieldWild.WATER_TABLES.get(KINDS.get(method, NOWHERE), NOWHERE)
	var odds: Array[int] = Gen4FieldWild.GOOD_ROD_ODDS if method in [&"good_rod", &"super_rod"] else Gen4FieldWild.WATER_ODDS
	for slot: int in odds.size() if from >= 0 else 0:
		out.append(_place(from + 8 + slot * 8, from + 5 + slot * 8, from + 4 + slot * 8, _chance(odds, slot)))
	return out


static func _gold_grass(method: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var odds: Array[int] = Gen4FieldGoldWild.GRASS_ODDS
	if method == &"swarm_grass":
		return [_place(Gen4FieldGoldWild.LAND_SWARM, Gen4FieldGoldWild.LEVELS, Gen4FieldGoldWild.LEVELS, odds[1])]
	var hours: Array = [[0, &"morning"], [1, &"day"], [3, &"night"]]
	for hour: Array in hours:
		for slot: int in odds.size():
			out.append(_place(Gen4FieldGoldWild.HOURS[hour[0]] + slot * 2, Gen4FieldGoldWild.LEVELS + slot, Gen4FieldGoldWild.LEVELS + slot, _chance(odds, slot), hour[1]))
	for sound: StringName in Gen4FieldGoldWild.RADIO:
		for index: int in 2:
			var slot: int = Gen4FieldGoldWild.RADIO_SLOT + index * 2
			out.append(_place(Gen4FieldGoldWild.RADIO[sound] + index * 2, Gen4FieldGoldWild.LEVELS + slot, Gen4FieldGoldWild.LEVELS + slot, _chance(odds, slot) + _chance(odds, slot + 1), sound))
	return out


static func _gold_water(method: StringName) -> Array[Dictionary]: ## A night's fish are one species for two rods, told with the first; the rods' swarm is told beside the water's.
	var out: Array[Dictionary] = []
	var surf: int = Gen4FieldGoldWild.ROWS[Gen4FieldWild.Kind.WATER][0]
	if method == &"swarm_water":
		var rod: int = Gen4FieldGoldWild.ROWS[Gen4FieldWild.Kind.SUPER_ROD][0]
		return [_place(Gen4FieldGoldWild.WATER_SWARM, surf, surf + 1, 60), _place(Gen4FieldGoldWild.FISH_SWARM, rod, rod + 1, 100, &"fishing")]
	if not KINDS.has(method):
		return out
	var from: int = Gen4FieldGoldWild.ROWS[KINDS[method]][0]
	var odds: Array = Gen4FieldGoldWild.ROWS[KINDS[method]][1]
	for slot: int in odds.size():
		out.append(_place(from + slot * 4 + 2, from + slot * 4, from + slot * 4 + 1, _chance(odds, slot)))
	if method == &"good_rod":
		var at: int = from + Gen4FieldGoldWild.NIGHT_SLOTS[Gen4FieldWild.Kind.GOOD_ROD] * 4
		out.append(_place(Gen4FieldGoldWild.NIGHT_FISH, at, at + 1, _chance(odds, Gen4FieldGoldWild.NIGHT_SLOTS[Gen4FieldWild.Kind.GOOD_ROD]), &"night"))
	return out


static func _written(data: GameData, map: int, bytes: PackedByteArray) -> PackedByteArray: ## A patch with another number of slots than the cartridge's is left out.
	var gold: bool = _is_gold(data)
	var source: PackedByteArray = bytes.duplicate()
	for method: StringName in Gen2ContentOverlay.ENCOUNTER_METHODS:
		var own: Dictionary = _read(source, method, gold)
		var now: Dictionary = data.world_encounter(method, 0, map)
		if own.is_empty() or now == own or (now["slots"] as Array).size() != (own["slots"] as Array).size():
			continue
		var places: Array[Dictionary] = _places(method, gold).filter(func(place: Dictionary) -> bool: return _number(source, place["at"], gold) != 0)
		for index: int in places.size():
			_write_slot(bytes, places[index], now["slots"][index], own["slots"][index], gold)
		if KINDS.has(method):
			bytes[_rate_at(method, gold)] = clampi(int(now["rate"]), 0, 0xFF)
	return bytes


static func _write_slot(bytes: PackedByteArray, place: Dictionary, slot: Dictionary, own: Dictionary, gold: bool) -> void: ## Slots share levels, so that only one that changed is written.
	if gold:
		bytes.encode_u16(place["at"], int(slot["species"]))
	else:
		bytes.encode_u32(place["at"], int(slot["species"]))
	for key: String in ["min_level", "max_level"]:
		if int(slot.get(key, own[key])) != int(own[key]):
			bytes[place["low" if key == "min_level" else "high"]] = int(slot[key])
