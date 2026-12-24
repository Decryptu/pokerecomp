class_name Gen3IntroRide
extends Gen3IntroScene # The second scene of intro.c in Ruby, Sapphire and Emerald: the player cycling, with a flying Pokémon and on Emerald three more.

const START: int = 1028 # `gIntroFrameCounter` goes on from the first scene.
const RIDES: Dictionary = { # The roadside and its layers' speeds, and who flies along.
	RomRegistry.RUBY: [&"forest", [0x4000, 0x400, 0x10], "latios"],
	RomRegistry.SAPPHIRE: [&"sea", [0x4000, 0x40, 0x10], "latias"],
	RomRegistry.EMERALD: [&"forest", [0x4000, 0x400, 0x10], "flygon"],
}
const RIDER_CUES: Dictionary = {
	&"ruby": {1109: 1, 1214: 0, 1398: 2, 1586: 3, 1727: 4},
	&"emerald": {1109: 1, 1214: 0, 1398: 2, 1576: 3, 1727: 4},
}
const FLYER_AT: int = 1394
const FREEZE_AT: int = 1856
const FADES: Dictionary = {&"ruby": [1824, 16], &"emerald": [1947, 8]}
const END: int = 2069
const SWAY_FROM: int = -140 # What the pond's scroll left in the task's `data[3]`, which nothing clears.
const SWAY_TIME: int = 512
const POSES: Array = [
	[[0, 4], [1, 4], [2, 4], [3, 4], [Gen3SpriteAnim.JUMP, 0]], [[0, 8], [1, 8], [2, 8], [3, 8], [Gen3SpriteAnim.JUMP, 0]],
	[[4, 4], [5, 4], [6, 4]], [[6, 16], [5, 16], [4, 16]],
]
const TORCHIC_POSES: Array = [
	[[0, 5], [1, 5], [2, 5], [1, 5], [Gen3SpriteAnim.JUMP, 0]], [[0, 3], [1, 3], [2, 3], [1, 3], [Gen3SpriteAnim.JUMP, 0]], [[3, 4], [4, 6], [5, 0]],
]

var _ride: Gen3Ride
var _riders: Gen3Assets
var _who: String
var _flyer: String
var _sway: int = 0
var _cue: int = 0
var _rider := Vector2i(272, 100)
var _bob: int = 0
var _pose: Gen3SpriteAnim = anim(POSES)
var _fly := {"cue": 0, "x": -96, "passed": 0, "wave": 0}
var _torchic := {"at": Vector2i(288, 110), "state": 0, "part": 0, "wait": 0}
var _torchic_pose: Gen3SpriteAnim = anim(TORCHIC_POSES)
var _manectric := {"at": Vector2i(272, 128), "offset": Vector2i.ZERO, "state": 0, "wave": Vector2i.ZERO}
var _volbeat: Gen3IntroVolbeat


func _init(game_data: GameData) -> void:
	super(game_data)
	var row: Array = RIDES.get(data.id, RIDES[RomRegistry.EMERALD])
	var roadside: Gen3Assets = data.gen3_assets(&"ride")
	_ride = Gen3Ride.new(roadside, row[0], row[1], 0)
	_riders = assets if engine == &"emerald" else roadside
	_flyer = row[2]
	_who = ["brendan", "may"][randi() & 1]
	_volbeat = Gen3IntroVolbeat.new() if engine == &"emerald" else null
	fade(0, 16, 0, WHITE)


func _step() -> void:
	counter = START + clock
	_cue = RIDER_CUES[engine].get(counter, _cue)
	if counter == FLYER_AT:
		_fly["cue"] = 1
	if counter == FREEZE_AT:
		_ride.frozen = engine == &"emerald"
	if counter == FADES[engine][0]:
		fade(FADES[engine][1], 0, 16, WHITE)
	if counter == END:
		finish()
	_sway = sine(mini(SWAY_FROM + clock, SWAY_TIME) >> 2 & 0x7F, 48)
	if engine == &"ruby":
		_ride.rise = _sway
	_ride.step(counter, fading())
	_step_rider()
	_pose.animate()
	_step_flyer()
	if engine == &"emerald":
		_volbeat.step()
		_step_torchic()
		_torchic_pose.animate()
		_step_manectric()


func _pose_as(number: int) -> void: # Emerald's never looks back.
	if engine == &"ruby":
		_pose.start_if_different(number)


func _step_rider() -> void: # `SpriteCB_PlayerOnBicycle`.
	var beat: bool = counter & 7 == 0
	match _cue:
		0:
			_pose_as(0)
			_rider.x -= 1
		1:
			_pose_as(0)
			if not beat:
				return
			_rider.x += 1
		2:
			_pose_as(2)
			_rider.x += int(_rider.x <= 120 or not beat)
		3: _pose_as(3)
		4:
			_pose_as(0)
			_rider.x -= 2 if _rider.x > -32 else 0
	if beat:
		_bob = 0 if _bob != 0 else [-1, 1, 0, 0][randi() & 3]


func _step_flyer() -> void: # `SpriteCB_Flygon`: across, back to the middle, then away.
	var x: int = _fly["x"] + _fly["passed"]
	match _fly["cue"]:
		1:
			if x < 304:
				_fly["passed"] += 8
			else:
				_fly["cue"] = 2
		2:
			if x > 120:
				_fly["passed"] -= 1
			else:
				_fly["cue"] = 3
		3: _fly["passed"] = maxi(int(_fly["passed"]) - 2, 0)
	_fly["y"] = 60 + sine(_fly["wave"], 8) - _sway
	_fly["wave"] += 4


func _step_torchic() -> void:
	match _torchic["state"]:
		0:
			if counter == 1224:
				_next_torchic(1)
		1:
			if counter == 1576:
				_next_torchic(0)
			else:
				_stroll(64, -1)
		2:
			if counter == 1735:
				_next_torchic(1)
				_torchic["wait"] = 80
			else:
				_stroll(32, 1)
		3:
			_torchic["wait"] -= 1
			if _torchic["wait"] == 0:
				_next_torchic(2)
			else:
				_stroll(64, -1)
		4:
			_torchic["at"].x += 4 if _torchic_pose.ended else 0
			if _torchic["at"].x > 336:
				_next_torchic(1)
		5: _torchic["at"].x -= 2 if counter >= FREEZE_AT else 0


func _next_torchic(pose: int) -> void:
	_torchic_pose.start(pose)
	_torchic["state"] += 1


func _stroll(part: int, way: int) -> void:
	_torchic["part"] += part
	if _torchic["part"] >= 256:
		_torchic["part"] &= 255
		_torchic["at"].x += way


func _step_manectric() -> void: # In from the right, then a slow loop past the player.
	var wave: Vector2i = _manectric["wave"]
	match _manectric["state"]:
		0:
			if counter == 1088:
				_manectric["state"] = 1
		1:
			_manectric["at"].x -= 2
			if counter == 1168:
				_manectric["at"].y -= 12
				_manectric["state"] = 2
				_manectric["wave"] = Vector2i(0x80, 0)
		2:
			if _manectric["at"].x + _manectric["offset"].x <= -32:
				_manectric["state"] = 3
				return
			if wave.x & 0xFF == 64:
				_manectric["at"].x -= 48
			_manectric["offset"] = Vector2i(sine(wave.x, 16 if wave.x & 0xFF < 64 else 64), cosine(wave.y, 12))
			_manectric["wave"] = wave + Vector2i.ONE


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(WHITE))
	_ride.draw(canvas)
	for half: int in 2:
		centered(canvas, cel(_flyer, _flyer + "_palette", 8, half * 64, 64), Vector2i(int(_fly["x"]) + int(_fly["passed"]) + half * 64, _fly.get("y", 60)))
	if engine == &"emerald" and not _volbeat.gone:
		centered(canvas, cel("volbeat", "volbeat_palette", 4, clock / 2 % 2 * 16, 16), _volbeat.at + _volbeat.offset)
	_ride.rider(canvas, _who, _pose.image, clock / 8 % 4, _rider + Vector2i(0, _bob), _riders)
	if engine == &"emerald":
		centered(canvas, cel("torchic", "torchic_palette", 4, _torchic_pose.image * 16, 16), _torchic["at"])
		if _manectric["state"] < 3:
			centered(canvas, cel("manectric", "manectric_palette", 8, clock / 4 % 4 * 64, 64), _manectric["at"] + _manectric["offset"])
	return shaded(canvas)
