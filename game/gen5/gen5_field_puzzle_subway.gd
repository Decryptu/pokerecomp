class_name Gen5FieldPuzzleSubway
extends Gen5FieldPuzzle
## The platforms and cars of the Battle Subway (`field_gimmick_bsubway.c`): scripts bring a train and move it, and a car
## jolts as it rides.

const FIRST_MODEL: int = 0x55 ## In `fldeff`.
const FIRST_MOTION: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x7C, Gen5Layout.SECOND: 0x80}
const MOTIONS: int = 4 ## Comes, stands, leaves and the like.
const MODELS: Array[int] = [0, 2, 4, 4, 6, 1, 3, 5, 5] ## By line.
const EMPTY: int = 7
const PLACES: Array[Vector3] = [Vector3(720, -32, 182), Vector3(752, -48, 151)]
const CAR: int = 75 ## The zone that rides.
const JOLTS: Dictionary[int, float] = {61: -1.0, 62: 1.0, 63: 0.0, 74: -1.0, 75: 1.0, 76: 0.0} ## The camera's height, by frame.
const JOLTS_END: int = 76

var _clock: int = 0
var _rides: bool = false


func enter() -> void:
	_rides = field.zone == CAR


func step() -> void:
	super()
	if not _rides:
		return
	_clock = _clock % JOLTS_END + 1
	if JOLTS.has(_clock):
		field.camera.nudge.y = JOLTS[_clock]


func steady() -> void:
	_rides = false
	field.camera.nudge.y = 0.0


func bring(line: int, where: int) -> void:
	_lay_train(MODELS[line], PLACES[where])


func bring_empty() -> void:
	_lay_train(EMPTY, PLACES[0])


func move(motion: int) -> void:
	if things.is_empty():
		return
	for other: Gen5Thing.Motion in things[0].motions:
		other.on = false
	things[0].play(motion)


func hide(on: bool) -> void:
	if not things.is_empty():
		things[0].shown = not on


func _lay_train(model: int, at: Vector3) -> void:
	var files: Array = [["fldeff", FIRST_MODEL + model]]
	var motions: Array = []
	for index: int in MOTIONS:
		files.append(["fldeff", FIRST_MOTION[field.family] + index])
		motions.append([index + 1, 0])
	things = [Gen5Thing.from(field.files, {"files": files}, [0, 0, 0, motions])]
	place(0, at)
