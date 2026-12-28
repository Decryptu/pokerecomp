class_name NdsWorldAPI
extends PokeWorldAPI
## The field of a DS game as mods read it. Its cells are squares of the matrix, which the maps that touch share, so none
## of them shifts another. [method follow] takes the fields anew each step.

const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT] ## By a facing.
const WAYS: Array[int] = [Gen4Object.Way.SOUTH, Gen4Object.Way.NORTH, Gen4Object.Way.WEST, Gen4Object.Way.EAST]
const TABLES_EVERY: int = 30 ## Steps: they turn with the hour, the day and the radio.
const SQUARES: int = 48 ## Of [NdsReach], a step.
const HOP_SQUARES: int = 2

var reach: NdsReach
var _field_ref: WeakRef
var _tables: Dictionary = {}
var _tables_key: Array = []
var _until: int = 0
var _corner := Vector2i.MAX


func _init(of: NdsField) -> void:
	_field_ref = weakref(of)
	data = of.data
	follow()


# --- What each generation's field answers itself ---------------------------------------------------------------------

func body() -> Gen4Object: ## The player's.
	return null


func crowd() -> Gen4Objects:
	return null


func ground() -> Gen4FieldGround:
	return null


func map() -> int:
	return -1


func steps() -> int: ## How long the field has run.
	return 0


func _way_of_moving() -> StringName:
	return MOVEMENT_WALK


func _swims() -> bool: ## Whether the player can come onto the water.
	return movement_mode == MOVEMENT_SURF


func _survey_anew() -> NdsReach:
	return null


func is_water(_cell: Vector2i) -> bool:
	return false


func _open_to(_cell: Vector2i, _direction: Vector2i, _y: int) -> bool: ## For whoever comes from that height.
	return false


func _read_tables() -> Dictionary: ## By method, the slots drawn from now.
	return {}


func look(_mon: Dictionary) -> int: ## What stands for it on a map.
	return 0


func form_of(_entry: Dictionary) -> int: ## A visible wild Pokémon's.
	return 0


# --- The rest --------------------------------------------------------------------------------------------------------

func follow() -> void:
	player_cell = Vector2i(body().tile.x, body().tile.z)
	player_facing = WAYS.find(body().facing)
	movement_mode = _way_of_moving()


func survey() -> bool: ## A step of finding out where wild Pokémon can be; false once all of it is known.
	if reach == null or reach.map != map() or reach.swims != _swims():
		reach = _survey_anew()
	var corner := Vector2i((player_cell.x - Gen4FieldGround.SIDE / 2) >> 5, (player_cell.y - Gen4FieldGround.SIDE / 2) >> 5)
	if corner != _corner:
		_corner = corner
		reach.resume()
	return reach.grow(SQUARES)


func map_id() -> Vector2i:
	return Vector2i(0, map())


func map_size_cells() -> Vector2i:
	return Vector2i(ground().matrix.width, ground().matrix.height) * Gen4FieldGround.SIDE


func map_shift(from: Vector2i) -> Vector2i:
	return Vector2i.ZERO if int(data.world_map_header(0, from.y).get("matrix", -1)) == int(data.world_map_header(0, map())["matrix"]) else NO_SHIFT


func player_step_span() -> Dictionary:
	return span_of(body())


static func span_of(who: Gen4Object) -> Dictionary:
	var from := Vector2i(who.before.x, who.before.z)
	var to := Vector2i(who.tile.x, who.tile.z)
	var way: Vector2i = (to - from).abs()
	var length: int = way.x + way.y
	if length == 0 or length > HOP_SQUARES:
		return {}
	var left: int = absi(who.position.x - Gen4FieldGround.centre(to.x)) + absi(who.position.z - Gen4FieldGround.centre(to.y))
	if left == 0:
		return {}
	return {"from": from, "to": to, "progress": 1.0 - float(left) / (length * Gen4FieldGround.TILE), "kind": STEP_KIND_WALK if length == 1 else STEP_KIND_HOP}


func player_walk_cells() -> Array[Vector2i]:
	var span: Dictionary = player_step_span()
	return [] if span.is_empty() else [span["from"], span["to"]]


func _party() -> Array:
	return (_field_ref.get_ref() as NdsField).state.party


func party_summary() -> Dictionary:
	var of: Callable = func(read: Callable) -> Array: return _party().map(read)
	return {"species": of.call(func(mon: Dictionary) -> int: return int(mon["species"])),
		"names": of.call(func(mon: Dictionary) -> String: return String(mon["nickname"])),
		"levels": of.call(func(mon: Dictionary) -> int: return int(mon["level"])), "fainted": of.call(func(mon: Dictionary) -> bool: return int(mon["hp"]) <= 0),
		"eggs": of.call(func(mon: Dictionary) -> bool: return bool(mon["egg"]))}


func party_icon(slot: int) -> int:
	return look(_party()[slot]) if slot < _party().size() else 0


func wild_icon(entry: Dictionary) -> int:
	return look({"species": int(entry["species"]), "form": form_of(entry), "personality": int(entry["personality"]), "ot_id": trainer_id()})


func wild_colors(_species: int, _shiny: bool) -> PackedColorArray:
	return PackedColorArray()


func can_walk_to(cell: Vector2i, direction: Vector2i = Vector2i.ZERO) -> bool:
	return not _actor_cells.has(cell) and _open_to(cell, direction, body().position.y) and not _is_taken(cell)


func can_object_walk_to(cell: Vector2i, moving: Gen2WorldObject, direction: Vector2i = Vector2i.ZERO) -> bool:
	if cell == player_cell or is_water(cell) != moving.is_swimming():
		return false
	return _open_to(cell, direction, height_of(cell - direction)) and not _is_taken(cell)


func _is_taken(cell: Vector2i) -> bool: ## By one of the cartridge's own people.
	return body().meets(crowd().list, Vector3i(cell.x, body().tile.y, cell.y))


func height_of(cell: Vector2i) -> int: ## 20.12, near the player's where nobody walked yet.
	return reach.heights.get(cell, body().position.y) if reach != null else body().position.y


func set_actor_cells(cells: Array[Vector2i]) -> void:
	super(cells)
	crowd().taken = _actor_cells


func object_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for who: Gen4Object in crowd().list:
		if who != body() and who.solid:
			for square: Vector3i in [who.tile, who.before]:
				if not out.has(Vector2i(square.x, square.z)):
					out.append(Vector2i(square.x, square.z))
	return out


func has_emote(emote: int) -> bool: ## None is drawn: whoever is given one hops for it.
	return emote == Gen2WorldActors.EMOTE_HEART


func trainer_id() -> int:
	return (_field_ref.get_ref() as NdsField).state.trainer_id


func active_encounter_tables() -> Dictionary:
	encounter_tables_key()
	return _tables


func encounter_tables_key() -> Array:
	var fixed: Array = [map(), data.content_revision(), wild_encounters_off()]
	if steps() < _until and not _tables_key.is_empty() and _tables_key.slice(0, fixed.size()) == fixed:
		return _tables_key
	_until = steps() + TABLES_EVERY
	_tables = {}
	var now: Dictionary = _read_tables() if not wild_encounters_off() else {}
	for method: StringName in now:
		if not (now[method] as Array).is_empty():
			_tables[method] = {"source": Gen2WorldEncounter.SOURCE_NORMAL, "slots": now[method]}
	_tables_key = fixed + [_tables.hash()]
	return _tables_key


func encounter_reach_revision() -> int:
	return reach.revision if reach != null else 0


func visible_encounter_cells() -> Dictionary:
	var out: Dictionary = {}
	for method: StringName in active_encounter_tables():
		out[method] = reach.wild.get(method, PackedVector2Array()) if reach != null else PackedVector2Array()
	return out


func lead_level() -> int: ## Of the first who can fight, whom a Repel goes by.
	for mon: Dictionary in _party():
		if int(mon["hp"]) > 0 and not bool(mon["egg"]):
			return int(mon["level"])
	return -1
