class_name Gen3StepCallback
extends RefCounted # field_tasks.c's `Task_RunPerStepCallback`: the floor that answers the player's steps, chosen by `setstepcallback` until the map changes.

enum Kind { NONE, ASH, FORTREE_BRIDGE, PACIFIDLOG_BRIDGE, ICE, TRUCK, SECRET_BASE, CRACKED_FLOOR }

const LOG_ENDS: Dictionary = {0x74: Vector2i.DOWN, 0x75: Vector2i.UP, 0x76: Vector2i.RIGHT, 0x77: Vector2i.LEFT} # Each half's behavior and where its other half lies.
const LOG_FLOATING: Dictionary = {0x74: 0x258, 0x75: 0x260, 0x76: 0x250, 0x77: 0x251}
const LOG_HALF: Dictionary = {0x74: 0x259, 0x75: 0x261, 0x76: 0x252, 0x77: 0x253}
const LOG_SUNK: Dictionary = {0x74: 0x25A, 0x75: 0x262, 0x76: 0x254, 0x77: 0x255}
const BRIDGES: Dictionary = {0x24E: 0x24F, 0x256: 0x257} # Raised to lowered.
const FORTREE_BRIDGE: int = 0x78
const THIN_ICE: int = 0x26
const CRACKED_ICE: int = 0x27
const ASH_GRASS: int = 0x24
const CRACKED_FLOOR: int = 0xD2
const CRACKED_FLOOR_HOLE: int = 0x66
const VAR_ICE_STEPS: Dictionary = {&"ruby": 0x4022, &"firered": 0x4030, &"emerald": 0x4022}
const VAR_ASH: int = 0x4048
const SOOT_SACK: int = 0x10E
const ICE_ROWS: Dictionary = {6: 1, 7: 2, 8: 3, 9: 4, 12: 5, 13: 6, 14: 7, 17: 8, 18: 9, 19: 10} # Sootopolis Gym's rows and the temp var that remembers each.
const ICE_LEFT: int = 3
const ICE_RIGHT: int = 13
const ICE_TILES: Dictionary = {false: [0x20E, 0x206], true: [0x35A, 0x35B]} # Cracked and broken, by whether this is FireRed's Icefall Cave.
const ICE_DELAY: int = 5
const LOG_DELAY: int = 8
const FLOOR_DELAY: int = 3
const BALLOON: int = 0xB8 # A secret base's balloons and mud ball, each by its tile's sound, and its breakable door.
const BALLOONS: Dictionary = {0x338: "balloon_red", 0x33C: "balloon_blue", 0x340: "balloon_yellow", 0x228: "mud_ball"}
const BALLOON_FRAMES: int = 7
const DOOR: int = 0xBE
const DOOR_FRAMES: int = 8
const BROKEN_DOOR: Array[int] = [0x276, 0x26E]
const BOUNCE_FRAMES: int = 16
const NOWHERE := Vector2i(-1, -1)

var kind: Kind = Kind.NONE
var _avatar: Gen3PlayerAvatar
var _engine: StringName
var _at := NOWHERE
var _marked := NOWHERE
var _delay: int = 0
var _breaking: bool = false
var _holes: Dictionary = {}
var _broken: Array[Dictionary] = [] # Balloons and doors on their way: `at`, `clock`, and a balloon's first `tile`.
var _requests: Array = []


func _init(avatar: Gen3PlayerAvatar, engine: StringName) -> void:
	_avatar = avatar
	_engine = engine


func activate(id: int) -> void: # `ActivatePerStepCallback`.
	kind = id as Kind if id < Kind.size() else Kind.NONE
	_at = NOWHERE
	_delay = 0
	_holes = {}
	_broken = []


func step(requests: Array) -> void: # One frame, with the cell the player is on or walking to.
	_requests = requests
	var at: Vector2i = _avatar.object().current
	var from: Vector2i = _at
	var moved: bool = at != from
	_at = at
	match kind:
		Kind.ASH: _ash(at, moved)
		Kind.FORTREE_BRIDGE: _bridge(at, from, moved)
		Kind.PACIFIDLOG_BRIDGE: _logs(at, from, moved)
		Kind.ICE: _ice(at, moved and from != NOWHERE)
		Kind.SECRET_BASE: _base(at, moved and from != NOWHERE)
		Kind.CRACKED_FLOOR: _floor(at, moved)


func _behavior(cell: Vector2i) -> int:
	return _avatar.objects.camera.grid.behavior_at(cell.x, cell.y) & 0xFF


func _put(cell: Vector2i, metatile: int) -> void:
	_avatar.objects.camera.grid.set_metatile_id(cell.x, cell.y, metatile)
	if _requests.is_empty() or _requests.back()["kind"] != "redraw_map":
		_requests.append({"kind": "redraw_map"})


func _sound(name: String) -> void:
	_requests.append({"kind": "sound", "name": name})


func _ash(at: Vector2i, moved: bool) -> void:
	if not moved or _behavior(at) != ASH_GRASS:
		return
	var fallarbor: bool = _avatar.objects.camera.grid.metatile_id_at(at.x, at.y) == 0x20A
	_avatar.objects.start_ash(_avatar.object(), 0x212 if fallarbor else 0x206, _requests)
	var events: Gen3EventData = _avatar.objects.events
	if events.bag != null and events.bag.has(SOOT_SACK, 1):
		events.var_set(VAR_ASH, mini(events.var_get(VAR_ASH) + 1, 9999))


func _bridge(at: Vector2i, from: Vector2i, moved: bool) -> void: # Fortree's planks sink under the player and the last one bounces.
	var above: bool = _avatar.object().current_elevation & 1 == 0
	if moved and from == NOWHERE:
		_plank(at, true, above)
	elif moved:
		var left: bool = _behavior(from) == FORTREE_BRIDGE
		if above and (left or _behavior(at) == FORTREE_BRIDGE):
			_sound("bridge_walk")
		if left:
			_plank(from, false, above)
			_plank(at, true, above)
			_marked = from
			_delay = BOUNCE_FRAMES
	if _delay > 0:
		_delay -= 1
		if _delay % 7 == 4:
			_plank(_marked, true, above)
		elif _delay % 7 == 3:
			_plank(_marked, false, above)


func _plank(cell: Vector2i, lower: bool, above: bool) -> void:
	if not above or cell == _at and not lower:
		return
	var tile: int = _avatar.objects.camera.grid.metatile_id_at(cell.x, cell.y)
	if lower and BRIDGES.has(tile):
		_put(cell, BRIDGES[tile])
	elif not lower and BRIDGES.find_key(tile) != null:
		_put(cell, BRIDGES.find_key(tile))


func _log(cell: Vector2i, tiles: Dictionary) -> void: # Both halves of the log [param cell] is on.
	var half: int = _behavior(cell)
	if not LOG_ENDS.has(half):
		return
	var other: Vector2i = cell + Vector2i(LOG_ENDS[half])
	_put(cell, tiles[half])
	_put(other, tiles[LOG_ENDS.find_key(-Vector2i(LOG_ENDS[half]))])


func _logs(at: Vector2i, from: Vector2i, moved: bool) -> void:
	if moved and from == NOWHERE:
		_log(at, LOG_SUNK)
		return
	if _delay > 0:
		_at = from # The cartridge looks at the player's next step only once these logs have settled.
		_delay -= 1
		if _delay == 0:
			_log(from, LOG_SUNK)
			if _marked != NOWHERE:
				_log(_marked, LOG_FLOATING)
		return
	if not moved:
		return
	var same: bool = at - from == LOG_ENDS.get(_behavior(from), Vector2i.ZERO)
	_marked = NOWHERE if same else from
	if not same:
		_log(from, LOG_HALF)
		_log(at, LOG_HALF)
		_delay = LOG_DELAY
	if LOG_ENDS.has(_behavior(at)):
		_sound("puddle")


func _ice(at: Vector2i, moved: bool) -> void:
	var events: Gen3EventData = _avatar.objects.events
	var icefall: bool = _engine == &"firered"
	if _delay > 0:
		_at = _marked if _marked != NOWHERE else at
		_delay -= 1
		if _delay == 0:
			_sound("ice_break" if _breaking else "ice_crack")
			_put(_marked, ICE_TILES[icefall][int(_breaking)])
			if _breaking and icefall:
				events.var_set(0x4001, 1)
			elif not _breaking:
				_remember(events, _marked - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET, icefall)
		return
	var under: int = _behavior(at)
	if not moved or under not in [THIN_ICE, CRACKED_ICE]:
		return
	_marked = at
	_delay = ICE_DELAY
	_breaking = under == CRACKED_ICE
	if not icefall:
		events.var_set(VAR_ICE_STEPS[_engine], 0 if _breaking else events.var_get(VAR_ICE_STEPS[_engine]) + 1)


static func _remember(events: Gen3EventData, cell: Vector2i, icefall: bool) -> void: # `MarkIcePuzzleCoordVisited`.
	if icefall:
		var index: int = Gen3MapSpecials.ICEFALL_CELLS.find(cell)
		if index >= 0:
			events.flag_set(index + 1)
	elif ICE_ROWS.has(cell.y) and cell.x >= ICE_LEFT and cell.x <= ICE_RIGHT:
		var row: int = 0x4000 + int(ICE_ROWS[cell.y])
		events.var_set(row, events.var_get(row) | 1 << (cell.x - ICE_LEFT))


static func ice_visited(events: Gen3EventData, cell: Vector2i) -> bool: # `IsIcePuzzleCoordVisited`.
	return ICE_ROWS.has(cell.y) and cell.x >= ICE_LEFT and cell.x <= ICE_RIGHT \
		and events.var_get(0x4000 + int(ICE_ROWS[cell.y])) >> (cell.x - ICE_LEFT) & 1 != 0


func _floor(at: Vector2i, moved: bool) -> void: # Two cells at most are giving way at once.
	var events: Gen3EventData = _avatar.objects.events
	for cell: Vector2i in _holes.keys():
		_holes[cell] = int(_holes[cell]) - 1
		if int(_holes[cell]) == 0:
			_holes.erase(cell)
			_put(cell, 0x206 if _avatar.objects.camera.grid.metatile_id_at(cell.x, cell.y) == 0x22F else 0x237)
	var under: int = _behavior(at)
	if under == CRACKED_FLOOR_HOLE:
		events.var_set(VAR_ICE_STEPS[_engine], 0)
	if not moved or under != CRACKED_FLOOR:
		return
	if _avatar.bike.player_speed() != Gen3Bike.Speed.FASTEST:
		events.var_set(VAR_ICE_STEPS[_engine], 0)
	if _holes.size() < 2:
		_holes[at] = FLOOR_DELAY


func _base(at: Vector2i, moved: bool) -> void: # `SecretBasePerStepCallback`.
	_broken = _broken.filter(_break)
	var under: int = _behavior(at) if moved else 0
	if under == BALLOON:
		_broken.append({"at": at, "clock": 0, "tile": _avatar.objects.camera.grid.metatile_id_at(at.x, at.y)})
	elif under == DOOR and _avatar.object().facing == Gen3ObjectEvents.Direction.SOUTH:
		_break_door(at)
	elif under == DOOR:
		_broken.append({"at": at, "clock": 0})


func _break(row: Dictionary) -> bool: # False once it is broken.
	row["clock"] += 1
	if not row.has("tile"):
		if row["clock"] == DOOR_FRAMES:
			_break_door(row["at"])
		return row["clock"] < DOOR_FRAMES
	var stage: int = row["clock"] / BALLOON_FRAMES
	if row["clock"] % BALLOON_FRAMES == 0:
		if stage == 2 and BALLOONS.has(row["tile"]):
			_sound(BALLOONS[row["tile"]])
		_put(row["at"], int(row["tile"]) + stage)
	return stage < 3


func _break_door(at: Vector2i) -> void:
	_sound("breakable_door")
	_put(at, BROKEN_DOOR[0])
	_put(at + Vector2i.UP, BROKEN_DOOR[1])
