class_name Gen4WorldAPI
extends PokeWorldAPI
## A Generation 4 field as mods read it. Its cells are squares of the matrix, which the maps that touch share, so none
## of them shifts another. [method follow] takes the fields anew each step.

const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT] ## By a facing.
const WAYS: Array[int] = [Gen4Object.Way.SOUTH, Gen4Object.Way.NORTH, Gen4Object.Way.WEST, Gen4Object.Way.EAST]
const SHINY: int = 1 << 24 ## In [method look].
const METHODS: Dictionary[StringName, int] = {&"grass": Gen4FieldWild.Kind.GRASS, &"surf": Gen4FieldWild.Kind.WATER}
const TABLES_EVERY: int = 30 ## Steps: they turn with the hour, the day and the radio.
const SQUARES: int = 48 ## Of [Gen4Reach], a step.
const HOP_SQUARES: int = 2

var field: Gen4Field:
	get: return _field_ref.get_ref()
var reach: Gen4Reach
var _field_ref: WeakRef
var _tables: Dictionary = {}
var _tables_key: Array = []
var _until: int = 0
var _corner := Vector2i.MAX


func _init(of: Gen4Field) -> void:
	_field_ref = weakref(of)
	data = of.data
	follow()


func follow() -> void:
	var body: Gen4Object = field.player.body
	player_cell = Vector2i(body.tile.x, body.tile.z)
	player_facing = WAYS.find(body.facing)
	match field.player.ride:
		Gen4FieldPlayer.Ride.BIKE: movement_mode = MOVEMENT_BIKE
		Gen4FieldPlayer.Ride.SURF: movement_mode = MOVEMENT_SURF
		_: movement_mode = MOVEMENT_WALK


func survey() -> bool: ## A step of finding out where wild Pokémon can be; false once all of it is known.
	if reach == null or reach.map != field.map or reach.swims != _swims():
		reach = Gen4Reach.new(field.ground, field.map, field.player.body, _swims(), field.events.warps)
	var corner := Vector2i((player_cell.x - Gen4FieldGround.SIDE / 2) >> 5, (player_cell.y - Gen4FieldGround.SIDE / 2) >> 5)
	if corner != _corner:
		_corner = corner
		reach.resume()
	return reach.grow(SQUARES)


func _swims() -> bool:
	return movement_mode == MOVEMENT_SURF or field.moves.has_badge(Gen4FieldMoves.Id.SURF) and field.moves.doer(Gen4FieldMoves.Id.SURF) >= 0


func map_id() -> Vector2i:
	return Vector2i(0, field.map)


func map_size_cells() -> Vector2i:
	return Vector2i(field.ground.matrix.width, field.ground.matrix.height) * Gen4FieldGround.SIDE


func map_shift(from: Vector2i) -> Vector2i:
	return Vector2i.ZERO if int(field.header_of(from.y)["matrix"]) == int(field.header["matrix"]) else NO_SHIFT


func player_step_span() -> Dictionary:
	return span_of(field.player.body)


static func span_of(body: Gen4Object) -> Dictionary:
	var from := Vector2i(body.before.x, body.before.z)
	var to := Vector2i(body.tile.x, body.tile.z)
	var way: Vector2i = (to - from).abs()
	var length: int = way.x + way.y
	if length == 0 or length > HOP_SQUARES:
		return {}
	var left: int = absi(body.position.x - Gen4FieldGround.centre(to.x)) + absi(body.position.z - Gen4FieldGround.centre(to.y))
	if left == 0:
		return {}
	return {"from": from, "to": to, "progress": 1.0 - float(left) / (length * Gen4FieldGround.TILE), "kind": STEP_KIND_WALK if length == 1 else STEP_KIND_HOP}


func player_walk_cells() -> Array[Vector2i]:
	var span: Dictionary = player_step_span()
	return [] if span.is_empty() else [span["from"], span["to"]]


func party_with_player() -> bool: ## Not while their balls lie in a healing machine.
	return not field.props.has(Gen4ScriptWorld.TAG_BALLS)


func party_summary() -> Dictionary:
	var party: Array = field.state.party
	var of: Callable = func(read: Callable) -> Array: return party.map(read)
	return {"species": of.call(func(mon: Dictionary) -> int: return int(mon["species"])), "names": of.call(func(mon: Dictionary) -> String: return String(mon["nickname"])),
		"levels": of.call(func(mon: Dictionary) -> int: return int(mon["level"])), "fainted": of.call(func(mon: Dictionary) -> bool: return int(mon["hp"]) <= 0),
		"eggs": of.call(func(mon: Dictionary) -> bool: return bool(mon["egg"]))}


func look(mon: Dictionary) -> int: ## What stands for it on a map: a follower's `object_event_gfx`, or a card of [constant Gen4MapViewSheet.ICONS].
	var shiny: int = SHINY if Gen4Mon.is_shiny(mon) else 0
	if field.is_heartgold():
		return shiny | Gen4FieldFollower.FIRST_PICTURE + Gen4FieldFollower.picture(data, mon)
	return shiny | Gen4MapViewSheet.ICONS + Gen4Pics.icon_number(int(mon["species"]), int(mon["form"]), bool(mon.get("egg", false)))


func party_icon(slot: int) -> int:
	return look(field.state.party[slot]) if slot < field.state.party.size() else 0


func wild_icon(entry: Dictionary) -> int:
	return look({"species": int(entry["species"]), "form": form_of(entry), "personality": int(entry["personality"]), "ot_id": trainer_id()})


func wild_colors(_species: int, _shiny: bool) -> PackedColorArray:
	return PackedColorArray()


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


func can_walk_to(cell: Vector2i, direction: Vector2i = Vector2i.ZERO) -> bool:
	var y: int = field.player.body.position.y
	return not _actor_cells.has(cell) and _open_to(cell, direction, y) and not _is_taken(cell)


func can_object_walk_to(cell: Vector2i, moving: Gen2WorldObject, direction: Vector2i = Vector2i.ZERO) -> bool:
	if cell == player_cell or field.ground.tiles.surfable(field.ground.behaviour(cell.x, cell.y)) != moving.is_swimming():
		return false
	return _open_to(cell, direction, height_of(cell - direction)) and not _is_taken(cell)


func _is_taken(cell: Vector2i) -> bool: ## By one of the cartridge's own people.
	return field.player.body.meets(field.crowd.list, Vector3i(cell.x, field.player.body.tile.y, cell.y))


func _open_to(cell: Vector2i, direction: Vector2i, y: int) -> bool:
	var ground: Gen4FieldGround = field.ground
	var next: int = ground.behaviour(cell.x, cell.y)
	if next == Gen4FieldTiles.NONE or ground.collision(y, cell.x, cell.y) != 0:
		return false
	var side: int = SIDES.find(direction)
	return side < 0 or not Gen4FieldTiles.walls(ground.behaviour(cell.x - direction.x, cell.y - direction.y), WAYS[side]) and not Gen4FieldTiles.walls(next, Gen4Object.opposite(WAYS[side]))


func height_of(cell: Vector2i) -> int: ## 20.12, near the player's where nobody walked yet.
	return reach.heights.get(cell, field.player.body.position.y) if reach != null else field.player.body.position.y


func set_actor_cells(cells: Array[Vector2i]) -> void:
	super(cells)
	field.crowd.taken = _actor_cells


func object_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for who: Gen4Object in field.crowd.list:
		if who != field.player.body and who.solid:
			for square: Vector3i in [who.tile, who.before]:
				if not out.has(Vector2i(square.x, square.z)):
					out.append(Vector2i(square.x, square.z))
	return out


func has_emote(emote: int) -> bool: ## None is drawn: whoever is given one hops for it.
	return emote == Gen2WorldActors.EMOTE_HEART


func repel_steps() -> int:
	return int(field.memory.get("repel", 0))


func wild_encounters_off() -> bool: ## Where somebody else decides who is met, the cartridge's own steps do.
	var state: Gen4State = field.state
	return state.party.is_empty() or state.flag(Gen4FieldFlags.SAFARI) or state.flag(Gen4FieldFlags.PARTNER) or field.contest.on()


func trainer_id() -> int:
	return field.state.trainer_id


func active_encounter_tables() -> Dictionary:
	encounter_tables_key()
	return _tables


func encounter_tables_key() -> Array:
	var fixed: Array = [field.map, data.content_revision(), wild_encounters_off()]
	if field.frame < _until and not _tables_key.is_empty() and _tables_key.slice(0, fixed.size()) == fixed:
		return _tables_key
	_until = field.frame + TABLES_EVERY
	_tables = {}
	for method: StringName in METHODS if not wild_encounters_off() else {}:
		var slots: Array = _slots(METHODS[method])
		if not slots.is_empty():
			_tables[method] = {"source": Gen2WorldEncounter.SOURCE_NORMAL, "slots": slots}
	_tables_key = fixed + [_tables.hash()]
	return _tables_key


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
			out.append({"species": row.x, "min_level": mini(row.y, row.z), "max_level": maxi(row.y, row.z), "chance": odds[slot] - (odds[slot - 1] if slot > 0 else 0)})
	return out


func encounter_reach_revision() -> int:
	return reach.revision if reach != null else 0


func visible_encounter_cells() -> Dictionary:
	var out: Dictionary = {}
	for method: StringName in active_encounter_tables():
		out[method] = reach.wild[method] if reach != null else PackedVector2Array()
	return out


func lead_level() -> int: ## Of the first who can fight, whom a Repel goes by.
	for mon: Dictionary in field.state.party:
		if int(mon["hp"]) > 0 and not bool(mon["egg"]):
			return int(mon["level"])
	return -1
