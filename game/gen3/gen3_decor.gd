class_name Gen3Decor
extends RefCounted # What decoration.c and secret_base.c put on the map: the decorations of the player's own secret base, or of their room.

enum Permission { SOLID_FLOOR, PASS_FLOOR, BEHIND_FLOOR, NA_WALL, SPRITE } # `DECORPERM_*`.

const SHAPES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 2), Vector2i(2, 2), Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 4), Vector2i(3, 3), Vector2i(3, 2)]
const TALL: int = 5 # `DECORSHAPE_1x2`, whose dolls need a large stand.
const SOLID_BOARD: int = 33
const SAND_ORNAMENT: int = 41
const ELEVATIONS: Dictionary = {38: [4, 4, 4, 4, 0, 3, 3, 0], 34: [4, 4, 4, 4, 0, 4, 3, 0]} # The stand's and the slide's.
const SECONDARY: int = 0x200
const RESTORED: int = 0x3000 # What the floor has over its own word once a decoration left it.
const BROKEN_SAND: int = 0x28C
const MAP_TYPE: int = 9 # `MAP_TYPE_SECRET_BASE`.
const BASE_LIMIT: int = 16
const ROOM_LIMIT: int = 12
const FLAG_FIRST: int = 0xAE # `FLAG_DECORATION_1`: the map's own people who stand in for dolls and cushions.
const FLAG_LAST: int = 0xBB
const MAP_OFFSET := Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
const MB_NORMAL: int = 0
const MB_TRAINER_SPOT: int = 0xB3
const MB_SMALL_STAND: int = 0xB5
const MB_NORTH_WALL: int = 0xB7
const MB_IMPASSABLE: int = 0xB9
const MB_HOLE: int = 0xC2
const MB_LARGE_STAND: int = 0xC3
const MB_COMPUTERS: Array[int] = [0xB0, 0xC5]

var data: GameData
var events: Gen3EventData
var avatar: Gen3PlayerAvatar
var in_base: bool
var rows: Array # `[decoration, x, y]` each, in the order they were placed; x and y are the map's own cells, at the bottom left.
var limit: int
var _camera: Array = [] # Where the view was before [method look_around].


func _init(player: Gen3PlayerAvatar) -> void:
	avatar = player
	events = player.objects.events
	data = player.objects.camera.data
	in_base = is_base(player.objects.camera)
	rows = events.base_decorations if in_base else events.room_decorations
	limit = BASE_LIMIT if in_base else ROOM_LIMIT


static func is_base(camera: Gen3FieldCamera) -> bool: # `CurMapIsSecretBase`.
	return int(camera.header.get("map_type", 0)) == MAP_TYPE


static func size_of(row: Dictionary) -> Vector2i:
	return SHAPES[clampi(int(row.get("shape", 0)), 0, SHAPES.size() - 1)]


static func cells(at: Vector2i, size: Vector2i) -> Array[Vector2i]: # From the top left, for one whose bottom left is [param at].
	var out: Array[Vector2i] = []
	for index: int in size.x * size.y:
		out.append(at + Vector2i(index % size.x, index / size.x - size.y + 1))
	return out


static func lay(game: GameData, grid: Gen3MapGrid, id: int, at: Vector2i) -> void: # `ShowDecorationOnMap`; [param at] is a cell of the backup map.
	var row: Dictionary = Gen3FieldAssets.decoration(game, id)
	var permission: int = int(row["permission"])
	var over: Array[Vector2i] = cells(at, size_of(row))
	for index: int in over.size():
		var tile: int = SECONDARY + Gen3FieldAssets.decoration_tile(game, id, index)
		var solid: bool = grid.behavior_of(tile) == MB_IMPASSABLE or permission != Permission.PASS_FLOOR and grid.layer_type_of(tile) != 0
		if permission != Permission.NA_WALL and grid.behavior_at(over[index].x, over[index].y) == MB_NORTH_WALL:
			tile += 1 # The same piece before a wall.
		var word: int = tile | (Gen3MapGrid.COLLISION_MASK if solid else 0)
		if ELEVATIONS.has(id):
			grid.set_metatile_entry(over[index].x, over[index].y, word | int(ELEVATIONS[id][index]) << Gen3MapGrid.ELEVATION_SHIFT)
		else:
			grid.set_metatile_id(over[index].x, over[index].y, word)


static func owned(game: GameData, events_of: Gen3EventData, category: int) -> Array[int]: # The player's decorations of [param category], as the PC lists them.
	var out: Array[int] = events_of.decorations.filter(func(id: int) -> bool: return int(Gen3FieldAssets.decoration(game, id)["category"]) == category)
	out.sort()
	return out


static func marks(events_of: Gen3EventData, listed: Array[int]) -> Array[int]: # `IdentifyOwnedDecorationsCurrentlyInUse`: 1 for a row out in the base, 2 in the room, 0 for one in the PC.
	var out: Array[int] = []
	out.resize(listed.size())
	for placed: Array in [events_of.base_decorations, events_of.room_decorations]:
		for row: Array in placed:
			for index: int in listed.size():
				if listed[index] == int(row[0]) and out[index] == 0:
					out[index] = 1 if is_same(placed, events_of.base_decorations) else 2
					break
	return out


func full() -> bool:
	return rows.size() >= limit


func can_place(id: int, at: Vector2i) -> bool: # `CanPlaceDecoration`.
	var row: Dictionary = Gen3FieldAssets.decoration(data, id)
	var size: Vector2i = size_of(row)
	var over: Array[Vector2i] = cells(at, size)
	match int(row["permission"]):
		Permission.SPRITE:
			var stands := PackedInt32Array([MB_LARGE_STAND, MB_LARGE_STAND if int(row["shape"]) == TALL else MB_SMALL_STAND])
			return over.slice(-size.x).all(func(cell: Vector2i) -> bool: return stands.has(_behavior(cell)) and avatar.objects.at_position(cell) < 0)
		Permission.NA_WALL:
			return over.all(func(cell: Vector2i) -> bool: return _behavior(cell) == MB_NORTH_WALL and _grid().metatile_id_at(cell.x, cell.y + 1) != BROKEN_SAND)
	for index: int in over.size():
		if not _floor_takes(id, row, index, over[index], size):
			return false
	return true


func _floor_takes(id: int, row: Dictionary, index: int, cell: Vector2i, size: Vector2i) -> bool:
	var behind: bool = int(row["permission"]) == Permission.BEHIND_FLOOR
	var low: bool = _grid().layer_type_of(SECONDARY + Gen3FieldAssets.decoration_tile(data, id, index)) == 0
	var behavior: int = _behavior(cell)
	var ground: bool = behavior == MB_NORMAL
	if behind and index < size.x:
		ground = ground or behavior == MB_NORTH_WALL
	elif behind:
		ground = ground or behavior == MB_TRAINER_SPOT and low
	elif id == SOLID_BOARD:
		ground = ground or behavior == MB_HOLE
	if not ground or cell == avatar.object().current and not low:
		return false
	var slot: int = avatar.objects.at_position(cell)
	return slot < 0 or slot == avatar.object_id and not (behind and index >= size.x)


func place(id: int, at: Vector2i) -> void: # `PlaceDecoration`; [param at] is a cell of the backup map.
	var cell: Vector2i = at - MAP_OFFSET
	rows.append([id, cell.x, cell.y])
	if int(Gen3FieldAssets.decoration(data, id)["permission"]) != Permission.SPRITE:
		lay(data, _grid(), id, at)
	stand_dolls()


func under(at: Vector2i) -> Array: # `AttemptMarkDecorUnderCursorForRemoval`: the one there, then the dolls and cushions on it.
	for dolls: bool in [true, false]:
		for row: Array in rows:
			if _is_doll(row) == dolls and at in _covered(row):
				return [row] if dolls else [row] + rows.filter(func(other: Array) -> bool: return _is_doll(other) and _place(other) in cells(_place(row), size_of(Gen3FieldAssets.decoration(data, int(row[0])))))
	return []


func corner(row: Array) -> Vector2i: # The bottom right cell of [param row], where the player stands as they put it away.
	return _place(row) + Vector2i(size_of(Gen3FieldAssets.decoration(data, int(row[0]))).x - 1, 0)


func put_away(taken: Array) -> void: # `ClearRearrangementNonSprites`, then the script over the rest.
	var bare: Gen3MapGrid = Gen3MapGrid.open(data, avatar.objects.camera.group, avatar.objects.camera.number)
	for row: Array in taken:
		if not _is_doll(row):
			for cell: Vector2i in cells(_place(row), size_of(Gen3FieldAssets.decoration(data, int(row[0])))):
				_grid().set_metatile_entry(cell.x, cell.y, bare.block_at(cell.x, cell.y) | RESTORED)
		for index: int in rows.size():
			if is_same(rows[index], row):
				rows.remove_at(index)
				break
	stand_dolls()


func stand_dolls() -> void: # `HideSecretBaseDecorationSprites`, then `InitSecretBaseDecorationSprites` from the first.
	for template: Dictionary in _stand_ins():
		avatar.objects.remove(int(template["local_id"]), avatar.objects.camera.number, avatar.objects.camera.group)
		events.flag_set(int(template["flag"]))
	events.var_set(Gen3ScriptHost.VAR_0X8004, 0)
	bring_dolls()


func bring_dolls() -> void: # `InitSecretBaseDecorationSprites`: 0x8004 counts the people already used.
	for row: Array in rows:
		var used: int = events.var_get(Gen3ScriptHost.VAR_0X8004)
		var free: Array = _stand_ins().filter(func(template: Dictionary) -> bool: return int(template["flag"]) == FLAG_FIRST + used)
		if not _is_doll(row) or free.is_empty() or _behavior(_place(row)) not in [MB_SMALL_STAND, MB_LARGE_STAND]:
			continue
		var objects: Gen3ObjectEvents = avatar.objects
		var id: int = int(free[0]["local_id"])
		events.var_set(Gen3ObjectEvents.VAR_OBJ_GFX_ID_0 + int(free[0]["graphics_id"]) - Gen3ObjectEvents.OBJ_EVENT_GFX_VARS, Gen3FieldAssets.decoration_tile(data, int(row[0]), 0))
		events.flag_clear(int(free[0]["flag"]))
		objects.set_template_coords(id, Vector2i(int(row[1]), int(row[2])))
		var object: Gen3ObjectEvents.ObjectEvent = objects.by_identity(id, objects.camera.number, objects.camera.group)
		if object == null:
			objects.spawn(free[0], objects.camera.number, objects.camera.group)
		else:
			Gen3ObjectEvents.move_to_map_coords(object, _place(row))
		events.var_set(Gen3ScriptHost.VAR_0X8004, used + 1)


func _stand_ins() -> Array:
	return avatar.objects.templates.filter(func(template: Dictionary) -> bool: return int(template["flag"]) >= FLAG_FIRST and int(template["flag"]) <= FLAG_LAST)


func _is_doll(row: Array) -> bool:
	return int(Gen3FieldAssets.decoration(data, int(row[0]))["permission"]) == Permission.SPRITE


func _place(row: Array) -> Vector2i:
	return Vector2i(int(row[1]), int(row[2])) + MAP_OFFSET


func _covered(row: Array) -> Array[Vector2i]: # `DecorationIsUnderCursor`: a broken sand ornament has lost its top.
	var size: Vector2i = size_of(Gen3FieldAssets.decoration(data, int(row[0])))
	var at: Vector2i = _place(row)
	if int(row[0]) == SAND_ORNAMENT and _grid().metatile_id_at(at.x, at.y) == BROKEN_SAND:
		size.y -= 1
	return cells(at, size)


func _grid() -> Gen3MapGrid:
	return avatar.objects.camera.grid


func _behavior(cell: Vector2i) -> int:
	return _grid().behavior_at(cell.x, cell.y) & 0xFF


func is_computer(at: Vector2i) -> bool:
	return _behavior(at) in MB_COMPUTERS


func inside(at: Vector2i, size: Vector2i, step: Vector2i) -> bool: # `ApplyCursorMovement_IsInvalid`, for a cursor already moved to [param at].
	match step:
		Vector2i.UP: return at.y - size.y - 6 >= 0
		Vector2i.DOWN: return at.y - 7 < _grid().layout_height
		Vector2i.LEFT: return at.x - 7 >= 0
	return at.x + size.x - 8 < _grid().layout_width


func look_around() -> void: # The view leaves the player, who goes out of sight.
	var camera: Gen3FieldCamera = avatar.objects.camera
	_camera = [camera.pos, camera.scroll, camera.movement_offset, camera.pixel_offset]
	avatar.object().invisible = true
	avatar.object().sprite_invisible = true


func glide(speed: Vector2i) -> void:
	if avatar.objects.camera.update(speed) != Vector2i.ZERO:
		avatar.objects.follow_camera()


func look_back() -> void: # `WarpToInitialPosition`: the map keeps its cells, and its dolls take their places again.
	var camera: Gen3FieldCamera = avatar.objects.camera
	camera.pos = _camera[0]
	camera.scroll = _camera[1]
	camera.movement_offset = _camera[2]
	camera.pixel_offset = _camera[3]
	avatar.object().invisible = false
	avatar.object().sprite_invisible = false
	avatar.objects.follow_camera()
	stand_dolls()
