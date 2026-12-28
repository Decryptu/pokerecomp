class_name Gen4WorldAPI
extends NdsWorldAPI
## A Generation 4 field as mods read it.

const SHINY: int = 1 << 24 ## In [method look].
const METHODS: Dictionary[StringName, int] = {&"grass": Gen4FieldWild.Kind.GRASS, &"surf": Gen4FieldWild.Kind.WATER}

var field: Gen4Field:
	get: return _field_ref.get_ref()


func body() -> Gen4Object:
	return field.player.body


func crowd() -> Gen4Objects:
	return field.crowd


func ground() -> Gen4FieldGround:
	return field.ground


func map() -> int:
	return field.map


func steps() -> int:
	return field.frame


func _way_of_moving() -> StringName:
	return {Gen4FieldPlayer.Ride.BIKE: MOVEMENT_BIKE, Gen4FieldPlayer.Ride.SURF: MOVEMENT_SURF}.get(field.player.ride, MOVEMENT_WALK)


func _swims() -> bool:
	return super() or field.moves.has_badge(Gen4FieldMoves.Id.SURF) and field.moves.doer(Gen4FieldMoves.Id.SURF) >= 0


func _survey_anew() -> NdsReach:
	return NdsReach.new(field.ground, field.map, body(), _swims(), field.events.warps)


func party_with_player() -> bool: ## Not while their balls lie in a healing machine.
	return not field.props.has(Gen4ScriptWorld.TAG_BALLS)


func look(mon: Dictionary) -> int: ## A follower's `object_event_gfx`, or a card of [constant Gen4MapViewSheet.ICONS].
	var shiny: int = SHINY if Gen4Mon.is_shiny(mon) else 0
	if field.is_heartgold():
		return shiny | Gen4FieldFollower.FIRST_PICTURE + Gen4FieldFollower.picture(data, mon)
	return shiny | Gen4MapViewSheet.ICONS + Gen4Pics.icon_number(int(mon["species"]), int(mon["form"]), bool(mon.get("egg", false)))


func form_of(entry: Dictionary) -> int: ## The same one each time, where a wild Unown's letter is drawn on the cartridge.
	var species: int = int(entry["species"])
	if species != Gen4FieldWild.UNOWN:
		return field.encounters.wild.form_of(species)
	var letters: Array[int] = field.encounters.wild.letters()
	return letters[int(entry["personality"]) % letters.size()] if not letters.is_empty() else 0


func cartridge_follower_out() -> bool:
	return field.follower != null and field.follower.body() != null and not field.follower.body().hidden


func hidden_items() -> Array:
	return Gen4Mods.hidden_items(field)


func is_water(cell: Vector2i) -> bool:
	return field.ground.tiles.surfable(field.ground.behaviour(cell.x, cell.y))


func _open_to(cell: Vector2i, direction: Vector2i, y: int) -> bool:
	var next: int = field.ground.behaviour(cell.x, cell.y)
	if next == Gen4FieldTiles.NONE or field.ground.collision(y, cell.x, cell.y) != 0:
		return false
	var side: int = SIDES.find(direction)
	return side < 0 or not Gen4FieldTiles.walls(field.ground.behaviour(cell.x - direction.x, cell.y - direction.y), WAYS[side]) \
		and not Gen4FieldTiles.walls(next, Gen4Object.opposite(WAYS[side]))


func repel_steps() -> int:
	return int(field.memory.get("repel", 0))


func wild_encounters_off() -> bool: ## Where somebody else decides who is met, the cartridge's own steps do.
	var state: Gen4State = field.state
	return state.party.is_empty() or state.flag(Gen4FieldFlags.SAFARI) or state.flag(Gen4FieldFlags.PARTNER) or field.contest.on()


func _read_tables() -> Dictionary:
	var out: Dictionary = {}
	for method: StringName in METHODS:
		out[method] = _slots(METHODS[method])
	return out


func _slots(kind: int) -> Array: ## With the levels and the odds each has there now.
	var wild: Gen4FieldWild = field.encounters.wild
	if wild.table().is_empty() or wild.rate(kind) <= 0:
		return []
	var grass: bool = kind == Gen4FieldWild.Kind.GRASS
	var rows: Array = wild.land_rows().map(func(row: Vector2i) -> Vector3i: return Vector3i(row.x, row.y, row.y)) if grass else wild.water_rows(kind)
	var odds: Array[int] = Gen4FieldWild.GRASS_ODDS if grass else Gen4FieldWild.WATER_ODDS
	var out: Array = []
	for slot: int in mini(rows.size(), odds.size()):
		var row: Vector3i = rows[slot]
		if row.x > 0 and (row.x != Gen4FieldWild.UNOWN or not wild.letters().is_empty()):
			out.append({"species": row.x, "min_level": mini(row.y, row.z), "max_level": maxi(row.y, row.z), "chance": NdsEncounterTables.chance(odds, slot)})
	return out
