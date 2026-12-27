class_name Gen5ActorAction
extends Gen4ObjectAction
## The action commands (`actor_action_command.c`): Generation 4's up to 0x98, but for the poses that a sprite's own
## animations took over, and those that came after. A pace is the cartridge's draw status.

enum Pace { STILL, SLOWER, SLOW, NORMAL, FAST, FASTER, SIX, THREE, SEVEN, TWELVE, POSE_A, POSE_B, POSE_C, POSE_D }
enum More { STAY = 100, POSE, BOB, FLY_OFF, FLY_READY, DASH, REST }

const EMOTE_SOUNDS: Array[StringName] = [&"SEQ_SE_FLD_07", &"SEQ_SE_SYS_62", &"SEQ_SE_SYS_63", &""] ## !, ?, a note and three dots.
const POSE_SOUND: StringName = &"SEQ_SE_FLD_152"
const FLY_SOUND: StringName = &"SEQ_SE_FLD_169"
const POSE_FRAMES: int = 16 ## Of a sprite whose animations nobody told.
const BOBS: Array[int] = [0, 0, 0, 0, 0, 4, 4, 3, 0]
const FLY_AFTER: int = 95
const FLY_TOP: int = 0x80000
const HOVER: int = 0x8000

## As [constant Gen4ObjectAction.RUNS]; a pose has its sound last, and whether it stands still afterwards for a distance.
const LATER: Array[Array] = [
	[88, 4, Kind.WALK, 0x4000, 4, Pace.POSE_A, 0], [92, 2, Kind.JUMP, 0x1000, 16, Pace.SLOW, 0xF0], [94, 2, Kind.JUMP, 0x4000, 12, Pace.NORMAL, 0x140],
	[100, 1, More.POSE, 1, 0, Pace.POSE_A, &""], [102, 1, More.STAY, 0, 40, Pace.SLOWER, 0], [103, 1, Kind.EMOTE, 0, 0, 0, 1],
	[104, 1, More.STAY, 0, 41, Pace.SLOW, 0], [75, 1, Kind.EMOTE, 0, 0, 0, 1], [153, 1, Kind.EMOTE, 0, 0, 0, 1], [154, 1, More.BOB, 0, 0, Pace.SLOWER, 0],
	[155, 4, Kind.WALK, 0x1000, 16, Pace.FASTER, 0], [159, 1, Kind.EMOTE, 1, 0, 0, 1], [160, 1, Kind.EMOTE, 2, 0, 0, 1], [161, 1, Kind.EMOTE, 3, 0, 0, 1],
	[162, 1, More.STAY, 0, 8, Pace.STILL, 0], [163, 4, Kind.UNEVEN, 0, 6, Pace.POSE_B, 0], [167, 4, Kind.UNEVEN, 0, 12, Pace.TWELVE, 0],
	[171, 1, More.STAY, 0, 22, Pace.SLOWER, 0], [172, 1, More.REST, 0, 0, Pace.POSE_A, 0], [174, 1, More.FLY_OFF, 0, 0, Pace.POSE_B, 0],
	[175, 1, More.REST, 0, 0, Pace.POSE_A, 0], [176, 1, More.POSE, 2, 0, Pace.POSE_B, &""], [177, 1, More.POSE, 1, 0, Pace.POSE_A, &""],
	[178, 1, More.POSE, 0, 0, Pace.POSE_B, &""], [179, 1, More.POSE, 0, 0, Pace.POSE_C, &""], [180, 1, More.REST, 1, 0, 0, 0],
	[181, 1, More.POSE, 0, 0, Pace.POSE_A, &""], [182, 1, More.POSE, 1, 0, Pace.POSE_B, &""], [183, 1, More.POSE, 0, 0, Pace.POSE_B, &""],
	[184, 1, More.POSE, 1, 0, Pace.POSE_A, POSE_SOUND], [185, 1, More.POSE, 1, 0, Pace.POSE_B, POSE_SOUND], [186, 1, More.POSE, 1, 0, Pace.POSE_C, &""],
	[187, 1, More.POSE, 0, 0, Pace.POSE_C, &""], [188, 1, More.FLY_READY, 0, 0, Pace.POSE_A, 0], [189, 1, Kind.EMOTE, 0, 0, 0, 0],
	[190, 1, Kind.EMOTE, 2, 0, 0, 0], [191, 1, More.REST, 0, 0, Pace.POSE_A, 0], [192, 1, More.POSE, 0, 0, Pace.POSE_D, &""],
]
const DASH_WEST: int = 173 ## Two frames, without turning.
const FAST_DRIFT: int = 121
const WALK_UPHILL: int = 76 ## In six frames.
const RUN_UPHILL: int = 163

static var _later: Dictionary[int, Array] = {}

var pose_frames := Callable() ## How long the animation of a sprite at a pace and way lasts.


func _init(ground: Gen4FieldGround, notes: Array[Dictionary], family: StringName) -> void:
	super(ground, notes, family)
	jump_sound = &"SEQ_SE_DANSA"
	land_sound = &"SEQ_SE_FLD_10"
	if _later.is_empty():
		_fill_later()


static func _fill_later() -> void:
	for run: Array in LATER:
		for index: int in int(run[1]):
			_later[int(run[0]) + index] = [run[2], index + 2 if run[1] == 2 else index, run[3], run[4], run[5], run[6]]
	_later[DASH_WEST] = [More.DASH, Gen4Object.Way.WEST, 0x8000, 2, Pace.POSE_C, 0]
	for index: int in DRIFT_WAYS.size():
		_later[FAST_DRIFT + index] = [Kind.DRIFT, index, 0x4000, 4, Pace.POSE_A, 0]


func _row(action: int) -> Array:
	return _later[action] if _later.has(action) else super(action)


func _begin(who: Gen4Object, row: Array) -> bool:
	if row[0] == Kind.EMOTE and row[5] == 1 and EMOTE_SOUNDS[row[2]] != &"":
		_sound(EMOTE_SOUNDS[row[2]])
	if row[0] < More.STAY:
		return super(who, row)
	who.work[0] = row[3]
	if row[0] == More.REST and row[2] == 1:
		who.jump = Vector3i.ZERO
	else:
		who.set_pace(row[4])
	match int(row[0]):
		More.REST:
			who.action_step = 2
		More.POSE:
			return _strike_pose(who, row)
		More.FLY_READY:
			who.jump.y = HOVER
		More.DASH:
			who.step_towards(row[1])
		More.STAY:
			return false
	return true


func _strike_pose(who: Gen4Object, row: Array) -> bool:
	who.work[0] = pose_frames.call(who, row[4]) if pose_frames.is_valid() else POSE_FRAMES
	if row[5] != &"":
		_sound(row[5])
	return false


func _go_on(who: Gen4Object, row: Array) -> bool:
	match int(row[0]):
		More.STAY:
			who.work[0] -= 1
			who.action_step = 1 if who.work[0] > 0 else 2
			return false
		More.POSE:
			return _hold_pose(who, row)
		More.BOB:
			who.jump.y = BOBS[who.work[1]] * Gen4Object.UNIT
			who.work[1] += 1
			who.action_step = 1 if who.work[1] < BOBS.size() else 2
			return false
		More.FLY_OFF, More.FLY_READY:
			return _fly_off(who, row[0] == More.FLY_OFF)
		More.DASH:
			return _dash(who, row)
	return super(who, row)


func _dash(who: Gen4Object, row: Array) -> bool:
	_advance(who, row[1], row[2])
	who.work[0] -= 1
	if who.work[0] > 0:
		return false
	who.stay()
	who.action_step = 2
	return true


func _hold_pose(who: Gen4Object, row: Array) -> bool:
	who.work[0] -= 1
	if who.work[0] > 0:
		return false
	if row[2] == 2:
		who.face(Gen4Object.Way.SOUTH)
	if row[2] != 0:
		who.set_pace(Pace.STILL)
	who.action_step = 2
	return true


func _fly_off(who: Gen4Object, leaves: bool) -> bool: ## Beats its wings, then goes up.
	who.work[1] += 1
	if leaves and who.work[1] == FLY_AFTER:
		_sound(FLY_SOUND)
	if who.work[1] < FLY_AFTER:
		return false
	if leaves:
		who.jump.y += 0x2000
		if who.jump.y < FLY_TOP:
			return false
		who.set_pace(Pace.STILL)
	who.action_step = 2
	return true
