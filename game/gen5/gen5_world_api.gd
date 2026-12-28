class_name Gen5WorldAPI
extends NdsWorldAPI
## A field in Unova as mods read it.

const SHINY: int = 1 << 24 ## In [method look].
const METHODS: Dictionary[StringName, Gen5Wild.Kind] = {
	&"grass": Gen5Wild.Kind.GRASS, &"dark_grass": Gen5Wild.Kind.DARK, &"surf": Gen5Wild.Kind.SURF,
}
const SPECIES: int = 0x7FF ## The parts of a card's number.
const FORM_SHIFT: int = 11
const FORMS: int = 31
const FEMALE: int = 1 << 17
const EGG: int = 1 << 18

var field: Gen5Field:
	get: return _field_ref.get_ref()


func body() -> Gen4Object:
	return field.player.body


func crowd() -> Gen4Objects:
	return field.crowd


func ground() -> Gen4FieldGround:
	return field.ground


func map() -> int:
	return field.zone


func map_size_cells() -> Vector2i:
	return Vector2i(field.ground.matrix.width, field.ground.matrix.height) * field.ground.side


func steps() -> int:
	return field.frame


func _way_of_moving() -> StringName:
	return {Gen5FieldPlayer.Form.BIKE: MOVEMENT_BIKE, Gen5FieldPlayer.Form.SURF: MOVEMENT_SURF, Gen5FieldPlayer.Form.DIVE: MOVEMENT_SURF}.get(
		field.player.form(), MOVEMENT_WALK)


func _swims() -> bool:
	return super() or field.uses.doer(Gen5FieldInput.MOVE_SURF) >= 0


func _survey_anew() -> NdsReach:
	return Gen5Reach.new(field, _swims())


func party_with_player() -> bool: ## Not on rails, where only the field's own people go, nor beside whoever goes along.
	return not body().rail and not field.pair.together()


## The code of a Pokémon that the cartridge has walking about, or a card of [constant Gen4MapViewSheet.ICONS].
func look(mon: Dictionary) -> int:
	var species: int = int(mon["species"])
	var form: int = int(mon.get("form", 0))
	var egg: bool = bool(mon.get("egg", false))
	var female: bool = Gen4Mon.gender(data, mon) == Gen4Mon.GENDER_FEMALE
	var shiny: int = SHINY if mon.has("personality") and Gen4Mon.is_shiny(mon) else 0
	var walks: int = Gen5ActorLooks.walking(field.files, species, form, int(female)) if not egg else -1
	if walks >= 0:
		return shiny | walks
	return shiny | Gen4MapViewSheet.ICONS | species | form << FORM_SHIFT | (FEMALE if female else 0) | (EGG if egg else 0)


func form_of(entry: Dictionary) -> int: ## The one its table has.
	var species: int = int(entry["species"])
	for method: StringName in active_encounter_tables():
		for slot: Dictionary in active_encounter_tables()[method]["slots"]:
			if int(slot["species"]) == species:
				return Gen5Wild.form_at(data, species, int(slot.get("form", 0)), int(entry["personality"]))
	return 0


func cartridge_follower_out() -> bool:
	return field.pair.together()


func hidden_items() -> Array:
	return Gen5Mods.hidden_items(field)


func _square(cell: Vector2i) -> int:
	return field.ground.feel(Vector3i(Gen4FieldGround.centre(cell.x), height_of(cell), Gen4FieldGround.centre(cell.y))).y


static func zone_at(of: Gen5Field, cell: Vector2i) -> int:
	var side: int = of.ground.side
	return of.lands.zone_of(of.ground.matrix.header(cell.x / side, cell.y / side, of.zone))


static func method_on(square: int) -> StringName: ## How one is met by whoever comes there, or none.
	if not Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WILD):
		return &""
	if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WATER):
		return &"surf"
	return &"dark_grass" if Gen5FieldTiles.DARK_GRASS.has(Gen5FieldTiles.kind(square)) else &"grass"


func is_water(cell: Vector2i) -> bool:
	return Gen5FieldTiles.has(_square(cell), Gen5FieldTiles.Flag.WATER)


func _open_to(cell: Vector2i, direction: Vector2i, y: int) -> bool:
	var square: int = _square(cell)
	if square == Gen5FieldTiles.NOWHERE or Gen5FieldTiles.shut(square):
		return false
	var side: int = SIDES.find(direction)
	var from: Vector2i = cell - direction
	return side < 0 or field.ground.stops(Vector3i(Gen4FieldGround.centre(from.x), y, Gen4FieldGround.centre(from.y)), WAYS[side]) == 0


func repel_steps() -> int:
	return int(field.memory.get("repel", 0))


func wild_encounters_off() -> bool: ## With somebody at the player's side two come at once, by the cartridge's own steps.
	return field.state.party.is_empty() or field.pair.together() or body().rail


func _read_tables() -> Dictionary:
	var out: Dictionary = {}
	for method: StringName in METHODS:
		if field.encounters.rate_of(METHODS[method]) > 0:
			out[method] = Gen5EncounterTables.slots(field.encounters.table, METHODS[method])
	return out
