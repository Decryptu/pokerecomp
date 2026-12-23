class_name Gen3RotatingTiles
extends RefCounted # rotating_tile_puzzle.c: Emerald's arrow floors, which carry the people standing on them and turn them to match.

const FIRST: Array[int] = [0x250, 0x298] # Mossdeep Gym's first arrow and the Trick House's.
const ROW: int = 8
const COLORS: int = 5
const ARROWS: Array[int] = [Gen3ObjectEvents.Direction.EAST, Gen3ObjectEvents.Direction.SOUTH, Gen3ObjectEvents.Direction.WEST, Gen3ObjectEvents.Direction.NORTH]
const FACE_TYPES: Dictionary = {Gen3ObjectEvents.Direction.SOUTH: 8, Gen3ObjectEvents.Direction.NORTH: 7,
	Gen3ObjectEvents.Direction.WEST: 9, Gen3ObjectEvents.Direction.EAST: 10}
const LOCK_ANIM: int = 0x94
const UNLOCK_ANIM: int = 0x95

var _objects: Gen3ObjectEvents
var _avatar: Gen3PlayerAvatar
var _first: int = 0
var _moved: Array = [] # Each carried template and the arrow it left.


func _init(avatar: Gen3PlayerAvatar, trick_house: bool) -> void:
	_avatar = avatar
	_objects = avatar.objects
	_first = FIRST[int(trick_house)]


func _arrow(template: Dictionary) -> int: # The arrow tile under a template, or -1.
	var at: Vector2i = Vector2i(int(template["x"]), int(template["y"])) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	return _objects.camera.grid.metatile_id_at(at.x, at.y) - _first


func move(color: int) -> Dictionary: # `MoveRotatingTileObjects`: slot to movement bytes, and `last` for `VAR_RESULT`.
	var out: Dictionary = {"last": 0, "movements": {}}
	for template: Dictionary in _objects.templates:
		var tile: int = _arrow(template)
		if tile < 0 or tile / ROW >= COLORS or tile / ROW != color or tile % ROW >= ARROWS.size():
			continue
		var arrow: int = tile % ROW
		var step: Vector2i = Gen3FieldCamera.DIRECTIONS[ARROWS[arrow]]
		_objects.set_template_coords(int(template["local_id"]), Vector2i(int(template["x"]), int(template["y"])) + step)
		var slot: int = _slot(template)
		if slot < 0:
			_turn_template(template, _arrow(template) % ROW - arrow)
			continue
		_moved.append([template, arrow])
		out["last"] = int(template["local_id"])
		out["movements"][slot] = PackedByteArray([LOCK_ANIM, _avatar.action(&"walk_normal", ARROWS[arrow]), UNLOCK_ANIM, Gen3Script.MOVEMENT_STEP_END])
	return out


func turn() -> Dictionary: # `TurnRotatingTileObjects`: everyone carried since the puzzle began turns as their arrow did.
	var out: Dictionary = {}
	for row: Array in _moved:
		var slot: int = _slot(row[0])
		var quarter: int = _turn(_arrow(row[0]) % ROW - int(row[1]))
		if slot < 0 or quarter == 0:
			continue
		var facing: int = ARROWS[posmod(ARROWS.find(_objects.objects[slot].facing) + quarter, ARROWS.size())]
		_objects.set_template_movement_type(int(row[0]["local_id"]), FACE_TYPES[facing])
		out[slot] = PackedByteArray([_avatar.action(&"face", facing), Gen3Script.MOVEMENT_STEP_END])
	return out


static func _turn(difference: int) -> int: # Clockwise 1, counterclockwise -1.
	if difference == -3:
		return 1
	return -1 if difference < 0 or difference == 3 else signi(difference)


func _turn_template(template: Dictionary, difference: int) -> void: # `TurnUnsavedRotatingTileObject`, which tests for a loss before the wrap from Up to Right.
	var quarter: int = -1 if difference == 3 else signi(difference)
	var facing: Variant = FACE_TYPES.find_key(int(template["movement_type"]))
	if facing != null:
		_objects.set_template_movement_type(int(template["local_id"]), FACE_TYPES[ARROWS[posmod(ARROWS.find(facing) + quarter, ARROWS.size())]])


func _slot(template: Dictionary) -> int:
	var object: Gen3ObjectEvents.ObjectEvent = _objects.by_identity(int(template["local_id"]), _objects.camera.number, _objects.camera.group)
	return _objects.objects.find(object) if object != null else -1
