class_name Gen4ObjectAction
extends RefCounted
## The movement actions (`unk_020655F4.c`, `gMovementActionFuncs`): what a script's movement list, the pad and the
## movement types all tell an object to do. An action runs a few of its steps a frame, until one of them waits.

enum Kind { FACE, WALK, SPOT, JUMP, UNEVEN, DELAY, RISE, FALL, STATUS, EMOTE, BOW, REVEAL, HOLD, DRIFT, CLIMB }

const NONE: int = 0xFF
const LIST_END: int = 0xFE

const FACE: int = 0
const WALK_SLOWER: int = 4
const WALK_SLOW: int = 8
const WALK: int = 12
const WALK_FAST: int = 16
const WALK_FASTER: int = 20
const SPOT_SLOW: int = 28
const SPOT: int = 32
const SPOT_FAST: int = 36
const SPOT_FASTER: int = 40
const JUMP_ON_SPOT_FAST: int = 48
const JUMP: int = 52
const JUMP_FAR: int = 56
const HIDE: int = 69
const SHOW: int = 70
const PAUSE: int = 73 ## Its animation.
const RESUME: int = 74
const EXCLAIM: int = 75
const GEAR_THREE: int = 76
const GEAR_FOUR: int = 80
const RUN: int = 88
const RAMP_SLOW_WEST: int = 92
const RAMP_WEST: int = 94
const REVEAL_TRAINER: int = 101
const JUMP_TWICE: int = 117

const SOUND_JUMP: StringName = &"SEQ_SE_DP_DANSA"
const SOUND_LAND: StringName = &"SEQ_SE_PL_SUTYA2"
const HEIGHTS: Array[int] = [4, 6, 8, 10, 11, 12, 12, 12, 11, 10, 9, 8, 6, 4, 0, 0] ## `sJumpHeights_High`
const LOW_HEIGHTS: Array[int] = [0, 2, 3, 4, 5, 6, 6, 6, 5, 5, 4, 3, 2, 0, 0, 0]
const UNEVEN: Dictionary[int, Array] = { ## `sStepSizes_*`, by frames.
	3: [0x5000, 0x6000, 0x5000], 6: [0x2000, 0x3000, 0x3000, 0x2000, 0x3000, 0x3000],
	7: [0x2500, 0x2480, 0x2480, 0x2480, 0x2480, 0x2480, 0x2480],
	12: [0x1000, 0x1000, 0x2000, 0x1000, 0x1000, 0x2000, 0x1000, 0x1000, 0x2000, 0x1000, 0x1000, 0x2000], ## Generation 5's.
}

## `[first action, how many, kind, distance a frame, frames, pace, height a frame]`. A run of four goes north,
## south, west and east; the two ramp jumps only go west and east.
const RUNS: Array[Array] = [
	[0, 4, Kind.FACE, 0, 0, 0, 0], [4, 4, Kind.WALK, 0x800, 32, 1, 0], [8, 4, Kind.WALK, 0x1000, 16, 2, 0],
	[12, 4, Kind.WALK, 0x2000, 8, 3, 0], [16, 4, Kind.WALK, 0x4000, 4, 4, 0], [20, 4, Kind.WALK, 0x8000, 2, 5, 0],
	[24, 4, Kind.SPOT, 0, 32, 1, 0], [28, 4, Kind.SPOT, 0, 16, 2, 0], [32, 4, Kind.SPOT, 0, 8, 3, 0], [36, 4, Kind.SPOT, 0, 4, 4, 0],
	[40, 4, Kind.SPOT, 0, 2, 5, 0], [44, 4, Kind.JUMP, 0, 16, 2, 0x100], [48, 4, Kind.JUMP, 0, 8, 3, 0x200],
	[52, 4, Kind.JUMP, 0x2000, 8, 3, 0x200], [56, 4, Kind.JUMP, 0x2000, 16, 3, 0x100],
	[60, 1, Kind.DELAY, 0, 1, 0, 0], [61, 1, Kind.DELAY, 0, 2, 0, 0], [62, 1, Kind.DELAY, 0, 4, 0, 0], [63, 1, Kind.DELAY, 0, 8, 0, 0],
	[64, 1, Kind.DELAY, 0, 15, 0, 0], [65, 1, Kind.DELAY, 0, 16, 0, 0], [66, 1, Kind.DELAY, 0, 32, 0, 0],
	[67, 1, Kind.RISE, 0, 0, 0, 0], [68, 1, Kind.FALL, 0, 0, 0, 0], [69, 6, Kind.STATUS, 0, 0, 0, 0], [75, 1, Kind.EMOTE, 0, 0, 0, 0],
	[76, 4, Kind.UNEVEN, 0, 6, 6, 0], [80, 4, Kind.UNEVEN, 0, 3, 7, 0], [84, 4, Kind.WALK, 0x10000, 1, 0, 0], [88, 4, Kind.WALK, 0x4000, 4, 9, 0],
	[92, 2, Kind.JUMP, 0x1000, 16, 9, 0xF0], [94, 2, Kind.JUMP, 0x4000, 12, 10, 0x140], [96, 4, Kind.UNEVEN, 0, 7, 8, 0],
	[100, 1, Kind.BOW, 0, 8, 9, 0], [101, 1, Kind.REVEAL, 0, 0, 0, 0], [102, 1, Kind.HOLD, 0, 21, 0, 0], [103, 1, Kind.EMOTE, 1, 0, 0, 0],
	[104, 1, Kind.HOLD, 0, 21, 1, 0], [153, 1, Kind.EMOTE, 0, 3, 0, 0],
]

## The Distortion World's own (`sub_02066824`, `sub_02066F88`): `[first, step, frames, pace]` over [constant DRIFT_WAYS],
## and `[first, step, frames, pace]` of the leaps between two walls.
const DRIFTS: Array[Array] = [[105, 0x2000, 8, 3, 0], [121, 0x4000, 4, 9, 0], [145, 0x4000, 4, 4, 8], [149, 0x8000, 2, 5, 8]]
const DRIFT_WAYS: Array[Array] = [ ## `[axis, sign, facing, moving]`
	[1, 1, 2, 0], [1, -1, 3, 1], [2, 1, 1, 2], [2, -1, 0, 3], [1, 1, 3, 0], [1, -1, 2, 1], [2, -1, 0, 2], [2, 1, 1, 2],
	[2, 1, 1, 0], [2, -1, 0, 1], [0, -1, 3, 2], [0, 1, 2, 3],
]

## HeartGold's hopping Pokémon (`sub_020632B0`): `[facing, frames, squares x, y, z]` after each other.
const HOPS: Dictionary[int, Array] = {
	105: [[1, 15, 0, 1, 5], [3, 12, 4, 0, 0], [0, 15, 0, 0, -5], [0, 9, -2, 0, -3], [2, 12, -4, 1, -4]],
	106: [[3, 6, 2, 1, 0], [1, 12, -1, 0, 5], [2, 6, -3, 0, 0], [2, 9, -3, 0, 0]],
	107: [[3, 6, 3, 1, -1], [1, 9, 0, 0, 4], [2, 12, -4, 0, 0], [0, 6, 0, -1, -4], [0, 9, 1, 1, -3], [3, 9, 3, 0, 0], [1, 12, 0, 0, 4]],
	108: [[1, 9, 2, 1, 5], [1, 12, 1, 0, 5]],
	109: [[3, 6, 3, 1, -1], [1, 9, 0, 0, 4], [2, 12, -4, 0, 0], [0, 6, 0, -1, -4], [0, 9, 1, 1, -3], [3, 9, 3, 0, 0], [1, 12, 0, 0, 5]],
	110: [[1, 9, 2, 1, 4], [1, 12, 1, 0, 5]],
	111: [[1, 6, 0, 0, 2], [3, 6, 2, 0, 0], [3, 9, 3, 0, 0], [1, 6, 0, 0, 2], [1, 6, 0, 0, 2], [2, 9, -3, 0, 0], [2, 9, -3, 0, 0],
		[0, 6, 0, 0, -2], [0, 9, 0, 0, -3], [1, 9, 3, 0, 1]],
	112: [[3, 9, 4, 0, 0], [3, 9, 4, 0, 0], [3, 9, 4, 0, 0]],
}
const RISE_SPEED: int = 0x10000
const RISE_TOP: int = 0x140000
const EMOTE_FRAMES: int = 36 ## Six to come out, thirty to be read.

static var _rows: Dictionary[int, Array] = {}

var jump_sound: StringName = SOUND_JUMP
var land_sound: StringName = SOUND_LAND
var _ground: Gen4FieldGround
var _notes: Array[Dictionary]
var _hops: bool = false


func _init(ground: Gen4FieldGround, notes: Array[Dictionary], family: StringName) -> void:
	_ground = ground
	_notes = notes
	_hops = family == &"heartgold"
	if _rows.is_empty():
		_fill()


static func _fill() -> void:
	for run: Array in RUNS:
		for index: int in int(run[1]):
			var way: int = index + 2 if run[1] == 2 else index
			_rows[int(run[0]) + index] = [run[2], way, run[3], run[4], run[5], run[6]]
	for index: int in 4:
		_rows[JUMP_TWICE + index] = [Kind.JUMP, index, 0x2000, 24, 3, 0xA0]
	for run: Array in DRIFTS:
		for index: int in DRIFT_WAYS.size() - int(run[4]):
			_rows[int(run[0]) + index] = [Kind.DRIFT, index + int(run[4]), run[1], run[2], run[3], 0]
	for index: int in DRIFT_WAYS.size():
		_rows[133 + index] = [Kind.CLIMB, index, 0x2000, 8, 3, 0x200]


static func towards(way: int, action: int) -> int: ## `MovementAction_TurnActionTowardsDir`, for the first action of a run.
	return action + maxi(way, 0)


static func way_of(action: int) -> int: ## `MovementAction_GetDirFromAction`
	for run: Array in RUNS:
		if run[1] == 4 and action >= int(run[0]) and action < int(run[0]) + 4:
			return action - int(run[0])
	return action - JUMP_TWICE if action >= JUMP_TWICE and action < JUMP_TWICE + 4 else Gen4Object.NO_WAY


func run(who: Gen4Object) -> void: ## `MapObject_DoMovementAction`
	while who.action != NONE and _step(who):
		pass


## `sub_020658DC`: runs what the movement type wanted, and says once whether it is over.
func run_own(who: Gen4Object) -> bool:
	run(who)
	if not who.done:
		return false
	who.done = false
	who.action = NONE
	who.action_step = 0
	return true


func _step(who: Gen4Object) -> bool:
	if _hops and HOPS.has(who.action):
		return _hop(who, HOPS[who.action])
	var row: Array = _row(who.action)
	if row.is_empty() or row[0] == Kind.FACE:
		if not row.is_empty():
			who.face(row[1])
			who.set_pace(Gen4Object.Pace.STILL)
			who.stay()
		who.done = true
		return false
	if who.action_step == 0:
		who.work.fill(0)
		who.action_step = 1
		return _begin(who, row)
	if who.action_step == 1:
		return _go_on(who, row)
	who.done = true
	return false


func _row(action: int) -> Array: ## Its kind, way, distance a frame, frames, pace and height a frame.
	return _rows.get(action, [])


func _begin(who: Gen4Object, row: Array) -> bool:
	who.work[0] = row[3]
	match int(row[0]):
		Kind.WALK, Kind.UNEVEN:
			_set_off(who, row[1], row[4])
		Kind.SPOT:
			who.work[0] += 1
			who.face(row[1])
			who.set_pace(row[4])
			who.stay()
		Kind.JUMP:
			_leave_ground(who, row)
		Kind.DRIFT, Kind.CLIMB:
			_drift_off(who, row)
		Kind.STATUS:
			_set_status(who)
			who.action_step = 2
		Kind.FALL:
			who.work[1] = RISE_TOP
		Kind.EMOTE:
			who.work[0] += EMOTE_FRAMES
			_notes.append({"kind": "emote", "object": who, "emote": row[2]})
			return false
		Kind.REVEAL:
			who.disguise = -1
			who.no_shadow = false
			who.starts = true
			who.leaps = true
			_notes.append({"kind": "field_effect", "effect": "reveal", "object": who})
			return false
		Kind.BOW, Kind.HOLD:
			who.set_pace(row[4])
			return false
	return true


func _set_off(who: Gen4Object, way: int, pace: int) -> void:
	who.step_towards(way)
	who.turn(way)
	who.set_pace(pace)
	who.starts = true


func _leave_ground(who: Gen4Object, row: Array) -> void:
	if row[2] == 0:
		who.stay()
	else:
		who.step_towards(row[1])
	who.turn(row[1])
	who.set_pace(row[4])
	who.starts = true
	who.leaps = true
	if who.action < JUMP_TWICE:
		_sound(jump_sound)


func _drift_off(who: Gen4Object, row: Array) -> void:
	var way: Array = DRIFT_WAYS[row[1]]
	who.face(way[2])
	who.moving = way[3]
	who.set_pace(row[4])
	who.starts = true
	who.before = who.tile
	who.tile[way[0]] += int(way[1]) * (2 if way[0] == 1 else 1)


func _set_status(who: Gen4Object) -> void:
	match who.action:
		HIDE:
			who.hidden = true
		SHOW:
			who.hidden = false
		71:
			who.way_locked = true
		72:
			who.way_locked = false
		PAUSE:
			who.frozen = true
		RESUME:
			who.frozen = false


func _go_on(who: Gen4Object, row: Array) -> bool:
	match int(row[0]):
		Kind.WALK, Kind.UNEVEN:
			var sizes: Array = UNEVEN.get(row[3], []) if row[0] == Kind.UNEVEN else []
			_advance(who, row[1], int(row[2]) if sizes.is_empty() else int(sizes[who.work[1]]))
			who.work[1] += 1
			return _count_down(who)
		Kind.SPOT:
			return _count_down(who, false)
		Kind.JUMP:
			return _fly(who, row)
		Kind.DRIFT, Kind.CLIMB:
			return _drift(who, row)
		Kind.DELAY:
			who.work[0] -= 1
			if who.work[0] >= 0:
				return false
			who.action_step = 2
			return true
		Kind.RISE, Kind.FALL:
			return _lift(who, RISE_SPEED if row[0] == Kind.RISE else -RISE_SPEED)
		Kind.REVEAL:
			return _spring_out(who)
	return _wait(who, row)


func _advance(who: Gen4Object, way: int, distance: int) -> void:
	var by: Vector2i = Gen4Object.STEPS[way] * distance
	who.position += Vector3i(by.x, 0, by.y)
	who.find_ground(_ground)


func _count_down(who: Gen4Object, arrives: bool = true) -> bool:
	who.work[0] -= 1
	if who.work[0] > 0:
		return false
	if arrives:
		_arrive(who)
	who.set_pace(Gen4Object.Pace.STILL)
	who.done = true
	who.action_step = 2
	return true


func _arrive(who: Gen4Object) -> void:
	who.ends = true
	who.stay()


func _fly(who: Gen4Object, row: Array) -> bool:
	if row[2] != 0:
		_advance(who, row[1], row[2])
		if who.work[1] >= Gen4FieldGround.TILE:
			who.work[1] = 0
			who.step_towards(row[1])
			who.starts = true
		who.work[1] += row[2]
	who.work[2] = mini(who.work[2] + int(row[5]), 0xF00)
	who.jump.y = HEIGHTS[who.work[2] >> 8] * Gen4Object.UNIT
	return _land(who)


func _land(who: Gen4Object) -> bool:
	if who.work[0] > 1:
		who.work[0] -= 1
		return false
	who.jump = Vector3i.ZERO
	who.lands = true
	_sound(land_sound)
	return _count_down(who)


func _drift(who: Gen4Object, row: Array) -> bool:
	var way: Array = DRIFT_WAYS[row[1]]
	who.position[way[0]] += int(way[1]) * int(row[2])
	if row[0] == Kind.DRIFT:
		return _count_down(who)
	who.work[2] = mini(who.work[2] + int(row[5]), 0xF00)
	who.jump.y = LOW_HEIGHTS[who.work[2] >> 8] * Gen4Object.UNIT
	return _land(who)


func _lift(who: Gen4Object, by: int) -> bool:
	who.work[1] = maxi(who.work[1] + by, 0)
	who.jump.y = who.work[1]
	if by > 0 and who.work[1] < RISE_TOP or by < 0 and who.work[1] > 0:
		return false
	who.action_step = 2
	return true


func _spring_out(who: Gen4Object) -> bool:
	who.jump.y = HEIGHTS[who.work[1]] * Gen4Object.UNIT
	who.work[1] += 2
	if who.work[1] < HEIGHTS.size():
		return false
	who.jump = Vector3i.ZERO
	who.ends = true
	who.lands = true
	who.done = true
	who.action_step = 2
	return true


func _wait(who: Gen4Object, row: Array) -> bool:
	who.work[0] -= 1
	if who.work[0] > 0:
		return false
	if row[0] == Kind.BOW:
		who.face(Gen4Object.Way.SOUTH)
	if row[0] != Kind.EMOTE:
		who.set_pace(Gen4Object.Pace.STILL)
	who.action_step = 2
	return row[0] == Kind.EMOTE


## One hop after the other: `work` holds the frames left, the frames done and where the hop left the ground.
func _hop(who: Gen4Object, hops: Array) -> bool:
	var index: int = who.action_step / 2
	if index >= hops.size():
		who.done = true
		return false
	var hop: Array = hops[index]
	if who.action_step % 2 == 0:
		who.work = PackedInt32Array([hop[1], 0, who.position.x, who.position.y, who.position.z, who.position.y])
		who.stay()
		who.starts = true
		who.leaps = true
		who.face(hop[0])
		who.set_pace(Gen4Object.Pace.NORMAL)
		who.action_step += 1
		_sound(jump_sound)
		return true
	var way := Vector3i(int(hop[2]), int(hop[3]), int(hop[4])) * Gen4FieldGround.TILE
	var from := Vector3i(who.work[2], who.work[3], who.work[4])
	who.position = Vector3i(from.x + way.x * who.work[1] / int(hop[1]), who.work[5], from.z + way.z * who.work[1] / int(hop[1]))
	who.find_ground(_ground)
	who.work[5] = who.position.y
	var arc: int = roundi(sin(PI * who.work[1] / float(hop[1])) * Gen4FieldGround.TILE)
	who.jump.y = from.y + way.y * who.work[1] / int(hop[1]) + arc - who.position.y
	who.work[1] += 1
	if who.work[1] < int(hop[1]):
		return false
	who.jump = Vector3i.ZERO
	who.tile += Vector3i(int(hop[2]), int(hop[3]), int(hop[4]))
	who.position = from + way
	who.find_ground(_ground)
	who.stay()
	who.ends = true
	who.lands = true
	who.set_pace(Gen4Object.Pace.STILL)
	who.action_step += 1
	_sound(land_sound)
	return false


func _sound(name: StringName) -> void:
	_notes.append({"kind": "sound", "id": name})
