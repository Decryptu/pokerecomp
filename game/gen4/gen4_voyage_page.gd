class_name Gen4VoyagePage
extends Gen4Page

## HeartGold's way between Johto and Kanto: the Magnet Train from station to station (`overlay_104`) and the
## S.S. Aqua putting out to sea (`overlay_105`), in one to three shots over a dark lower screen.

enum Shot { MODEL, MOVES, DISTANCE, ANGLES, HALF_VIEW, SHIFT, CLIP, SOUND, AT, MUSIC, LAST, SHARED }
const TRAIN: StringName = &"train"
const SHIP: StringName = &"ship"
const ARCHIVES: Dictionary[StringName, StringName] = {TRAIN: &"a/2/3/3", SHIP: &"a/2/3/8"}
const LIGHT: int = 0
const FADE: int = 6
const SHUTTER: int = 8
const NEAR := Vector2(150, 900)
const FAR := Vector2(150, 1700)
const LINEAR: StringName = &"SEQ_GS_E_LINEAR"
const TRAIN_WAYS: Array[Vector2i] = [Vector2i(0xFAA2, 0xCAE0), Vector2i(0xFAA2, 0x33E0)] ## To Saffron, to Goldenrod.
const TRAIN_FROM: Array[Vector3i] = [Vector3i(0x65CA8, 0x3C3AA, -0x80AA2), Vector3i(-0x5AA89, 0x3C3AA, -0x78FF3)]
const TRAIN_SOUNDS: Array[Array] = [
	[&"SEQ_SE_GS_LINEAR", &"SEQ_SE_GS_LINEAR_LR3", &"SEQ_SE_GS_LINEAR_LR2"], [&"SEQ_SE_GS_LINEAR_LR", &"SEQ_SE_GS_LINEAR3", &"SEQ_SE_GS_LINEAR2"],
]
const SHIP_FROM: Array[Vector3i] = [Vector3i(0x10F279, 0, 0x274F), Vector3i(0xF279, 0, 0x274F)] ## From Olivine, from Vermilion.

var _shots: Array[Dictionary] = []
var _archive: StringName
var _view: Gen4TitleView
var _light: Gen4MapViewLight
var _seconds: int
var _number: int = -1
var _frame: int = 0
var _length: int = 0


## [param way] is the script's own number, 0 out of Johto and 1 back to it.
func _init(game_data: GameData, by: StringName, way: int, hour: int, girl: bool) -> void:
	super(game_data)
	_archive = ARCHIVES[by]
	_seconds = hour * 3600
	_light = Gen4MapViewLight.open(files, LIGHT)
	var dark: int = int(Gen4MapViewLight.part_of_day(hour) >= Gen4FieldClock.Part.TWILIGHT)
	_shots = _ship(way, dark) if by == SHIP else _train(way, dark, int(girl))
	_begin()


static func _train(way: int, dark: int, girl: int) -> Array[Dictionary]:
	var platform: int = way * 30 + dark * 6 + girl * 3
	var sounds_heard: Array = TRAIN_SOUNDS[way]
	return [
		_shot(platform, 2, 0x1B8152, TRAIN_WAYS[way], 0x8C1, TRAIN_FROM[way], FAR, {Shot.SOUND: sounds_heard[0]}),
		_shot(platform + 12, 2, 0x29AEC1, Vector2i(0xDC22, 0), 0x5C1, Vector3i(0x18000, 0x39F71, -0x51BCB), NEAR, {Shot.SOUND: sounds_heard[1]}),
		_shot(way * 30 + 24 + dark * 3, 2, 0x299EC1, Vector2i(0xE002, 0), 0x6C1, Vector3i(0, 0x13885, -0x1C7CD), NEAR,
			{Shot.SOUND: sounds_heard[2], Shot.MUSIC: LINEAR, Shot.LAST: 204, Shot.SHARED: true}),
	]


static func _ship(way: int, dark: int) -> Array[Dictionary]:
	return [_shot(way * 10 + dark * 5, 4, 0x1B7152, Vector2i(0xE162, 0x1360), 0xB81, SHIP_FROM[way], FAR,
		{Shot.SOUND: &"SEQ_SE_GS_N_KITEKI", Shot.AT: 29, Shot.SHARED: true})]


static func _shot(model: int, moves: int, distance: int, angles: Vector2i, half_view: int, shift: Vector3i, clip: Vector2, more: Dictionary) -> Dictionary:
	return {Shot.MODEL: model, Shot.MOVES: moves, Shot.DISTANCE: distance, Shot.ANGLES: angles, Shot.HALF_VIEW: half_view, Shot.SHIFT: shift, Shot.CLIP: clip}.merged(more)


func _begin() -> void:
	_number += 1
	var shot: Dictionary = _shots[_number]
	if _view != null:
		_view.queue_free()
	_view = Gen4TitleView.on(top, 0)
	_view.outline(NdsEdgeLines.BLACK_FIRST)
	var moves: Array[int] = []
	moves.assign(range(shot[Shot.MODEL] + 1, shot[Shot.MODEL] + 1 + shot[Shot.MOVES]))
	var body: Gen4ModelBody = _view.add(files, _archive, shot[Shot.MODEL], moves, Vector3.ZERO, shot.get(Shot.SHARED, false))
	_view.light_as(_light, _seconds)
	_aim(shot)
	_length = body.joints.frames
	_frame = 0
	fade(DARK, 0, FADE)


func _aim(shot: Dictionary) -> void: ## `Camera_Init_FromTargetDistanceAndAngle` and `Camera_OffsetLookAtPosAndTarget`
	var camera: Gen4MapViewCamera = _view.camera
	camera.shift = Vector3(shot[Shot.SHIFT]) / Gen4MapViewCamera.UNITS
	camera.distance = shot[Shot.DISTANCE] / Gen4MapViewCamera.UNITS
	camera.angles = Vector3(shot[Shot.ANGLES].x, shot[Shot.ANGLES].y, 0.0) * Gen4MapViewCamera.TURN
	camera.set_half_view(shot[Shot.HALF_VIEW] * Gen4MapViewCamera.TURN)
	camera.set_clip(shot[Shot.CLIP])
	_view.look(camera.shift + camera.away(), camera.shift)


func step(_pad: Gen4Pad) -> void:
	var shot: Dictionary = _shots[_number]
	if _frame == int(shot.get(Shot.AT, 0)):
		sound(shot[Shot.SOUND])
	if _frame == 0 and shot.has(Shot.MUSIC):
		music(shot[Shot.MUSIC])
	if _frame == int(shot.get(Shot.LAST, _length - 1)):
		var over: bool = _number + 1 == _shots.size()
		wipe(true, 0 if over and _archive == ARCHIVES[TRAIN] else SHUTTER, FADE, 1, false, finish if over else _begin)
	if _frame < _length:
		_view.step()
	_frame += 1
