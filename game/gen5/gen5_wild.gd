class_name Gen5Wild
extends RefCounted
## One chance of meeting somebody in the wild (`encounter_pokemon_set.c`).

enum Kind { GRASS, DARK, SHAKING, SURF, SURF_RARE, FISHING, FISHING_RARE }
enum Lead { NONE, CHARMS, STEEL, ELECTRIC, STRONGER, SCARES, SYNCHRONIZES }
enum Weather { SUNNY, FLAKES, RAIN, SANDSTORM, BLIZZARD, FLUTTER, THUNDER, GUSTY_RAIN, DIAMOND_DUST, LAST_SANDSTORM = 12 }

const ROW: int = 4
const FIRST_SLOTS: Array[int] = [0, 12, 24, 36, 41, 46, 51] ## By kind, after the table's eight numbers.
const SLOTS_AT: int = 8
const ODDS: Array[Array] = [[60, 30, 5, 4, 1], [40, 40, 15, 4, 1], [20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1]] ## On water, of a rod and on land.
const SIZE: int = SLOTS_AT + 56 * ROW ## Of one season's table.
const ITEM_ODDS: Array[Array] = [[50, 5, 0], [60, 20, 0], [50, 5, 1], [60, 20, 5]]
const ANY_FORM: int = 31
const STEEL: int = 8
const ELECTRIC: int = 12
const LOUD: Array[int] = [Gen4FieldWild.Ability.ILLUMINATE, Gen4FieldWild.Ability.ARENA_TRAP, Gen4FieldWild.Ability.NO_GUARD]
const QUIET: Array[int] = [Gen4FieldWild.Ability.STENCH, Gen4FieldWild.Ability.WHITE_SMOKE, Gen4FieldWild.Ability.QUICK_FEET]
const HOOKS: Array[int] = [Gen4FieldWild.Ability.STICKY_HOLD, Gen4FieldWild.Ability.SUCTION_CUPS]
const VEILS: Array[int] = [Gen4FieldWild.Ability.SAND_VEIL, Gen4FieldWild.Ability.SNOW_CLOAK]
const SANDS: Array[int] = [Weather.SANDSTORM, Weather.LAST_SANDSTORM]
const SNOWS: Array[int] = [Weather.FLAKES, Weather.BLIZZARD, Weather.FLUTTER]
const HALF_THE_TIME: Dictionary[int, Lead] = {
	Gen4FieldWild.Ability.MAGNET_PULL: Lead.STEEL, Gen4FieldWild.Ability.STATIC: Lead.ELECTRIC,
	Gen4FieldWild.Ability.PRESSURE: Lead.STRONGER, Gen4FieldWild.Ability.HUSTLE: Lead.STRONGER, Gen4FieldWild.Ability.VITAL_SPIRIT: Lead.STRONGER,
	Gen4FieldWild.Ability.INTIMIDATE: Lead.SCARES, Gen4FieldWild.Ability.KEEN_EYE: Lead.SCARES, Gen4FieldWild.Ability.SYNCHRONIZE: Lead.SYNCHRONIZES,
}
const CALMING: Array[int] = [224, 320] ## The Cleanse Tag and Pure Incense.
const SHINY_CHARM: int = 632
const CLEARED: int = 0x960 ## The flag of the story's end.
const SWARM_CHANCE: int = 40
const SWARM_OUT_OF: Dictionary[StringName, int] = {Gen5Layout.FIRST: 1000, Gen5Layout.SECOND: 100}
const LUCKS: int = 4

var kind: Kind
var both: bool = false
var _field: Gen5Field
var _table: PackedByteArray
var _forced: bool
var _rate: float = 1.0
var _lead: Lead = Lead.NONE
var tag: StringName = &"" ## Of the mod that has put another in their place.
var _swarms: bool = false
var _sharp_eyes: bool = false
var _first: Dictionary = {}
var _strength: int = 0


static func table(files: Gen4Files, number: int, season: int) -> PackedByteArray: ## A zone's, empty when nobody lives there.
	var out: PackedByteArray = files.member(&"enc_data", number) if number >= 0 else PackedByteArray()
	return out.slice(season * SIZE, (season + 1) * SIZE) if out.size() >= SIZE * 4 else out


func _init(field: Gen5Field, from: PackedByteArray, of_kind: Kind, forced: bool) -> void: ## [param forced]: nothing keeps them away.
	_field = field
	_table = from
	kind = of_kind
	_forced = forced
	var party: Array = field.state.party
	_first = party[0] if not party.is_empty() and not party[0].egg else {}
	_ask_lead()
	both = kind == Kind.DARK and field.able_mons() >= 2 and percent() < 40 or field.pair.together()
	for mon: Dictionary in party:
		if int(mon.hp) > 0 and not mon.egg:
			_strength = int(mon.level)
			break


func percent() -> int: ## `FIELD_ENCOUNT_RandPercent`: in Black and White a 99 comes a little less often.
	return _field.below(0xFFFF) / 656 if _field.family == Gen5Layout.FIRST else _field.below(100)


func fishing() -> bool:
	return kind >= Kind.FISHING


func _ask_lead() -> void: ## `SetupEncounterFlagsByPartyPokemonAbil`
	var ability: int = int(_first.get("ability", 0))
	if ability in (HOOKS if fishing() else LOUD):
		_rate = 2.0
	elif fishing():
		_rate = 1.0
	elif ability in QUIET or ability == Gen4FieldWild.Ability.SAND_VEIL and _field.weather in SANDS \
			or ability == Gen4FieldWild.Ability.SNOW_CLOAK and _field.weather in SNOWS:
		_rate = 0.5
	_sharp_eyes = ability == Gen4FieldWild.Ability.COMPOUND_EYES
	if ability == Gen4FieldWild.Ability.CUTE_CHARM and percent() < 67:
		_lead = Lead.CHARMS
	elif not _first.is_empty() and not _sharp_eyes and ability not in VEILS and ability not in LOUD + QUIET + HOOKS and percent() >= 50:
		_lead = HALF_THE_TIME.get(ability, Lead.NONE)


func rate(base: int) -> int: ## `FieldEncounter_CalculationEncounterRate`
	var out: int = int(base * _rate)
	if fishing():
		return mini(out, 100)
	if int(_first.get("item", 0)) in CALMING:
		out = base * 2 / 3
	return _field.powers.wild_rate(mini(out, 100))


func draw() -> Array[Dictionary]:
	var slots: PackedByteArray = _swarm()
	_swarms = not slots.is_empty()
	var odds: Array = [100] if not slots.is_empty() else odds_of(kind, _field.files, _field.powers.luck())
	if slots.is_empty():
		var at: int = SLOTS_AT + FIRST_SLOTS[kind] * ROW
		slots = _table.slice(at, at + odds.size() * ROW)
	var rows: Array[Dictionary] = []
	for turn: int in 2 if both else 1:
		var row: Dictionary = _choose(slots, odds)
		if row.species != 0 and not _kept_away(row.level):
			rows.append(row)
	var out: Array[Dictionary] = []
	for row: Dictionary in rows:
		out.append(create(row.species, row.level, row.form))
	return _replaced(out)


func method() -> StringName: ## As mods call it.
	return Gen5EncounterTables.KINDS.find_key(kind)


func _replaced(mons: Array[Dictionary]) -> Array[Dictionary]: ## [method Gen2ModHost.substitute_wild], for each of them; its roll is drawn for a provider alone.
	if not Gen2ModHost.has_wild_substitutes():
		return mons
	var out: Array[Dictionary] = []
	for mon: Dictionary in mons:
		var answer: Dictionary = Gen2ModHost.substitute_wild({"method": method(), "source": Gen2WorldEncounter.SOURCE_SWARM if _swarms else Gen2WorldEncounter.SOURCE_NORMAL,
			"map_group": 0, "map_number": _field.zone, "species": int(mon.species), "level": int(mon.level), "generation": RomRegistry.GEN5, "roll": _field.below(0x100)})
		var named: Dictionary = Gen2WorldBattleAdapter.mod_wild(_field.data, answer) if not answer.is_empty() else {}
		if named.has("refused"):
			Gen2ModHost.instance().refuse(answer["id"], named["refused"], str(answer))
		if not named.has("values"):
			out.append(mon)
		elif not _kept_away(int(named["values"]["level"])):
			out.append(_substitute(answer, named["values"]))
	return out


func _substitute(answer: Dictionary, values: Dictionary) -> Dictionary:
	var out: Dictionary = create(int(answer["species"]), int(values["level"]), 0, values)
	out.hp = mini(int(values.get("hp", out.hp)), int(out.hp))
	out.status = int(values.get("status", out.status))
	tag = StringName(answer.get("tag", answer["id"]))
	return out


static func odds_of(of_kind: Kind, files: Gen4Files = null, luck: int = 0) -> Array: ## The sequels have four rows of each, by the Lucky Power's level.
	var place: int = 2 if of_kind < Kind.SURF else 0 if of_kind < Kind.FISHING else 1
	var rows: PackedByteArray = Gen5Tables.of(files, &"slot_odds") if files != null else PackedByteArray()
	var usual: Array = ODDS[place]
	var at: int = place * LUCKS * ODDS[0].size() + luck * usual.size()
	return Array(rows.slice(at, at + usual.size())) if at + usual.size() <= rows.size() else usual


func _swarm() -> PackedByteArray: ## `createSwarm`, as one slot.
	var where: Dictionary = swarm(_field)
	if kind != Kind.GRASS or where.get("zone", -1) != _field.zone or _field.below(SWARM_OUT_OF[_field.family]) > SWARM_OUT_OF[_field.family] * SWARM_CHANCE / 100:
		return PackedByteArray()
	var out := PackedByteArray([0, 0, where.lowest, where.highest])
	out.encode_u16(0, where.species | where.form << 11)
	return out


static func swarm(field: Gen5Field) -> Dictionary: ## Today's `{zone, species, form, lowest, highest}` once the story is over.
	if not field.state.flag(CLEARED):
		return {}
	var rows: PackedByteArray = Gen5Tables.of(field.files, &"swarms")
	var at: int = int(field.memory.get("swarm", 0)) * 8
	var where: int = rows.decode_u16(at if at < rows.size() else 0)
	var slot: Dictionary = field.data.world_encounter(&"swarm_grass", 0, where)["slots"][0]
	return {"zone": where, "species": int(slot["species"]), "form": int(slot.get("form", 0)), "lowest": int(slot["min_level"]), "highest": int(slot["max_level"])}


func _choose(slots: PackedByteArray, odds: Array) -> Dictionary: ## `FieldEncounter_GenWildPokemonParam`
	var slot: int = _of_type(slots, STEEL) if _lead == Lead.STEEL else _of_type(slots, ELECTRIC) if _lead == Lead.ELECTRIC else -1
	if slot < 0:
		var roll: int = percent()
		slot = 0
		while slot < odds.size() - 1 and roll >= odds[slot]:
			roll -= odds[slot]
			slot += 1
	var who: int = slots.decode_u16(slot * ROW)
	var species: int = who & 0x7FF
	var range_of: int = maxi(slots[slot * ROW + 3] - slots[slot * ROW + 2], 0)
	var level: int = slots[slot * ROW + 2] + percent() % (range_of + 1)
	var forms: int = maxi(int(_field.data.species(species).get("forms", 1)), 1) if species != 0 else 1
	var form: int = who >> 11
	form = form_at(_field.data, species, form, _field.below(forms) if form == ANY_FORM else 0)
	return {"species": species, "form": form, "level": _raised(slots, species, level) if _lead == Lead.STRONGER else level}


static func form_at(data: GameData, species: int, form: int, roll: int) -> int: ## What a table's form is, with [param roll] for any of them.
	var forms: int = maxi(int(data.species(species).get("forms", 1)), 1) if species != 0 else 1
	return roll % forms if form == ANY_FORM else form if form < forms else 0


func _of_type(slots: PackedByteArray, type: int) -> int:
	var fitting: Array[int] = []
	for slot: int in slots.size() / ROW:
		var who: int = slots.decode_u16(slot * ROW)
		if who & 0x7FF != 0 and who >> 11 != ANY_FORM and _is_of(who, type):
			fitting.append(slot)
	if fitting.is_empty():
		return -1
	return fitting[percent() % fitting.size() if _field.family == Gen5Layout.FIRST else _field.below(fitting.size())]


func _is_of(who: int, type: int) -> bool:
	return Gen5Mon.record(_field.data, who & 0x7FF, who >> 11).types.any(func(own: Variant) -> bool: return int(own) == type)


static func _raised(slots: PackedByteArray, species: int, level: int) -> int: ## `FieldEncounter_CheckApplyHighLevelWilds`
	var most: int = level
	var ranges: bool = false
	for at: int in range(0, slots.size(), ROW):
		ranges = ranges or slots[at + 2] != slots[at + 3]
		if slots.decode_u16(at) & 0x7FF == species:
			most = maxi(most, slots[at + 3])
	return level + 5 if ranges and level + 5 <= most else most


func _kept_away(level: int) -> bool: ## `FieldEncounter_CheckLevelRepelled`
	if _forced:
		return false
	if _lead == Lead.SCARES and _strength >= level + 5:
		return true
	return not fishing() and int(_field.memory.get("repel", 0)) > 0 and level < _strength


func meets(level: int) -> bool: ## One who roams, at that level.
	return not _kept_away(level)


func create(species: int, level: int, form: int, wanted: Dictionary = {}) -> Dictionary: ## `FieldEncounter_CreateWildPkm`
	var data: GameData = _field.data
	var state: Gen4State = _field.state
	var chosen: Dictionary = {}
	if _lead == Lead.CHARMS and int(Gen5Mon.record(data, species, form).gender_ratio) not in [0, 254, 255]:
		var other: int = {Gen4Mon.GENDER_MALE: Gen4Mon.GENDER_FEMALE, Gen4Mon.GENDER_FEMALE: Gen4Mon.GENDER_MALE}.get(Gen4Mon.gender(data, _first), -1)
		if other >= 0:
			chosen["gender"] = other
	chosen.merge(wanted, true)
	var rolls: int = _field.powers.shiny_rolls(3 if int(state.item_counts().get(SHINY_CHARM, 0)) > 0 else 1)
	rolls += Gen2ModHost.shiny_roll_count({"species": species, "level": level, "method": method(), "map_group": 0, "map_number": _field.zone}) - 1
	var options: Dictionary = {"form": form, "ot_id": state.trainer_id, "hidden_ability": wanted.get("hidden_ability", false)}
	options["personality"] = wanted["personality"] if wanted.has("personality") else \
			Gen5Mon.wild_personality(data, species, form, state.trainer_id, state.random, chosen, rolls)
	if wanted.has("ivs"):
		options["ivs"] = wanted["ivs"]
	if _lead == Lead.SYNCHRONIZES:
		options["nature"] = int(_first.nature)
	var mon: Dictionary = Gen5Mon.create(data, species, level, state.random, options)
	if _field.family == Gen5Layout.FIRST and form != 0 and not mon.hidden_ability: # Black and White change the form last: the ability stays the first one's.
		mon["form"] = 0
		Gen5Mon.calculate_ability(data, mon)
		mon["form"] = form
	if not wanted.get("no_item", false):
		mon["item"] = _item_of(Gen5Mon.record(data, species, form).items)
	return mon


func _item_of(items: Array) -> int: ## `FieldEncounter_SetRandomHeldItem`
	if items[0] == items[1]:
		return items[0]
	var odds: Array = ITEM_ODDS[int(kind == Kind.DARK) * 2 + int(_sharp_eyes)]
	var roll: int = percent()
	for index: int in odds.size():
		roll -= odds[index]
		if roll < 0:
			return items[index]
	return 0
