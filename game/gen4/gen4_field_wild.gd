class_name Gen4FieldWild
extends RefCounted
## Which wild Pokémon a map's table gives (`wild_encounters.c`), and how whoever leads the party changes that.
## HeartGold reads tables of its own: [Gen4FieldGoldWild].

enum Kind { GRASS, WATER, OLD_ROD, GOOD_ROD, SUPER_ROD, ROCK, TREE, CONTEST }
enum Ability { STENCH = 1, SAND_VEIL = 8, STATIC = 9, COMPOUND_EYES = 14, SUCTION_CUPS = 21, INTIMIDATE = 22, SYNCHRONIZE = 28, ILLUMINATE = 35, MAGNET_PULL = 42,
	PRESSURE = 46, KEEN_EYE = 51, HUSTLE = 55, CUTE_CHARM = 56, STICKY_HOLD = 60, ARENA_TRAP = 71, VITAL_SPIRIT = 72, WHITE_SMOKE = 73, SNOW_CLOAK = 81, QUICK_FEET = 95,
	NO_GUARD = 99 }

const NO_TABLE: int = 0xFFFF
const GRASS_ODDS: Array[int] = [20, 40, 50, 60, 70, 80, 85, 90, 94, 98, 99, 100] ## What a draw stays below.
const WATER_ODDS: Array[int] = [60, 90, 95, 99, 100]
const GOOD_ROD_ODDS: Array[int] = [40, 80, 95, 99, 100]
const WATER_TABLES: Dictionary[int, int] = {Kind.WATER: 0xCC, Kind.OLD_ROD: 0x124, Kind.GOOD_ROD: 0x150, Kind.SUPER_ROD: 0x17C} ## Where each begins in a member.
const SWARM: int = 0x64
const DAY: int = 0x6C
const NIGHT: int = 0x74
const RADAR: int = 0x7C
const FORMS: int = 0x8C
const LETTERS: int = 0xA0
const LOWER_SLOT: Dictionary[StringName, int] = { ## By the Game Boy Advance game in the DS's other slot, which `extra.gba` names.
	RomRegistry.RUBY: 0xA4, RomRegistry.SAPPHIRE: 0xAC, RomRegistry.EMERALD: 0xB4, RomRegistry.FIRERED: 0xBC, RomRegistry.LEAFGREEN: 0xC4,
}
const LOWER_SLOTS: Array[int] = [8, 9]
const RADAR_SLOTS: Array[int] = [4, 5, 10, 11]
const TROPHY_GARDEN: int = 287
const MARSH: Array[int] = [504, 509]
const STEEL: int = 8
const ELECTRIC: int = 13
const UNOWN: int = 201
const SHELLOS: int = 422
const GASTRODON: int = 423
const FEEBAS_MAP: int = 219 ## Mt. Coronet B1F.
const FEEBAS_LEVELS: Vector2i = Vector2i(10, 20)
const LETTER_FORMS: Array[Array] = [ ## By the table's number: the letters of the Solaceon Ruins' rooms.
	[0, 1, 2, 6, 7, 9, 10, 11, 12, 14, 15, 16, 18, 19, 20, 21, 22, 23, 24, 25], [5], [17], [8], [13], [4], [3], [26, 27],
]

const METHODS: Dictionary[int, StringName] = { ## [constant Gen2ContentOverlay.ENCOUNTER_METHODS]' names, and those of what has no table there.
	Kind.GRASS: &"grass", Kind.WATER: &"surf", Kind.OLD_ROD: &"old_rod", Kind.GOOD_ROD: &"good_rod", Kind.SUPER_ROD: &"super_rod", Kind.ROCK: &"rock_smash",
	Kind.TREE: &"headbutt", Kind.CONTEST: &"contest",
}

var method: StringName = &"" ## How the last one was met, by [constant METHODS].
var tag: StringName = &"" ## Of the mod that put the last one in the table's place.
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func table(map: int = -1) -> PackedByteArray: ## The map's own, empty when nobody lives there.
	return Gen4EncounterTables.table(_field.data, _field.map if map < 0 else map)


func lead() -> Dictionary:
	return _field.state.party[0] if not _field.state.party.is_empty() else {}


func ability() -> int: ## Of whoever leads; an egg has none.
	var first: Dictionary = lead()
	return 0 if first.is_empty() or first.egg else int(first.ability)


func rate(kind: int) -> int:
	var bytes: PackedByteArray = table()
	return 0 if bytes.is_empty() else bytes.decode_u32(WATER_TABLES.get(kind, 0))


## Somebody of the table, a Pokémon's record, or `{}` when nobody shows up. With [param held_back] a repel or a
## frightening ability may keep it away.
func draw(kind: int, held_back: bool = true) -> Dictionary:
	if table().is_empty():
		return {}
	method = METHODS[kind]
	var row: Vector2i = _on_land(land_rows()) if kind == Kind.GRASS else _in_water(kind)
	return _replaced(made(row, held_back), held_back)


func _replaced(mon: Dictionary, held_back: bool) -> Dictionary: ## [method Gen2ModHost.substitute_wild]; its roll is drawn for a provider alone.
	if mon.is_empty() or not Gen2ModHost.has_wild_substitutes():
		return mon
	var answer: Dictionary = Gen2ModHost.substitute_wild({"method": method, "source": Gen2WorldEncounter.SOURCE_SWARM if swarming() else Gen2WorldEncounter.SOURCE_NORMAL, "map_group": 0,
		"map_number": _field.map, "species": int(mon.species), "level": int(mon.level), "generation": RomRegistry.GEN4, "roll": _field.state.random.next() & 0xFF})
	if answer.is_empty():
		return mon
	var named: Dictionary = Gen2WorldBattleAdapter.mod_wild(_field.data, answer)
	if named.has("refused"):
		Gen2ModHost.instance().refuse(answer["id"], named["refused"], str(answer))
		return mon
	var values: Dictionary = named["values"]
	if held_back and repelled(int(values["level"])):
		return {}
	var out: Dictionary = create(int(answer["species"]), int(values["level"]), {"personality": values["personality"], "ivs": values["ivs"]} if values.has("personality") else {})
	out.hp = mini(int(values.get("hp", out.hp)), int(out.hp))
	out.status = int(values.get("status", out.status))
	tag = StringName(answer.get("tag", answer["id"]))
	return out


func made(row: Vector2i, held_back: bool) -> Dictionary: ## From a species and a level.
	if row.x == 0 or held_back and (scared(row.y) or repelled(row.y)):
		return {}
	return create(row.x, row.y)


func scared(level: int) -> bool: ## Keen Eye and Intimidate.
	var first: Dictionary = lead()
	if ability() not in [Ability.KEEN_EYE, Ability.INTIMIDATE] or int(first.level) <= 5:
		return false
	return level <= int(first.level) - 5 and _field.below(2) == 0


func repelled(level: int) -> bool: ## `WildEncounters_ApplyRepel`
	if int(_field.memory.get("repel", 0)) == 0:
		return false
	for mon: Dictionary in _field.state.party:
		if int(mon.hp) > 0 and not mon.egg:
			return int(mon.level) > level
	return false


func swarm_species() -> int:
	var bytes: PackedByteArray = table(swarm_map())
	return bytes.decode_u32(SWARM) if not bytes.is_empty() else 0


func sighted(map: int) -> int: ## `GreatMarshBinoculars_GetMonSpecies`
	var rows: Array[Vector2i] = land_rows(map)
	return rows[_field.below(rows.size())].x


func land_rows(map: int = _field.map) -> Array[Vector2i]: ## Species and level by slot, as the hour, the day and the place have it.
	var bytes: PackedByteArray = table(map)
	var out: Array[Vector2i] = []
	for slot: int in GRASS_ODDS.size():
		out.append(Vector2i(bytes.decode_u32(8 + slot * 8), bytes.decode_s8(4 + slot * 8)))
	var hours: int = NIGHT if _field.clock.night() else DAY
	if _field.clock.part() != Gen4FieldClock.Part.MORNING:
		_replace(out, [2, 3], bytes, hours)
	if swarming() and map == _field.map:
		_replace(out, [0, 1], bytes, SWARM)
	if map == TROPHY_GARDEN and _field.national_dex():
		var guests: Array[int] = garden_guests()
		for index: int in guests.size():
			out[6 + index].x = guests[index]
	var below: StringName = StringName(str(_field.state.extra.get("gba", "")))
	if LOWER_SLOT.has(below) and _field.national_dex():
		_replace(out, LOWER_SLOTS, bytes, LOWER_SLOT[below])
	if map >= MARSH[0] and map <= MARSH[1] and (map != _field.map or _field.state.flag(Gen4FieldFlags.SAFARI)):
		var guest: int = marsh_guest(map - MARSH[0])
		out[6].x = guest
		out[7].x = guest
	return out


static func _replace(rows: Array[Vector2i], slots: Array[int], bytes: PackedByteArray, at: int) -> void:
	for index: int in slots.size():
		rows[slots[index]].x = bytes.decode_u32(at + index * 4)


func swarm_map() -> int: ## `SwarmMapIdForDay`, by the day's number.
	var maps: PackedByteArray = _field.files.member(&"table/swarm_maps")
	return maps.decode_u32(_field.clock.daily_number() % (maps.size() / 4) * 4) # Diamond and Pearl have more of them than Platinum.


func swarming() -> bool:
	return _field.memory.get("swarms", false) and swarm_map() == _field.map


func garden_guests() -> Array[int]: ## `trophy_garden_daily_encounters.c`: the two last that were spoken of.
	var out: Array[int] = []
	var list: PackedByteArray = _field.files.member(&"encdata_ex", 8)
	for index: Variant in _field.memory.get("garden", []):
		if int(index) != NO_TABLE:
			out.append(list.decode_u32(int(index) * 4))
	return out


func marsh_guest(area: int) -> int: ## `GreatMarsh_...`: a bit field of the day's number for each of the six.
	var list: PackedByteArray = _field.files.member(&"encdata_ex", 9 if _field.national_dex() else 10)
	return list.decode_u32((_field.clock.daily_number() >> area * 5 & 0x1F) * 4)


func radar_rows(rows: Array[Vector2i]) -> Array[Vector2i]:
	_replace(rows, RADAR_SLOTS, table(), RADAR)
	return rows


func _on_land(rows: Array[Vector2i]) -> Vector2i:
	var slot: int = drawn_to(rows)
	if slot < 0:
		slot = slot_of(GRASS_ODDS)
	return rows[strongest(rows, slot)]


func drawn_to(rows: Array[Vector2i]) -> int: ## Magnet Pull and Static: one time in two a slot of their type, or -1.
	var wanted: int = {Ability.MAGNET_PULL: STEEL, Ability.STATIC: ELECTRIC}.get(ability(), -1)
	if wanted < 0 or _field.below(2) != 0:
		return -1
	var fitting: Array[int] = []
	for slot: int in rows.size():
		if rows[slot].x != 0 and _is_of(rows[slot].x, wanted):
			fitting.append(slot)
	if fitting.is_empty() or fitting.size() == rows.size():
		return -1
	return fitting[_field.state.random.next() % fitting.size()]


func _is_of(species: int, type: int) -> bool:
	return _field.data.species(species).types.any(func(own: Variant) -> bool: return int(own) == type)


func slot_of(odds: Array[int]) -> int:
	var roll: int = _field.below(100)
	return odds.find_custom(func(limit: int) -> bool: return roll < limit)


func excited() -> bool: ## Hustle, Vital Spirit and Pressure: one time in two only the strongest.
	return ability() in [Ability.HUSTLE, Ability.VITAL_SPIRIT, Ability.PRESSURE] and _field.below(2) != 0


func strongest(rows: Array[Vector2i], slot: int) -> int:
	if not excited():
		return slot
	for index: int in rows.size():
		if rows[index].x == rows[slot].x and rows[index].y > rows[slot].y:
			slot = index
	return slot


func water_rows(kind: int) -> Array[Vector3i]: ## Species, lowest and highest level.
	var bytes: PackedByteArray = table()
	var out: Array[Vector3i] = []
	for slot: int in WATER_ODDS.size():
		var at: int = WATER_TABLES[kind] + 4 + slot * 8
		out.append(Vector3i(bytes.decode_u32(at + 4), bytes.decode_s8(at + 1), bytes.decode_s8(at)))
	return out


func _in_water(kind: int) -> Vector2i: ## Magnet Pull's choice is lost here, as on the cartridge.
	var rows: Array[Vector3i] = water_rows(kind)
	var plain: Array[Vector2i] = []
	for row: Vector3i in rows:
		plain.append(Vector2i(row.x, row.y))
	var slot: int = drawn_to(plain)
	if slot < 0 or ability() == Ability.MAGNET_PULL:
		slot = slot_of(GOOD_ROD_ODDS if kind >= Kind.GOOD_ROD else WATER_ODDS)
	return level_between(rows[slot])


func level_between(row: Vector3i) -> Vector2i:
	var low: int = mini(row.y, row.z)
	var high: int = maxi(row.y, row.z)
	var level: int = low + _field.state.random.next() % (high - low + 1)
	return Vector2i(row.x, high if excited() else level)


func create(species: int, level: int, options: Dictionary = {}) -> Dictionary: ## `CreateWildMon`
	var state: Gen4State = _field.state
	var more: Dictionary = {"ot_id": state.trainer_id, "personality": personality_of(species), "form": form_of(species)}
	more.merge(options, true)
	tag = &""
	var mon: Dictionary = Gen4Mon.create(_field.data, species, level, state.random, more)
	if not options.has("personality"):
		mon = _roll_again(mon, more)
	Gen4Mon.give_held_item(_field.data, mon, ability() == Ability.COMPOUND_EYES, state.random)
	return mon


func _roll_again(mon: Dictionary, options: Dictionary) -> Dictionary: ## The rolls a mod gives past the cartridge's one: the first shiny is kept.
	var rolls: int = Gen2ModHost.shiny_roll_count({"species": int(mon.species), "level": int(mon.level), "method": method, "map_group": 0, "map_number": _field.map})
	for extra: int in rolls - 1:
		if Gen4Mon.is_shiny(mon):
			break
		options.personality = personality_of(int(mon.species))
		mon = Gen4Mon.create(_field.data, int(mon.species), int(mon.level), _field.state.random, options)
	return mon


func personality_of(species: int) -> int:
	var gender: int = -1
	if ability() == Ability.CUTE_CHARM and _field.below(3) > 0:
		gender = {Gen4Mon.GENDER_MALE: Gen4Mon.GENDER_FEMALE, Gen4Mon.GENDER_FEMALE: Gen4Mon.GENDER_MALE}.get(Gen4Mon.gender(_field.data, lead()), -1)
	if gender >= 0 and int(_field.data.species(species).gender_ratio) not in [0, 254, 255]:
		return Gen4Mon.personality_with(_field.data, species, gender, _field.below(Gen4Mon.NATURES))
	var nature: int = Gen4Mon.nature(lead()) if ability() == Ability.SYNCHRONIZE and _field.below(2) == 0 else _field.below(Gen4Mon.NATURES)
	var out: int = Gen4Mon.random_long(_field.state.random)
	while out % Gen4Mon.NATURES != nature:
		out = Gen4Mon.random_long(_field.state.random)
	return out


func letters() -> Array[int]: ## Of the Unown that live here.
	var bytes: PackedByteArray = table()
	var out: Array[int] = []
	out.assign(LETTER_FORMS[clampi(bytes.decode_u32(LETTERS) - 1, 0, LETTER_FORMS.size() - 1)] if not bytes.is_empty() else [])
	return out


func form_of(species: int) -> int:
	var bytes: PackedByteArray = table()
	if species == UNOWN and not bytes.is_empty():
		var here: Array[int] = letters()
		return here[_field.state.random.next() % here.size()]
	if species in [SHELLOS, GASTRODON] and not bytes.is_empty():
		return 1 if bytes.decode_u32(FORMS + (species - SHELLOS) * 4) != 0 else 0
	return 0


func feebas(x: int, z: int) -> bool: ## `feebas_fishing.c`: four squares of the lake, other ones every day.
	if _field.map != FEEBAS_MAP or _field.below(2) == 0:
		return false
	var tiles: PackedByteArray = _field.files.member(&"encdata_ex", 1)
	var count: int = 0
	for place: int in tiles.decode_u32(0):
		count += tiles.decode_u32(4 + place * 4)
	var first: int = 4 + tiles.decode_u32(0) * 4
	var square: int = z * _field.ground.matrix.width * 32 + x
	var number: int = Gen4RecordGroups.number(_field.state)
	for group: int in 4:
		var index: int = count / 4 * group + (number >> 24 - group * 8 & 0xFF) % (count / 4)
		if tiles.decode_u16(first + index * 2) == square:
			return true
	return false
