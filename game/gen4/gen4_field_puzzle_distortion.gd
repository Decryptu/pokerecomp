class_name Gen4FieldPuzzleDistortion
extends Gen4FieldPuzzle
## Platinum's Distortion World (`ov9_02249960.c`). Its floors lie on top of each other in one space; the one the player
## is on and the one below are there, and they change while something carries the player. What walks, floats, rides,
## falls or happens there has a class each, which asks this one for the floors, the flags and the camera.

const Way := Gen4Object.Way

enum When { ALWAYS, NOT_PUZZLE, PUZZLE, PROGRESS, PROGRESS_UP_TO, PROGRESS_FROM, BY_HAND, NOT_SEEN, CYRUS } ## `FLAG_COND_*`

const PROGRESS: int = 16469 ## `VAR_DISTORTION_WORLD_PROGRESS`
const CYRUS_SEEN: int = 16475 ## `VAR_DISTORTION_WORLD_CYRUS_APPEARANCE_STATE`
const STONES: int = 2423 ## `FLAG_DISTORTION_WORLD_STEPPING_STONES`
const PUZZLE_DONE: int = 2477
const GIRATINA_SEEN: int = 2478 ## Two of them.
const CYRUS_BEATEN: int = 10 ## Of [constant PROGRESS].
const GIRATINA_FOUGHT: int = 14

const TOP: int = 573 ## Maps.
const CYRUS_FLOOR: int = 581
const ROOM: int = 582 ## Giratina's.
const DOWN_TO_ROOM := Vector3i(89, 65, 57)
const UP_FROM_ROOM := Vector3i(15, 1, 25)
const DOWN_SCRIPT: int = 2
const UP_SCRIPT: int = 4

const LIFTS_AT_FIRST: int = 0x88 ## Bits of `DIST_WORLD_PLATFORM_FLAG_*`: which lifts are there.
const LIFTS_FROM_BELOW: int = 0x69F ## For whoever comes back from Giratina's room.
const STONES_AT_FIRST: int = 0x7 ## Bits of `DIST_WORLD_PUZZLE_FLAG_*`: all three boulders above.
const STONES_DONE: int = 0x1DC0

const DISTANCE: float = 0x29AEC1 / 4096.0
const ANGLES := Vector3i(-10750, 0, 0) ## In 65536ths of a turn, as all that follows.
const HALF_VIEW: int = 1473
const WIDER: int = 192 ## But in Giratina's room.
const CLIP := Vector2(150, 1700)
const LEAN: int = 256 ## What the angles of the floors and of a save count in.
const EXACT: int = 4096

const GIRL: int = 263 ## Her walking sprite: his is far from it.
const LOOKS: Dictionary[int, int] = { ## The player's sprites, the next of each but the first for a girl.
	Gen4FieldPlayer.Dress.WALK: 212, Gen4FieldPlayer.Dress.SURF: 258, Gen4FieldPlayer.Dress.FIELD_MOVE: 260, Gen4FieldPlayer.Dress.SAVE: 268,
	Gen4FieldPlayer.Dress.WATCH: 270,
}
const LOADING: int = 4 ## Frames that the land of a floor takes.
const EDGES: Array[Vector3i] = [NdsEdgeLines.DARK, Vector3i(4, 3, 7), NdsEdgeLines.DARK] ## `InitEdgeColors`

var data: Gen4FieldPuzzleDistortionData
var walk: Gen4FieldPuzzleDistortionWalk
var props: Gen4FieldPuzzleDistortionProps
var lifts: Gen4FieldPuzzleDistortionLifts
var people: Gen4FieldPuzzleDistortionPeople
var falls: Gen4FieldPuzzleDistortionFalls
var events: Gen4FieldPuzzleDistortionEvents
var sky: Gen4FieldPuzzleDistortionSky
var _floors: Dictionary[int, Gen4FieldPuzzleDistortionFloor] = {}
var _changing: int = 0
var _angles := Vector3i.ZERO ## How far the camera leans now.
var _exact := Vector3i.ZERO
var _each := Vector3i.ZERO
var _left: int = 0


func begin(_how: int) -> void: ## `InitPersistedData`
	kept["new"] = true
	kept["camera"] = [0, 0, 0]
	kept["lifts"] = LIFTS_FROM_BELOW if field.map == CYRUS_FLOOR else LIFTS_AT_FIRST
	kept["puzzle"] = STONES_DONE if field.state.flag(PUZZLE_DONE) else STONES_AT_FIRST


func enter() -> void: ## `DistWorld_DynamicMapFeaturesInit`
	data = Gen4FieldPuzzleDistortionData.new(field.files)
	walk = Gen4FieldPuzzleDistortionWalk.new(field)
	props = Gen4FieldPuzzleDistortionProps.new(field, data)
	lifts = Gen4FieldPuzzleDistortionLifts.new(self)
	people = Gen4FieldPuzzleDistortionPeople.new(self)
	falls = Gen4FieldPuzzleDistortionFalls.new(self)
	events = Gen4FieldPuzzleDistortionEvents.new(self)
	var fresh: bool = kept.get("new", false)
	var there: int = data.below(field.map)
	_place_player(fresh, there)
	_angles = _kept_angles()
	field.put({
		"kind": "camera_lean", "angles": Vector3(ANGLES + _angles), "distance": DISTANCE, "clip": CLIP,
		"half_view": HALF_VIEW + (0 if field.map == ROOM else WIDER),
	})
	field.put({"kind": "edges", "colours": EDGES})
	sky = Gen4FieldPuzzleDistortionSky.new(field, field.map == ROOM, progress())
	if fresh:
		kept["hidden"] = unseen(field.map)
	_show(field.map, int(kept["hidden"]), true)
	_show(there, unseen(there), true)
	lifts.enter(fresh)
	people.sort()
	kept["new"] = false


func _place_player(fresh: bool, below: int) -> void:
	var body: Gen4Object = field.player.body
	if not fresh: ## The ground found another height for whoever is on a wall.
		body.put(Vector3i(body.tile.x, int(field.state.place["y"]), body.tile.z), body.facing)
	elif below != Gen4FieldPuzzleDistortionData.NOWHERE:
		body.put(Vector3i(body.tile.x, (floor_of(field.map).corner.y + 1) * 2, body.tile.z), body.facing)
	field.player.looks = LOOKS.duplicate()
	if field.state.gender == 1:
		field.player.looks[Gen4FieldPlayer.Dress.WALK] = GIRL - 1
	field.player.dress()
	walk.enter(floor_of(field.map), -1 if fresh else int(kept["slab"]))


func leave() -> void:
	if walk == null:
		return
	walk.leave()
	field.player.looks = {}
	field.player.dress()
	sky.leave()
	for part: Object in [lifts, people, falls, events]:
		part.call(&"leave")


func come_back() -> void: ## All of it is made again after a battle: whoever and whatever has its time now is there.
	lean(_kept_angles() / LEAN, 1)
	people.bring(field.map)
	props.stand(field.map, _standing(field.map))
	sky = Gen4FieldPuzzleDistortionSky.new(field, field.map == ROOM, progress())


func step() -> void:
	if walk == null:
		return
	walk.step()
	kept["slab"] = walk.slab
	_move_camera()
	lifts.step()
	props.step()
	sky.step()


func floor_of(map: int) -> Gen4FieldPuzzleDistortionFloor: ## Null for a map that is none.
	if not _floors.has(map):
		_floors[map] = Gen4FieldPuzzleDistortionFloor.open(field.files, map)
	return _floors[map]


func unseen(map: int) -> int: ## A bit for each group of ghosts that is not there at first.
	return 0 if floor_of(map) == null else ~floor_of(map).shown & 0xFFFFFFFF


func _standing(map: int) -> Array[Dictionary]:
	return data.props(map).filter(func(row: Dictionary) -> bool: return holds(row.when, row.value))


func holds(when: int, value: int) -> bool: ## `CheckFlagCondition`
	match when:
		When.ALWAYS:
			return true
		When.NOT_PUZZLE:
			return not has(&"puzzle", value)
		When.PUZZLE:
			return has(&"puzzle", value)
		When.PROGRESS:
			return progress() == value
		When.PROGRESS_UP_TO:
			return progress() <= value
		When.PROGRESS_FROM:
			return progress() >= value
		When.NOT_SEEN:
			return not field.state.flag(GIRATINA_SEEN + value)
		When.CYRUS:
			return field.state.variable(CYRUS_SEEN) == value
	return false


func progress() -> int:
	return field.state.variable(PROGRESS)


func has(what: StringName, bit: int) -> bool: ## `lifts` or `puzzle`
	return int(kept[what]) >> bit & 1 != 0


func note(what: StringName, bit: int, on: bool) -> void:
	kept[what] = int(kept[what]) | 1 << bit if on else int(kept[what]) & ~(1 << bit)


func show_group(group: int, shown: bool) -> void:
	props.show_group(field.map, group, shown)
	kept["hidden"] = props.hidden(field.map)


func on_idle() -> bool:
	return events.goes_on()


func on_step() -> bool: ## `DistWorld_HandlePlayerPositionChanged`
	var at: Vector3i = walk.square()
	return lifts.board(at) or events.happens(at) or _goes_through(at)


func on_push(way: int) -> bool: ## `DistWorld_CheckMapTransition`
	var at: Vector3i = walk.square()
	return way == field.player.body.facing and at in [DOWN_TO_ROOM, UP_FROM_ROOM] and _goes_through(at)


func _goes_through(at: Vector3i) -> bool: ## Between Cyrus's floor and Giratina's room.
	var way: int = field.player.body.facing
	if field.map == CYRUS_FLOOR and way == Way.NORTH and progress() >= CYRUS_BEATEN and at in [DOWN_TO_ROOM, DOWN_TO_ROOM + Vector3i.FORWARD]:
		field.run_script(DOWN_SCRIPT)
		return true
	if field.map == ROOM and way == Way.SOUTH and at in [UP_FROM_ROOM, UP_FROM_ROOM + Vector3i.BACK]:
		field.run_script(UP_SCRIPT)
		return true
	return false


func on_way(way: int) -> bool: ## `DistWorld_HandlePlayerMoved`
	var at: Vector3i = walk.square()
	var on: Gen4FieldPuzzleDistortionFloor = floor_of(field.map)
	if field.player.heading() == way or field.player.move_state == Gen4FieldPlayer.Move.MOVING:
		for row: Dictionary in on.triggers:
			if row.way == way and Gen4FieldPuzzleDistortionFloor.holds(row, at):
				show_group(row.group, row.shows)
	var leans: Dictionary = Gen4FieldPuzzleDistortionFloor.found(on.leans, at, way)
	if not leans.is_empty():
		lean(leans.angles, leans.steps)
	var leap: Dictionary = Gen4FieldPuzzleDistortionFloor.found(on.leaps, at, way)
	if not leap.is_empty():
		field.run_task(walk.leap.bind(leap))
		return true
	return falls.begins(at, way)


func stops(x: int, z: int, _height: int) -> int: ## `DistWorld_DynamicMapFeaturesCheckCollision`
	var shut: Vector3i = UP_FROM_ROOM + Vector3i.BACK if field.map == ROOM else DOWN_TO_ROOM + Vector3i.FORWARD
	return SHUT if field.map in [ROOM, CYRUS_FLOOR] and x == shut.x and z == shut.z else UNSAID


func refuses(to: Vector3i, way: int) -> bool: ## `DistWorld_IsBlockedByCynthia`
	return field.map == ROOM and progress() == GIRATINA_FOUGHT and to.x == 15 and to.z == 15 and way == Way.SOUTH


func _kept_angles() -> Vector3i:
	var angles: Array = kept["camera"]
	return Vector3i(int(angles[0]), int(angles[1]), int(angles[2])) * LEAN


func lean(to: Vector3i, steps: int) -> void: ## `DoCameraTransition`, the short way round.
	kept["camera"] = [to.x, to.y, to.z]
	_left = 0 if _angles == to * LEAN else steps
	_exact = _angles * EXACT
	for axis: int in 3:
		_each[axis] = wrapi(to[axis] * LEAN - _angles[axis], -0x8000, 0x8000) * EXACT / steps


func _move_camera() -> void: ## `CameraTransitionTask`
	if _left == 0:
		return
	_left -= 1
	_exact += _each
	_angles = _kept_angles() if _left == 0 else _exact / EXACT
	field.put({"kind": "camera_lean", "angles": Vector3(ANGLES + _angles)})


func _show(map: int, hidden: int, at_once: bool = false) -> void: ## A floor and all that is on it but its lifts.
	var on: Gen4FieldPuzzleDistortionFloor = floor_of(map)
	if on == null:
		return
	var lands: Gen4Matrix = Gen4Matrix.parse(field.files.member(&"map_matrix", field.header_of(map).matrix))
	field.put({"kind": "floor_show", "map": map, "lands": lands, "at": Vector3(on.corner), "at_once": at_once})
	props.raise(on, hidden)
	props.stand(map, _standing(map))
	people.bring(map)


func _hide(map: int) -> void:
	if floor_of(map) == null:
		return
	field.put({"kind": "floor_hide", "map": map})
	props.drop(map)
	lifts.drop(map)
	people.drop(map)
	_floors.erase(map)


## `Task_LoadFloor`, beside whatever carries the player to the floor above or below: the one they leave goes, or the one
## under it, and they are on the next at once; the land that comes takes some frames more.
func change_floor(down: bool) -> void:
	var from: int = field.map
	var to: int = data.below(from) if down else data.above(from)
	_changing += 1
	_hide(from if down else data.below(from))
	await field.passed
	field.loader.change_floor(to)
	kept["hidden"] = props.hidden(to)
	walk.enter_floor(floor_of(to))
	await field.go_on(LOADING)
	var other: int = data.below(to) if down else to
	_show(other, unseen(other))
	lifts.bring(other)
	if not down:
		kept["hidden"] = unseen(to)
	people.sort()
	_changing -= 1


func changing() -> bool: ## `IsFloorLoaderActive`
	return _changing > 0


func told(what: StringName, value: int) -> void: ## By the scripts.
	match what:
		&"shadow":
			events.shadow(value)
		&"shadow_ends":
			props.end_shadow()
		&"add":
			people.add(field.map, value)
		&"delete":
			people.remove(value)
		&"camera": ## `DistWorld_ResetPersistedCameraAngles`
			kept["camera"] = [0, 0, 0]
