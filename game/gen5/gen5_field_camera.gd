class_name Gen5FieldCamera
extends RefCounted
## Where the zone is seen from (`src/field/camera`), how it leans on some maps, and what scripts and doors do with it.
## Angles are 65536ths of a turn, lengths units, 16 to a tile. [member eye] and [member aim] are the outcome of a step.

enum Frame { BY_TARGET, BY_EYE, FIXED }

const ROW: int = 44 ## Of `field_camera_default`.
const FX: float = 4096.0
const LATE: int = 6 ## Steps that the height follows after.
const FLATTEST: float = 0x200 / 4096.0
const DOOR_FRAMES: int = 10
const DOOR_NEAR: float = 180.0
const DOOR_TURN: int = 0xA09
const WHOLE: PackedStringArray = ["pitch", "yaw", "distance", "target", "offset", "half_view"]
const IN_FLIGHT: Dictionary = {"pitch": 0x25D8, "distance": 237.0, "offset": Vector3(0.0, 4.0, 0.0), "half_view": 0xE38}
const LEANT: PackedStringArray = ["pitch", "yaw", "distance", "target"]

var setup: int = 0
var frame: Frame = Frame.BY_TARGET
var pitch: int = 0
var yaw: int = 0
var distance: float = 0.0
var target := Vector3.ZERO
var offset := Vector3.ZERO ## What it looks at is that far from its target.
var half_view: int = 0
var near: float = 1.0
var far: float = 1024.0
var by_w: bool = false ## How depth is kept.
var eye := Vector3.ZERO
var aim := Vector3.ZERO
var bound: bool = true ## It follows the player.
var follows: bool = true ## The zone's does.
var taken: bool = false ## A script holds it.
var limits := Gen5CameraLimits.new()
var limited: bool = true
var areas: Gen5CameraAreas
var nudge := Vector3.ZERO ## Units that a quake or machinery moves it by.
var _field: Gen5Field
var _stood := Vector3.ZERO ## Its own place, as far as [member limits] allow.
var _looked := Vector3.ZERO
var _heights: Array[Vector2] = []
var _late: bool = true
var _base: Dictionary = {}
var _from: Dictionary = {}
var _to: Dictionary = {}
var _frames: int = 0
var _went: int = 0
var _quake: PackedInt32Array = []
var _quaked: int = 0
var _calmed: int = 0
var _steps: int = 0
var _entrance: Dictionary = {}


func _init(field: Gen5Field) -> void:
	_field = field
	areas = Gen5CameraAreas.new(self)


func open(number: int) -> void: ## A zone was entered: its setup, nothing left of what went on before.
	_to = {}
	_quake = []
	_entrance = {}
	taken = false
	nudge = Vector3.ZERO
	areas.on = true
	areas.open(_field.rails.camera_areas())
	set_setup(number)
	set_late(true)
	step()


func set_setup(number: int) -> void: ## `FieldCamera_SetDefaultsIndex`
	setup = number
	limited = true
	frame = Frame.BY_TARGET
	near = _whole(20) / FX
	far = _whole(24) / FX
	by_w = _setups()[number * ROW + 17] != 0
	follows = _whole(28) != 0
	bound = follows
	_put(_own(), WHOLE)


func _setups() -> PackedByteArray:
	return _field.files.member(&"field_camera_default", 0)


func _whole(at: int) -> int:
	return _setups().decode_s32(setup * ROW + at)


func _own() -> Dictionary: ## The zone's own pose.
	var place := Vector3(_whole(32), _whole(36), _whole(40)) / FX
	return {"distance": float(_whole(0)), "pitch": _whole(4) & 0xFFFF, "yaw": _whole(8) & 0xFFFF,
		"half_view": _setups().decode_u16(setup * ROW + 18),
		"target": _followed() if follows else place, "offset": place if follows else Vector3.ZERO}


func _pose() -> Dictionary:
	return {"distance": distance, "pitch": pitch, "yaw": yaw, "half_view": half_view, "target": target, "offset": offset}


func _put(pose: Dictionary, parts: PackedStringArray) -> void:
	for part: String in parts:
		set(part, pose[part])


func _followed() -> Vector3:
	return Vector3(_field.player.body.position) / FX


func slide_with(was: Array[Vector3], frames: int) -> void: ## From an eye and what it looked at to how it stands now.
	areas.on = false
	_lay_on_rail()
	step()
	var to: Dictionary = {"_stood": eye, "target": aim}
	stand(was[0], was[1])
	offset = Vector3.ZERO
	bound = false
	_from = {"_stood": was[0], "target": was[1]}
	_to = to
	_frames = frames
	_went = 0


func _lay_on_rail() -> void:
	var body: Gen5Actor = _field.player.body
	if body.rail and body.rails != null:
		Gen5RailCamera.lay(self, body.rails, body.spot)


func step() -> void: ## Once a frame, when everybody has moved.
	areas.step(_followed())
	if areas.on:
		_lay_on_rail()
	_animate()
	if bound:
		target = _followed()
	var shaken: Vector3 = nudge + _shaken()
	match frame:
		Frame.BY_TARGET:
			_looked = _held(target, Gen5CameraLimits.TARGET)
			_stood = _away(_looked)
		Frame.BY_EYE:
			target = _away(_held(_stood, Gen5CameraLimits.EYE))
			_looked = _held(target, Gen5CameraLimits.TARGET)
		Frame.FIXED:
			_looked = _held(target, Gen5CameraLimits.TARGET)
	aim = _looked + offset + shaken
	eye = _held(_stood, Gen5CameraLimits.EYE) + shaken
	if _late and bound:
		_heights.append(Vector2(aim.y, eye.y))
		if _heights.size() > LATE + 1:
			_heights.remove_at(0)
		aim.y = _heights[0].x
		eye.y = _heights[0].y


func _held(at: Vector3, which: int) -> Vector3:
	return limits.held(at, which) if limited else at


func _away(from: Vector3) -> Vector3:
	var up: float = pitch * TAU / 0x10000
	var around: float = yaw * TAU / 0x10000
	var flat: float = maxf(absf(cos(up)), FLATTEST)
	return from + Vector3(sin(around) * flat, sin(up), cos(around) * flat).normalized() * distance


func stand(at: Vector3, looking_at: Vector3) -> void: ## At one place, whatever the player does.
	frame = Frame.FIXED
	_stood = at
	target = looking_at


func set_late(on: bool) -> void: ## Whether its height follows a little after.
	_late = on
	_heights.clear()


func take() -> void: ## `EvCameraInit`: scripts wait for [method ready].
	areas.on = false
	set_late(false)
	taken = true
	frame = Frame.BY_TARGET
	_base = _pose()


func ready() -> bool:
	return taken


func give_back() -> void:
	if not taken:
		return
	taken = false
	areas.on = true
	set_late(true)


func unbind() -> void:
	bound = false


func rebind() -> void:
	bound = follows


func _go(to: Dictionary, parts: PackedStringArray, frames: int) -> void:
	_from = _pose()
	_to = {}
	for part: String in parts:
		_to[part] = to[part]
	_frames = frames
	_went = 0


func move_to(to_pitch: int, to_yaw: int, to_distance: int, to_target: Vector3, frames: int) -> void: ## The cartridge's own numbers.
	_go({"pitch": to_pitch & 0xFFFF, "yaw": to_yaw & 0xFFFF, "distance": to_distance / FX, "target": to_target / FX}, LEANT, frames)


func go(to: Dictionary, frames: int) -> void: ## To this much of a pose, the rest stays.
	_go(to, PackedStringArray(to.keys()), frames)


func turn_to(to_pitch: int, to_yaw: int, frames: int) -> void:
	_go({"pitch": to_pitch & 0xFFFF, "yaw": to_yaw & 0xFFFF}, ["pitch", "yaw"], frames)


func turn_from_here() -> void: ## Its angles are again what counts, as it stands and looks now (`FieldCamera_SetMode`).
	var away: Vector3 = _stood - target
	distance = away.length()
	pitch = int(asin(away.y / distance) / TAU * 0x10000) & 0xFFFF
	yaw = int(atan2(away.x, away.z) / TAU * 0x10000) & 0xFFFF
	frame = Frame.BY_TARGET


func move_to_common(member: int, frames: int) -> void: ## One of `scrcmd_camera`.
	var bytes: PackedByteArray = _field.files.member(&"scrcmd_camera", member)
	var parts := PackedStringArray()
	for at: int in 6:
		var part: String = ["offset", "pitch", "yaw", "distance", "half_view", "target"][at]
		if bytes.decode_u32(20 + at * 4) != 0 and part in LEANT:
			parts.append(part)
	_go({"pitch": bytes.decode_u16(0), "yaw": bytes.decode_u16(2), "distance": bytes.decode_s32(4) / FX,
		"target": Vector3(bytes.decode_s32(8), bytes.decode_s32(12), bytes.decode_s32(16)) / FX}, parts, frames)


func go_back(frames: int) -> void: ## To what it was when it was taken.
	if taken and frames > 0:
		_go(_base, WHOLE, frames)


func to_default(frames: int) -> void: ## To the zone's own.
	if taken and frames > 0:
		_go(_own(), WHOLE, frames)


func fly_over(frames: int) -> void: ## `EventFly_Callback`: from close above, until [method fly_on].
	take()
	limited = false
	unbind()
	_go(IN_FLIGHT.merged({"target": _followed()}), PackedStringArray(IN_FLIGHT.keys() + ["target"]), frames)


func fly_on() -> void:
	limited = true
	rebind()
	give_back()


func zoom(by: float, frames: int) -> void: ## Units further away.
	_go({"distance": distance + by}, ["distance"], frames)


func aside(by: Vector3, frames: int) -> void: ## Units that it looks away from where it did.
	_go({"target": target + by}, ["target"], frames)


func _animate() -> void:
	if _to.is_empty():
		return
	_went += 1
	var part: float = minf(_went / float(maxi(_frames, 1)), 1.0)
	for key: String in _to:
		set(key, _between(_from[key], _to[key], part))
	if _went >= _frames:
		_to = {}


static func _between(from: Variant, to: Variant, part: float) -> Variant:
	if from is int: ## Angles go the short way.
		var ahead: int = posmod(to - from, 0x10000)
		return posmod(from + int((ahead if ahead <= 0x8000 else ahead - 0x10000) * part), 0x10000)
	return lerp(from, to, part)


func moving() -> bool:
	return not _to.is_empty()


func shake(values: PackedInt32Array) -> void: ## Amplitudes, period, steps, their decays, and when and how often those come.
	_quake = values.duplicate()
	_steps = values[3]
	_quaked = 0
	_calmed = 0


func shaking() -> bool:
	return not _quake.is_empty()


func _shaken() -> Vector3: ## `FieldCameraShakeTask_Callback`
	if _quake.is_empty():
		return Vector3.ZERO
	_quaked += 1
	var angle: float = TAU * _quaked / _quake[2]
	if _quake[6] != 0 and _steps - _quake[3] >= _quake[6]:
		_calmed += 1
		if _calmed >= _quake[7]:
			_calmed = 0
			_quake[0] = maxi(_quake[0] - _quake[4], 1)
			_quake[1] = maxi(_quake[1] - _quake[5], 1)
	if _quaked >= _quake[2]:
		_quake[3] -= 1
		_quaked = 0
	var out := Vector3(_quake[0], _quake[1], 0.0) * sin(angle)
	if _quake[3] <= 0:
		_quake = []
		return Vector3.ZERO
	return out


## At a door (`camera_entrance_camera.c`): leaving, it goes at once; arriving, it is laid and waits for [method go_entrance].
func start_entrance(transition: int, arriving: bool) -> void:
	set_late(false)
	_entrance = {}
	var ahead := Vector3.ZERO
	if arriving:
		var step_ahead: Vector2i = Gen4Object.STEPS[_field.player.body.facing] * 16
		ahead = Vector3(step_ahead.x, 0.0, step_ahead.y)
	target = _followed() + ahead
	var row: Dictionary = _recorded(transition, arriving) if transition > Gen5Events.Transition.GATE else _by_facing(arriving)
	if row.is_empty():
		return
	areas.on = false
	frame = Frame.BY_TARGET
	limited = limited and not row.get("limitless", false)
	bound = bound and not row.get("unbound", false)
	_entrance = {"to": _pose(), "frames": row.frames}
	if arriving:
		_put(row, PackedStringArray(row.keys().filter(func(key: String) -> bool: return key in WHOLE)))
		return
	_entrance.to.merge(row, true)
	go_entrance()


func _by_facing(arriving: bool) -> Dictionary:
	match _field.player.body.facing:
		Gen4Object.Way.SOUTH:
			return {"distance": DOOR_NEAR, "frames": DOOR_FRAMES} if arriving else {}
		Gen4Object.Way.WEST:
			return {"yaw": -DOOR_TURN & 0xFFFF if arriving else DOOR_TURN, "frames": DOOR_FRAMES}
		Gen4Object.Way.EAST:
			return {"yaw": DOOR_TURN if arriving else -DOOR_TURN & 0xFFFF, "frames": DOOR_FRAMES}
	return {}


func _recorded(transition: int, arriving: bool) -> Dictionary: ## `entrance_camera`
	var bytes: PackedByteArray = _field.files.member(&"entrance_camera", transition - Gen5Events.Transition.GATE - 1)
	var whole: PackedInt32Array = bytes.to_int32_array()
	if whole[13 if arriving else 12] == 0:
		return {}
	return {"pitch": whole[1] & 0xFFFF, "yaw": whole[2] & 0xFFFF, "distance": float(whole[3]), "offset": Vector3(whole[8], whole[9], whole[10]),
		"target": Vector3(whole[5], whole[6], whole[7]) if whole[4] != 0 else target, "frames": whole[11],
		"unbound": whole[14] != 0, "limitless": whole[15] != 0}


func go_entrance() -> void:
	if not _entrance.is_empty():
		_go(_entrance.to, ["pitch", "yaw", "distance", "target", "offset"], _entrance.frames)


func jumped() -> bool: ## It went there in no time.
	return not _entrance.is_empty() and _entrance.frames == 0


func end_entrance() -> void:
	if not _entrance.is_empty():
		_entrance = {}
		limited = true
		bound = follows
		areas.on = true
	set_late(true)
