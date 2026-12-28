class_name Gen5EncounterTables
extends NdsEncounterTables
## A zone's member of `enc_data` as [method GameData.world_encounter] tells it, whose variants are the seasons, and as mods leave it for the field.

const KINDS: Dictionary[StringName, Gen5Wild.Kind] = {
	&"grass": Gen5Wild.Kind.GRASS, &"dark_grass": Gen5Wild.Kind.DARK, &"rustling_grass": Gen5Wild.Kind.SHAKING, &"surf": Gen5Wild.Kind.SURF,
	&"rippling_water": Gen5Wild.Kind.SURF_RARE, &"super_rod": Gen5Wild.Kind.FISHING, &"rippling_rod": Gen5Wild.Kind.FISHING_RARE,
}
const SWARM: StringName = &"swarm_grass"
const SWARM_ROW: int = 8
const SEASONS: int = 4
const SPECIES: int = 0x7FF
const FORM: int = 11


static func table(data: GameData, zone: int, season: int) -> PackedByteArray: ## Empty when nobody lives there.
	var bytes: PackedByteArray = _own(data, zone, season)
	var variant: int = season if variants(data, zone) > 1 else 0
	return bytes if bytes.is_empty() else with_patches(data, zone * SEASONS + variant, bytes, _written.bind(data, zone, variant))


static func _own(data: GameData, zone: int, season: int) -> PackedByteArray:
	return Gen5Wild.table(data.gen4_files(), int(data.world_map_header(0, zone).get("encounters", -1)), season)


static func variants(data: GameData, zone: int) -> int: ## How many seasons it tells apart.
	var number: int = int(data.world_map_header(0, zone).get("encounters", -1))
	return 0 if number < 0 else SEASONS if data.gen4_files().member(&"enc_data", number).size() >= Gen5Wild.SIZE * SEASONS else 1


static func row(data: GameData, method: StringName, zone: int, variant: int = 0) -> Dictionary: ## The cartridge's own `{rate, slots}`.
	if method == SWARM:
		return _swarm(data, zone) if variant == 0 else {}
	return _read(_own(data, zone, variant), method) if variant < variants(data, zone) else {}


static func sites(data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for zone: int in data.map_count():
		for variant: int in variants(data, zone):
			var bytes: PackedByteArray = _own(data, zone, variant)
			for method: StringName in KINDS:
				if not _read(bytes, method).is_empty():
					out.append({"method": method, "group": 0, "number": zone, "variant": variant})
		if not _swarm(data, zone).is_empty():
			out.append({"method": SWARM, "group": 0, "number": zone, "variant": 0})
	return out


static func _swarm(data: GameData, zone: int) -> Dictionary:
	var rows: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"swarms")
	for at: int in range(0, rows.size(), SWARM_ROW):
		if rows.decode_u16(at) == zone:
			return {"rate": Gen5Wild.SWARM_CHANCE, "slots": [_slot(rows.decode_u16(at + 2), rows[at + 4], Vector2i(rows[at + 5], rows[at + 6]), 0, 100)]}
	return {}


static func _slot(species: int, form: int, levels: Vector2i, slot: int, odds: int) -> Dictionary:
	var out: Dictionary = {"slot": slot, "min_level": levels.x, "max_level": levels.y, "species": species, "chance": odds}
	return out if form == 0 else out.merged({"form": form})


static func _places(method: StringName) -> Array[Dictionary]: ## Where each slot is, as `{at, low, high, chance}`.
	var kind: Gen5Wild.Kind = KINDS[method]
	var out: Array[Dictionary] = []
	var odds: Array = Gen5Wild.odds_of(kind)
	for slot: int in odds.size():
		var at: int = Gen5Wild.SLOTS_AT + (Gen5Wild.FIRST_SLOTS[kind] + slot) * Gen5Wild.ROW
		out.append({"at": at, "low": at + 2, "high": at + 3, "chance": odds[slot]})
	return out


static func _read(bytes: PackedByteArray, method: StringName) -> Dictionary:
	if bytes.is_empty() or not KINDS.has(method) or bytes[KINDS[method]] == 0:
		return {}
	var slots: Array = []
	for place: Dictionary in _places(method):
		var who: int = bytes.decode_u16(place["at"])
		if who & SPECIES != 0:
			slots.append(_slot(who & SPECIES, who >> FORM, Vector2i(bytes[place["low"]], bytes[place["high"]]), slots.size(), place["chance"]))
	return {"rate": bytes[KINDS[method]], "slots": slots} if not slots.is_empty() else {}


static func slots(bytes: PackedByteArray, kind: Gen5Wild.Kind) -> Array: ## Those of a zone's table as the field has it.
	return _read(bytes, KINDS.find_key(kind)).get("slots", [])


static func _written(bytes: PackedByteArray, data: GameData, zone: int, variant: int) -> PackedByteArray:
	for method: StringName in KINDS:
		var own: Dictionary = _read(bytes, method)
		var now: Dictionary = changed(data, method, zone, own, variant)
		var places: Array[Dictionary] = _places(method).filter(func(place: Dictionary) -> bool: return bytes.decode_u16(place["at"]) & SPECIES != 0)
		for index: int in places.size() if not now.is_empty() else 0:
			var slot: Dictionary = now["slots"][index]
			var was: Dictionary = own["slots"][index]
			var form: int = int(slot.get("form", was.get("form", 0) if int(slot["species"]) == int(was["species"]) else 0))
			bytes.encode_u16(places[index]["at"], int(slot["species"]) & SPECIES | form << FORM)
			write_levels(bytes, places[index], slot, was)
		if not now.is_empty():
			bytes[KINDS[method]] = clampi(int(now["rate"]), 0, 100)
	return bytes
