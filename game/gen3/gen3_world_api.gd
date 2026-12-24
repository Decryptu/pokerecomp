class_name Gen3WorldAPI
extends PokeWorldAPI # A Generation 3 field as mods read it. Its fields are taken anew by [method follow] each frame, and its cells drop [constant Gen3MapGrid.MAP_OFFSET].

const OFFSET := Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
const SURF_MOVE: int = 57
const ICON_EFFECTS: Dictionary = {Gen2WorldActors.EMOTE_SHOCK: 0, Gen2WorldActors.EMOTE_QUESTION: 33, Gen2WorldActors.EMOTE_HEART: 46, Gen2WorldActors.EMOTE_HAPPY: 64} # Into [method GameData.world_icon_graphics].
const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT] # By `DIR_*` less one, which is a facing.
const METHODS: Array[StringName] = [&"land", &"surf"]

var _field_ref: WeakRef
var field: Gen3FieldScreen:
	get: return _field_ref.get_ref()
var _art: Gen3WorldArt = null
var _reach := PackedByteArray()
var _reach_key: Array = []
var _reach_revision: int = 0


func _init(screen: Gen3FieldScreen) -> void:
	_field_ref = weakref(screen)
	data = screen.data
	follow()


func follow() -> void:
	var player: Gen3ObjectEvents.ObjectEvent = field.host.avatar.object()
	var flags: int = field.host.avatar.flags
	player_cell = player.current - OFFSET
	player_facing = clampi(player.facing - 1, 0, 3)
	block_revision = _grid().revision
	movement_mode = MOVEMENT_WALK
	if flags & Gen3WildEncounter.BIKE_FLAGS:
		movement_mode = MOVEMENT_BIKE
	elif flags & Gen3PlayerAvatar.Flag.SURFING:
		movement_mode = MOVEMENT_SURF
	elif flags & Gen3PlayerAvatar.Flag.UNDERWATER:
		movement_mode = MOVEMENT_DIVE


func _objects() -> Gen3ObjectEvents:
	return field.host.objects


func _grid() -> Gen3MapGrid:
	return field.host.objects.camera.grid


func map_id() -> Vector2i:
	return Vector2i(_objects().camera.group, _objects().camera.number)


func map_size_cells() -> Vector2i:
	return Vector2i(_grid().layout_width, _grid().layout_height)


func grid() -> Gen3MapGrid: # The loaded map's own cells, which [constant OFFSET] is added to for: its metatiles, collision, elevation and behaviour.
	return _grid()


func art() -> Gen3WorldArt: # What the loaded map is drawn with; another one once other tilesets are loaded.
	if _art == null or _art.stale(field):
		_art = Gen3WorldArt.live(field)
	return _art


func outside() -> bool: # Under the sky, which a cave is not.
	return int(_objects().camera.header.get("map_type", 0)) in Gen3FieldInput.OUTDOOR_SURFACE_MAP_TYPES


func neighbours() -> Array[Dictionary]: # The maps that touch this one, `{map, shift}` as [method map_shift] places them.
	return neighbours_of(_objects().camera)


static func neighbours_of(camera: Gen3FieldCamera) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in camera.header.get("connections", []):
		var at: Vector2i = _shift(camera, row)
		if at != NO_SHIFT:
			out.append({"map": Vector2i(int(row["group"]), int(row["number"])), "shift": at})
	return out


func player_position_cells() -> Vector2:
	return Vector2(field.host.avatar.object().pixel_position) / float(CELL_PIXELS) - Vector2(OFFSET)


func map_shift(from: Vector2i) -> Vector2i:
	for row: Dictionary in neighbours():
		if row["map"] == from:
			return row["shift"]
	return NO_SHIFT


static func _shift(camera: Gen3FieldCamera, row: Dictionary) -> Vector2i:
	var along: int = int(row["offset"])
	var beside: Dictionary = camera.data.world_map_header(int(row["group"]), int(row["number"]))
	match int(row["direction"]):
		Gen3MapGrid.Connection.SOUTH: return Vector2i(along, camera.grid.layout_height)
		Gen3MapGrid.Connection.NORTH: return Vector2i(along, -int(beside.get("height", 0)))
		Gen3MapGrid.Connection.WEST: return Vector2i(-int(beside.get("width", 0)), along)
		Gen3MapGrid.Connection.EAST: return Vector2i(camera.grid.layout_width, along)
	return NO_SHIFT


func player_step_span() -> Dictionary:
	var span: Dictionary = _objects().step_span(field.host.avatar.object())
	return span if span.is_empty() else span.merged({"from": span["from"] - OFFSET, "to": span["to"] - OFFSET}, true)


func player_walk_cells() -> Array[Vector2i]:
	var span: Dictionary = player_step_span()
	return [] if span.is_empty() else [span["from"], span["to"]]


func party_summary() -> Dictionary:
	var party: Array = _objects().events.party
	var of: Callable = func(read: Callable) -> Array: return party.map(read)
	return {"species": of.call(func(mon: Dictionary) -> int: return int(mon["species"])), "names": of.call(func(mon: Dictionary) -> String: return String(mon["nickname"])),
		"levels": of.call(func(mon: Dictionary) -> int: return int(mon["level"])), "fainted": of.call(func(mon: Dictionary) -> bool: return int(mon["hp"]) <= 0),
		"eggs": of.call(func(mon: Dictionary) -> bool: return bool(mon["egg"]))}


func hidden_items() -> Array:
	return field.host.hidden_items()


func can_walk_to(cell: Vector2i, direction: Vector2i = Vector2i.ZERO) -> bool:
	if _actor_cells.has(cell):
		return false
	var way: int = SIDES.find(direction) + 1
	var probe: Gen3ObjectEvents.ObjectEvent = _probe(cell - direction, field.host.avatar.object().current_elevation if cell - direction == player_cell else -1)
	return _objects().collision_at(probe, cell.x + OFFSET.x, cell.y + OFFSET.y, maxi(way, 1)) == Gen3ObjectEvents.Collision.NONE


func can_object_walk_to(cell: Vector2i, moving: Gen2WorldObject, direction: Vector2i = Vector2i.ZERO) -> bool:
	if not Rect2i(Vector2i.ZERO, map_size_cells()).has_point(cell) or cell == player_cell:
		return false
	var at: Vector2i = cell + OFFSET
	return data.world_surfable(_grid().behavior_at(at.x, at.y) & 0xFF) == moving.is_swimming() \
		and _objects().collision_at(_probe(cell - direction, -1), at.x, at.y, maxi(SIDES.find(direction) + 1, 1)) == Gen3ObjectEvents.Collision.NONE


func _probe(cell: Vector2i, elevation: int) -> Gen3ObjectEvents.ObjectEvent: # Someone who stands on [param cell] and is not on the map.
	var out := Gen3ObjectEvents.ObjectEvent.new()
	out.current = cell + OFFSET
	out.previous = out.current
	out.current_elevation = elevation if elevation >= 0 else _grid().elevation_at(out.current.x, out.current.y)
	out.current_elevation = 0 if out.current_elevation == Gen3ObjectEvents.ELEVATION_MULTI_LEVEL else out.current_elevation
	out.current_behavior = _grid().behavior_at(out.current.x, out.current.y)
	return out


func set_actor_cells(cells: Array[Vector2i]) -> void:
	super(cells)
	_objects().actor_cells = {}
	for cell: Vector2i in cells:
		_objects().actor_cells[cell + OFFSET] = true


func object_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for object: Gen3ObjectEvents.ObjectEvent in _objects().objects:
		if object.active and not object.tracked_by_camera:
			for cell: Vector2i in [object.current - OFFSET, object.previous - OFFSET]:
				if not out.has(cell):
					out.append(cell)
	return out


func has_emote(emote: int) -> bool:
	return ICON_EFFECTS.has(emote) and not data.world_icon_graphics(int(ICON_EFFECTS[emote])).is_empty()


func repel_steps() -> int:
	return _objects().events.var_get(int(field.host.input.flags["repel"]))


func wild_encounters_off() -> bool:
	return field.host.wild.disabled or not field.host.wild.hall.is_empty()


func trainer_id() -> int:
	return _objects().events.trainer_id


func active_encounter_tables() -> Dictionary:
	var out: Dictionary = {}
	for method: StringName in METHODS if not wild_encounters_off() else []:
		var slots: Array = field.host.wild.slots(method, map_id())
		if not slots.is_empty():
			out[method] = {"source": Gen2WorldEncounter.SOURCE_NORMAL, "slots": slots}
	return out


func encounter_tables_key() -> Array:
	return [map_id(), data.content_revision(), wild_encounters_off(), field.host.wild.variant_key()]


func encounter_reach_revision() -> int:
	_reached()
	return _reach_revision


func visible_encounter_cells() -> Dictionary:
	var out: Dictionary = {}
	for method: StringName in active_encounter_tables():
		out[method] = PackedVector2Array()
	if out.is_empty():
		return out
	var reach: PackedByteArray = _reached()
	var grid: Gen3MapGrid = _grid()
	var closed: Dictionary = {}
	for row: Dictionary in data.world_map_events(map_id().x, map_id().y).get("warps", []):
		closed[Vector2i(int(row["x"]), int(row["y"]))] = true
	for index: int in reach.size():
		if reach[index] == 0:
			continue
		var cell := Vector2i(index % grid.layout_width, index / grid.layout_width)
		var method: StringName = field.host.wild.method_at(grid, cell + OFFSET)
		if out.has(method) and not closed.has(cell):
			out[method].append(Vector2(cell))
	return out


func _reached() -> PackedByteArray: # Every cell of the map the player could walk to, or swim to where they can.
	var here: Vector2i = player_cell
	var at: int = here.x + here.y * _grid().layout_width
	var key: Array = [map_id(), block_revision, _swims()]
	if key == _reach_key and (at < 0 or at >= _reach.size() or _reach[at] != 0):
		return _reach
	_reach_key = key
	_reach_revision += 1
	_reach = Gen3Reach.from(_grid(), data, here, field.host.avatar.object().current_elevation, _swims())
	return _reach


func _swims() -> bool:
	return movement_mode == MOVEMENT_SURF or Gen3FieldMoves.has_badge(_objects().events, SURF_MOVE) and Gen3FieldMoves.doer(data, _objects().events, SURF_MOVE) >= 0


func ground_elevation(cell: Vector2i) -> int: # Whoever stands on [param cell], the player's where the ground leaves it open.
	var at: Vector2i = cell + OFFSET
	var out: int = _grid().elevation_at(at.x, at.y)
	return field.host.avatar.object().previous_elevation if out in [0, Gen3ObjectEvents.ELEVATION_MULTI_LEVEL] else out


func lead_level() -> int: # Of the first who can fight, whom a Repel goes by.
	for mon: Dictionary in _objects().events.party:
		if int(mon["hp"]) > 0 and not bool(mon["egg"]):
			return int(mon["level"])
	return -1


func party_with_player() -> bool:
	return not _objects().field_effect_active(Gen3HealMachine.FLDEFF_POKECENTER_HEAL) and not _objects().field_effect_active(Gen3HealMachine.FLDEFF_HALL_OF_FAME_RECORD)


func party_icon(slot: int) -> int:
	var party: Array = _objects().events.party
	return Gen3Pictures.icon_slot(data, party[slot]) if slot < party.size() else 0


func wild_icon(entry: Dictionary) -> int:
	return Gen3Pictures.icon_slot(data, entry)


func wild_colors(species: int, shiny: bool) -> PackedColorArray:
	return Gen3Pictures.icon_colors(data, species, shiny)
