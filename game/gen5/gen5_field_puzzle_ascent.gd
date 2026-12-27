class_name Gen5FieldPuzzleAscent
extends Gen5FieldPuzzle
## The rooms of the Elite Four in Black and White: how each bears the player up to whoever waits there, seen from a
## camera on a path of its own, and what one hears of its machinery.

const ARCHIVE: StringName = &"gym_shift_model"
const SET: int = 6 ## Files of a room: a model and its pictures for a girl, then for a boy, and how both move.
const GIRL: int = 1
const BOY: int = 3
const MOVES: int = 5
const CAMERAS: int = 24 ## Paths by room, of the camera and of what is heard.
const NOISES: int = 28
const PLAYS: float = 1.0
const STOPS: float = 2.0
const CENTRE := Vector3(256, 0, 256)
const LEFT_AT: Array[Vector3i] = [Vector3i(15, 0, 13), Vector3i(15, 0, 16), Vector3i(15, 0, 18), Vector3i(14, 0, 16)]
const FACING: Array[int] = [Gen4Object.Way.NORTH, Gen4Object.Way.EAST, Gen4Object.Way.NORTH, Gen4Object.Way.NORTH]
const VIEW: int = 0x1C ## The first room's camera, once the player is up.
const LIFTS: Dictionary[int, Vector2i] = {2: Vector2i(24, 16), 3: Vector2i(16, 16)} ## The things of the land that move as well.
const SOUND: String = "SEQ_SE_FLD_%d"
const HEARD: Array[Array] = [[113, 114, 115], [104], [105, 106, 117, 118, 119], [110, 108]] ## By room and part of its path.
const HUMS: Dictionary[int, int] = {0: 111, 1: 116, 2: 174}
const QUIET: int = 0x4001 ## Set once nothing hums in the second and the third.
const BEATS: Dictionary[int, Dictionary] = {0: {6: 33}, 3: {90: 108, 120: 130, 213: 108, 243: 130}} ## With the frames of their machinery.
const ROUNDS: Dictionary[int, int] = {0: 301, 3: 241}

var _room: int = -1
var _beat: int = 0
var _hums: bool = false


func leave() -> void:
	_hum(false)


func step() -> void:
	super()
	_beat += 1
	if BEATS.has(_room):
		var at: int = _beat % ROUNDS[_room]
		for when: int in BEATS[_room]:
			if when % ROUNDS[_room] == at and _beat >= when:
				field.sound(StringName(SOUND % BEATS[_room][when]))
	elif _hums and field.host.variable(QUIET) != 0:
		_hum(false)


func _hum(on: bool) -> void:
	if on == _hums or not HUMS.has(_room):
		return
	_hums = on
	if on:
		hum(StringName(SOUND % HUMS[_room]))
	else:
		hush(StringName(SOUND % HUMS[_room]))


func field_demo_scene(values: PackedInt32Array) -> void:
	_room = values[0] - 1
	var own: int = _room * SET + (GIRL if field.state.gender == 1 else BOY)
	build(ARCHIVE, own, [_room * SET + MOVES, own + 1])
	place(0, CENTRE, false)
	_hum(_room == 0 or field.host.variable(QUIET) == 0)


func field_demo_camera(values: PackedInt32Array) -> void:
	field.camera.set_setup(VIEW + values[0] - 1)


func field_demo(values: PackedInt32Array) -> void:
	var camera: Gen5FieldCamera = field.camera
	var path := NdsCurve.new(field.files.member(ARCHIVE, CAMERAS + _room))
	var noises := NdsCurve.new(field.files.member(ARCHIVE, NOISES + _room))
	camera.set_late(false)
	camera.areas.on = false
	camera.limited = false
	camera.offset = Vector3.ZERO
	camera.unbind()
	body().hidden = true
	only(0, [0, 1])
	if LIFTS.has(_room):
		field.props.play(field.props.find(0, LIFTS[_room].x, LIFTS[_room].y), 0)
	for frame: int in path.frames:
		path.frame = frame
		noises.frame = frame
		var from: Transform3D = Gen5View.on_curve(path)
		camera.stand(CENTRE + from.origin, CENTRE + from * (Vector3.FORWARD * TILE))
		_hear(noises)
		await field.passed
	things[0].shown = false
	body().hidden = false
	body().put_on_grid(LEFT_AT[_room], FACING[_room])
	body().find_ground(field.ground)
	field_demo_camera(values)
	camera.areas.on = true
	camera.set_late(true)


func _hear(noises: NdsCurve) -> void:
	for part: int in HEARD[_room].size():
		var says: float = [noises.place(), noises.size()][part / 3][part % 3]
		var id := StringName(SOUND % HEARD[_room][part])
		if is_equal_approx(says, PLAYS):
			field.sound(id)
		elif is_equal_approx(says, STOPS):
			field.put({"kind": "stop_sound", "id": id})
