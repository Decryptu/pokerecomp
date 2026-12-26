class_name Gen4FieldRoamers
extends RefCounted
## The Pokémon that wander from route to route (`roaming_pokemon.c`, `special_encounter.c`, HeartGold's
## `field_roamer.c`). A record is `{species, level, ivs, personality, hp, status, route}`, `{}` when nobody has the slot.

enum Fate { ROAMING, CAPTURED, DEFEATED, RESET } ## `ROAMER_STATE_*`

const WHO: Array[Array] = [[481, 50], [488, 50], [491, 40], [146, 60], [145, 60], [144, 60]] ## By slot, with the level.
const GOLD_WHO: Array[Array] = [[243, 40], [244, 40], [380, 35], [381, 35]]
const FATES: Dictionary[int, int] = { ## The variable that tells the scripts.
	481: 0x4059, 488: 0x4058, 146: 0x405E, 145: 0x405F, 144: 0x4060, 243: 0x4045, 244: 0x4046, 380: 0x4047, 381: 0x4048,
}
const JOHTO_ROUTES: int = 16 ## The first are Johto's; Latias and Latios keep to the others.
const FIRST_KANTO_SLOT: int = 2
const MEETING: int = 0x80 ## The cartridge's one time in two, as [method Gen2ModHost.roam_encounter_chance] counts.

var record: Dictionary
var _field: Gen4Field
var _maps: PackedInt32Array ## The map of each route.
var _links: PackedByteArray
var _link_size: int = 12


func _init(field: Gen4Field) -> void:
	_field = field
	record = field.memory.get_or_add("roamers", {"list": [], "now": 0, "before": 0})
	while record.list.size() < _who().size():
		record.list.append({})
	_maps = field.files.member(&"table/roamer_routes").to_int32_array()
	_links = field.files.member(&"table/roamer_neighbours")
	_link_size = 14 if field.is_heartgold() else 12


func _who() -> Array[Array]:
	return GOLD_WHO if _field.is_heartgold() else WHO


static func own(data: GameData) -> Array: ## The cartridge's, for [method GameData.world_roaming_mons].
	return (GOLD_WHO if Gen4Layout.family(data.id) == &"heartgold" else WHO).map(func(who: Array) -> Dictionary: return {"species": who[0], "level": who[1]})


func any() -> bool:
	return record.list.any(func(roamer: Dictionary) -> bool: return not roamer.is_empty())


func activate(slot: int) -> void: ## `RoamingPokemon_ActivateSlot`
	var who: Dictionary = _field.data.world_roaming_mons()[slot]
	release(slot, who["species"], who["level"])
	record.list[slot].erase("guest")
	_tell(slot, Fate.ROAMING)


func release(slot: int, species: int, level: int) -> void: ## One the story knows nothing of.
	var made: Dictionary = Gen4Mon.create(_field.data, species, level, _field.state.random, {"ot_id": _field.state.trainer_id})
	record.list[slot] = {"species": species, "level": level, "ivs": made.ivs, "personality": made.personality, "hp": made.hp, "status": 0, "route": 0, "guest": true}
	_send_away(slot)


func _tell(slot: int, fate: Fate) -> void:
	if FATES.has(_who()[slot][0]) and not record.list[slot].has("guest"):
		_field.state.set_variable(FATES[_who()[slot][0]], fate)


func slot_of(foe: Dictionary) -> int:
	for slot: int in record.list.size():
		if int(record.list[slot].get("species", 0)) == int(foe.species) and int(record.list[slot].personality) == int(foe.personality):
			return slot
	return -1


func map_of(slot: int) -> int:
	return _maps[int(record.list[slot].route)] if not record.list[slot].is_empty() else -1


func note_map(map: int) -> void: ## `SpecialEncounter_UpdatePlayerMapHistory`
	if any() and int(record.now) != map:
		record.before = record.now
		record.now = map


func move_on() -> void: ## `RoamingPokemon_MoveAllLocations`: a neighbouring route, or now and then any.
	note_map(_field.map)
	for slot: int in record.list.size():
		if record.list[slot].is_empty():
			continue
		if _field.below(16) == 0:
			_send_away(slot)
		else:
			_send_next(slot)


func scatter() -> void: ## `RoamingPokemon_RandomizeAllLocations`, whenever the player flies or goes on with a saved game.
	for slot: int in record.list.size():
		if not record.list[slot].is_empty():
			_send_away(slot)


func _send_away(slot: int) -> void: ## `RoamingPokemon_MoveToRandomMap`
	var route: int = int(record.list[slot].route)
	var first: int = JOHTO_ROUTES if _field.is_heartgold() and slot >= FIRST_KANTO_SLOT else 0
	var past: int = JOHTO_ROUTES if _field.is_heartgold() and slot < FIRST_KANTO_SLOT else _maps.size()
	var next: int = route
	while next == route or _maps[next] == int(record.before):
		next = first + _field.below(past - first)
	record.list[slot].route = next


func _send_next(slot: int) -> void: ## `RoamingPokemon_MoveToAdjacentMap`
	var at: int = int(record.list[slot].route) * _link_size
	var count: int = _links.decode_u16(at)
	if count == 1:
		if _maps[_links.decode_u16(at + 2)] == int(record.before):
			_send_away(slot)
			return
		record.list[slot].route = _links.decode_u16(at + 2)
		return
	while true:
		var next: int = _links.decode_u16(at + 2 + _field.below(count) * 2)
		if _maps[next] != int(record.before):
			record.list[slot].route = next
			return


func abroad() -> Array: ## [method Gen2ModHost.roamers]' rows.
	var out: Array = []
	for slot: int in record.list.size():
		var roamer: Dictionary = record.list[slot]
		if not roamer.is_empty():
			out.append({"species": int(roamer.species), "level": int(roamer.level), "hp": int(roamer.hp), "map_group": 0, "map_number": map_of(slot)})
	return out


func met() -> int: ## `TryEncounterRoamer`: the slot of one that is here and shows itself, or -1.
	var here: Array[int] = []
	for slot: int in record.list.size():
		if map_of(slot) == _field.map:
			here.append(slot)
	if here.is_empty():
		return -1
	var chance: int = Gen2ModHost.roam_encounter_chance({"map_group": 0, "map_number": _field.map, "roamers": abroad()}, MEETING)
	if _field.below(2) == 0 if chance == MEETING else _field.below(0x100) >= chance:
		return -1
	return here[_field.below(here.size())]


func mon(slot: int) -> Dictionary: ## `AddRoamerToEnemyParty`
	var roamer: Dictionary = record.list[slot]
	var options: Dictionary = {"ivs": roamer.ivs, "personality": int(roamer.personality), "ot_id": _field.state.trainer_id}
	var out: Dictionary = Gen4Mon.create(_field.data, int(roamer.species), int(roamer.level), _field.state.random, options)
	out.hp = int(roamer.hp)
	out.status = int(roamer.status)
	return out


func after_battle(foe: Dictionary, won: bool, caught: bool) -> void: ## `RoamerAfterBattle_UpdateRoamers`
	var slot: int = slot_of(foe)
	if slot < 0:
		if _field.below(100) < 30:
			_leave_map()
		return
	if caught or won and int(foe.hp) == 0:
		_tell(slot, Fate.CAPTURED if caught else Fate.DEFEATED)
		record.list[slot] = {}
	else:
		record.list[slot].hp = int(foe.hp)
		record.list[slot].status = int(foe.status)
	_leave_map()


func _leave_map() -> void:
	for slot: int in record.list.size():
		if map_of(slot) == _field.map:
			_send_away(slot)
