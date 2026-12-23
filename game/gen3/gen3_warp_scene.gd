class_name Gen3WarpScene
extends RefCounted # What the player does around a warp: field_effect.c's escalator, Lavaridge Gym and fall, field_player_avatar.c's spin.

enum { RUN, FADE, DONE } # What a step asks of [Gen3FieldWarp]: nothing, the fade out, the map load or the end.

const LEAVING: Dictionary = {"escalator": &"_ride_out", "stairs": &"_climb_out", "lavaridge_b1f": &"_launch", "lavaridge_1f": &"_sink",
	"spin_exit": &"_spin_out", "union_room": &"_spin_out"}
const ARRIVING: Dictionary = {"escalator": &"_ride_in", "lavaridge_b1f": &"_pop_out", "lavaridge_1f": &"_fall",
	"fall": &"_fall", "warphole": &"_fall"}
const SPIN_IN: Array[String] = ["teleport", "warpteleport", "warpspinenter"] # Ruby and Sapphire only sound these.
const MB_UP_ESCALATOR: int = 0x6A
const MB_DOWN_ESCALATOR: int = 0x6B
const UP_ANGLES := Vector2i(0x84, 0x94)
const DOWN_ANGLES := Vector2i(0x7C, 0x76)
const RIDE_LENGTH: int = 16
const SPIN_DELAY: int = 8
const OFF_SCREEN_Y: int = -32
const ESCALATOR_SOLID: Array[int] = [2, 4]
const HOENN_ESCALATOR: Array = [[0x284, 0x282, 0x280], [0x285, 0x283, 0x281], [0x28C, 0x28A, 0x288], [0x28D, 0x28B, 0x289],
	[0x2A0, 0x2A2, 0x2A4], [0x2A1, 0x2A3, 0x2A5], [0x2A8, 0x2AA, 0x2AC]] # `sEscalatorMetatiles_*`, one section a row.
const FRLG_ESCALATOR: Array = [[0x308, 0x30A, 0x2D0], [0x309, 0x30B, 0x2D1], [0x310, 0x312, 0x2D8], [0x311, 0x313, 0x2D9],
	[0x2E3, 0x316, 0x314], [0x2E4, 0x317, 0x315], [0x2EB, 0x31E, 0x31C]]

const STAIRS: Dictionary = {0x6C: Vector2i(16, -10), 0x6D: Vector2i(-17, -10), 0x6E: Vector2i(17, 3), 0x6F: Vector2i(-17, 3)} # `GetStairsMovementDirection`, by FireRed's behavior.
const STAIR_STEPS: int = 16
const STAIR_FADE: int = 12

var spin_facing: int = Gen3ObjectEvents.Direction.SOUTH # `sSpinStartFacingDir`, which outlives its warp.
var _screen_ref: WeakRef
var _scene: StringName = &""
var _state: int = 0
var _clock: int = 0
var _speed: int = 0
var _shake: int = 0
var _height: int = 0 # The spin's `tCurY`, in sixteenths of a pixel.
var _slope: Vector2i # The stairs' speed, and [member _climbed] what it has added up to, in 32nds of a pixel.
var _climbed: Vector2i
var _going_up: bool = false
var _section: int = 0
var _stage: int = 0
var _raised: bool = false
var _hidden: bool = false
var _kept: Vector3i
var _puff: Dictionary = {}
var _screen: Gen3FieldScreen:
	get: return _screen_ref.get_ref()


func _init(screen: Gen3FieldScreen) -> void:
	_screen_ref = weakref(screen)


func leave(request: Dictionary) -> bool: # False when the mode's own `Do*Warp` only fades.
	var mode: String = request["mode"]
	var behavior: int = int(request.get("behavior", 0))
	_going_up = behavior == MB_UP_ESCALATOR
	_slope = STAIRS.get(behavior, Vector2i.ZERO)
	_shake = int(request.get("delay", 0))
	var frlg: bool = _screen.host.avatar.frlg
	return _begin(&"_spin_out" if frlg and mode in ["teleport", "warpteleport"] else LEAVING.get(mode, &""))


func arrive(mode: String, behavior: int) -> bool: # FireRed's stairs are climbed off whatever warp led there.
	var spins: bool = mode in SPIN_IN and _screen.host.input.engine != &"ruby"
	var scene: StringName = &"_spin_in" if spins else ARRIVING.get(mode, &"")
	if scene == &"" and _screen.host.avatar.frlg and STAIRS.has(behavior):
		_slope = STAIRS[behavior]
		scene = &"_climb_in"
	return _begin(scene)


func step(requests: Array) -> int:
	return call(_scene, _screen.host.avatar.object(), requests)


func _begin(scene: StringName) -> bool:
	_scene = scene
	_state = 0
	_clock = 0
	_section = 0
	_stage = 0
	_climbed = Vector2i.ZERO
	_raised = false
	_hidden = false
	return scene != &""


func _hold(player: Gen3ObjectEvents.ObjectEvent, family: StringName, direction: int) -> void:
	_screen.host.objects.set_held_movement(player, _screen.host.avatar.action(family, direction))


func _free(player: Gen3ObjectEvents.ObjectEvent) -> bool:
	return Gen3ObjectEvents.clear_held_movement_if_finished(player) != 0


func _gone() -> bool: # The palette fade is over and the old map's music has stopped.
	return not _screen.vram.palette.fade_active and not _screen.hears(&"map_music")


func _pan(y: int) -> void:
	_screen.host.objects.camera.pan = Vector2i(0, y)


func _stop() -> void: # The player alone moves until the scene ends.
	_screen.host.objects.freeze_except_player()
	_screen.host.avatar.prevent_step = true


func _finish() -> int:
	_screen.host.avatar.prevent_step = false
	_pan(0)
	return DONE


func _raise(player: Gen3ObjectEvents.ObjectEvent) -> void:
	player.fixed_priority = true
	player.priority = 1
	player.subsprite_mode = Gen3ObjectSprites.Subsprites.IGNORE_PRIORITY


func _above(player: Gen3ObjectEvents.ObjectEvent) -> int: # The `y2` that puts the sprite just over the screen's top.
	var objects: Gen3ObjectEvents = _screen.host.objects
	var info: Dictionary = objects.graphics_info(player.graphics_id)
	var top: int = Gen3ObjectSprites.corner(player, info, objects.camera.screen_origin()).y - player.jump_y
	return -(top + int(info.get("height", 0)))


func _escalate(requests: Array) -> void: # Task_DrawEscalator: a section each frame, the map drawn and the stage passed on the eighth.
	var rows: Array = FRLG_ESCALATOR if _screen.host.avatar.frlg else HOENN_ESCALATOR
	var grid: Gen3MapGrid = _screen.host.objects.camera.grid
	if _section < rows.size():
		var row: Array = rows[_section]
		var from: int = row[2 - _stage if _going_up else _stage]
		var to: int = row[(4 - _stage) % 3 if _going_up else (_stage + 1) % 3]
		var corner: Vector2i = _screen.host.avatar.object().current - Vector2i.ONE
		for i: int in 9:
			var at: Vector2i = corner + Vector2i(i % 3, i / 3)
			if grid.metatile_id_at(at.x, at.y) == from:
				grid.set_metatile_id(at.x, at.y, to | (Gen3MapGrid.COLLISION_MASK if _section in ESCALATOR_SOLID else 0))
	_section = (_section + 1) & 7
	if _section == 0:
		requests.append({"kind": "redraw_map"})
		_stage = (_stage + 1) % 3


func _ride(player: Gen3ObjectEvents.ObjectEvent, angles: Vector2i, length: int) -> void:
	player.x2 = Gen3Scene.cosine(angles.x, length)
	player.jump_y = Gen3Scene.sine(angles.y, length)


func _ride_out(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_EscalatorWarpOut.
	_escalate(requests)
	match _state:
		0:
			_screen.host.objects.freeze_except_player()
			_state = 1
		1:
			if _free(player):
				_hold(player, &"face", player.facing)
				requests.append({"kind": "sound", "name": "escalator"})
				_state = 2
		_:
			_ride(player, UP_ANGLES if _going_up else DOWN_ANGLES, (_clock + 1) / 2)
			_clock += 1
			if _state == 3:
				return DONE if _gone() else RUN
			if (_clock + 1) / 2 > 3:
				_state = 3
				return FADE
	return RUN


func _ride_in(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_EscalatorWarpIn: off a down escalator's top, one has ridden up.
	match _state:
		0:
			_hold(player, &"face", Gen3ObjectEvents.Direction.EAST)
			var grid: Gen3MapGrid = _screen.host.objects.camera.grid
			_going_up = grid.behavior_at(player.current.x, player.current.y) & 0xFF == MB_DOWN_ESCALATOR
			_escalate(requests)
			_ride(player, DOWN_ANGLES if _going_up else UP_ANGLES, RIDE_LENGTH)
			_state = 1
		1:
			_ride(player, DOWN_ANGLES if _going_up else UP_ANGLES, RIDE_LENGTH - (_clock + 1) / 2)
			_clock += 1
			if (_clock + 1) / 2 == RIDE_LENGTH:
				player.x2 = 0
				player.jump_y = 0
				_state = 2
		2 when _section == 0 and _stage == 2:
			_state = 3
	if _state < 3:
		_escalate(requests)
	elif _free(player):
		_hold(player, &"walk_normal", Gen3ObjectEvents.Direction.EAST)
		return DONE
	return RUN


func _climb(player: Gen3ObjectEvents.ObjectEvent, by: Vector2i) -> void:
	_climbed += by
	player.x2 = _climbed.x >> 5
	player.jump_y = _climbed.y >> 5


func _walk_in_place(player: Gen3ObjectEvents.ObjectEvent, family: StringName, direction: int) -> void: # ObjectEventForceSetHeldMovement.
	Gen3ObjectEvents.clear_held_movement(player)
	_hold(player, family, direction)


func _climb_out(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_StairWarp.
	match _state:
		0:
			_screen.host.objects.freeze_except_player()
			_state = 1
		1:
			if not _free(player):
				return RUN
			if _shake > 0: # The dismount's delay.
				_shake -= 1
				return RUN
			player.priority = 1
			_walk_in_place(player, &"in_place_normal", player.facing)
			requests.append({"kind": "sound", "name": "exit"})
			_state = 2
		_:
			_climb(player, Vector2i(_slope.x, _slope.y if _slope.y > 0 or _clock > 6 else 0))
			_clock += 1
			if Gen3ObjectEvents.held_movement_status(player) == 1:
				_walk_in_place(player, &"in_place_normal", player.facing)
			if _state == 3:
				return DONE if _gone() else RUN
			if _clock >= STAIR_FADE:
				_state = 3
				return FADE
	return RUN


func _climb_in(player: Gen3ObjectEvents.ObjectEvent, _requests: Array) -> int: # Task_ExitStairs.
	match _state:
		0:
			_walk_in_place(player, &"in_place_fast", Gen3ObjectEvents.Direction.WEST if _slope.x > 0 else Gen3ObjectEvents.Direction.EAST)
			_climb(player, _slope * STAIR_STEPS)
			_clock = STAIR_STEPS
			_state = 1
		1:
			_climb(player, -_slope if _clock > 0 else -_climbed)
			_clock -= 1
			if _clock < 0:
				_state = 2
		2:
			if _screen.weather.is_not_fading_in():
				return DONE
	return RUN


func _fall(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_FallWarpFieldEffect.
	match _state:
		0:
			_stop()
			player.invisible = true
			_hold(player, &"face", player.facing)
			_kept.z = player.subsprite_mode
			_raise(player)
			_state = 1
		1:
			if _screen.weather.is_not_fading_in():
				_state = 2
		2:
			player.jump_y = _above(player)
			player.invisible = false
			_speed = 1
			requests.append({"kind": "sound", "name": "fall"})
			_state = 3
		3:
			_drop(player, requests)
		4:
			_pan(_shake)
			_shake = -_shake
			_clock += 1
			if _clock & 3 == 0:
				_shake >>= 1
			if _shake == 0:
				_state = 5
		5:
			_screen.host.objects.unfreeze_all()
			return _finish()
	return RUN


func _drop(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> void:
	player.jump_y += _speed
	_speed = mini(_speed * 2, 8)
	if player.jump_y >= -16 and player.fixed_priority:
		player.fixed_priority = false
		player.subsprite_mode = _kept.z
		player.trigger_ground_effects = true
	if player.jump_y < 0:
		return
	player.jump_y = 0
	requests.append({"kind": "sound", "name": "m_strength"})
	_screen.host.objects.land(player, requests)
	_shake = 4
	_state = 4


func _launch(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_LavaridgeGymB1FWarp.
	match _state:
		0:
			if _clock == 0:
				_stop()
				player.fixed_priority = true
				_shake = 1
			_pan(_shake)
			_shake = -_shake
			_clock += 1
			if _clock == 8:
				_clock = 0
				_state = 1
		1:
			if _clock == 0:
				_speed = 1
				_start_ash(player, Gen3ObjectEvents.ASH_LAUNCH, requests)
				requests.append({"kind": "sound", "name": "m_explosion"})
			_rumble()
			if _clock > 6:
				_rise(player)
			if _shake == 0 and _hidden:
				_state = 2
		2:
			_state = 3
			return FADE
		3:
			return _finish() if _gone() else RUN
	return RUN


func _rumble() -> void: # The camera shakes harder up to 4 pixels, then eases once the player is well up.
	_pan(_shake)
	_shake = -_shake
	_clock += 1
	if _clock <= 17:
		if _clock & 1 == 0 and _shake <= 3:
			_shake *= 2
	elif _clock & 4 == 0 and _shake > 0:
		_shake >>= 1


func _rise(player: Gen3ObjectEvents.ObjectEvent) -> void:
	if player.jump_y > _above(player):
		player.jump_y -= _speed
		_speed = mini(_speed + 1, 8)
	else:
		_hidden = true
	if not _raised and player.jump_y < -16:
		_raised = true
		_raise(player)


func _start_ash(player: Gen3ObjectEvents.ObjectEvent, effect: int, requests: Array) -> void:
	var objects: Gen3ObjectEvents = _screen.host.objects
	_puff = objects.start_effect_sprite(player, objects.objects.find(player), effect, 0, false, requests)


func _puffed() -> bool: # The puff's third frame hides the player, or shows them.
	return _puff.is_empty() or (_puff["anim"] as Gen3SpriteAnim).cmd_index > 1


func _sink(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_LavaridgeGym1FWarp.
	match _state:
		0:
			_stop()
			player.fixed_priority = true
			_state = 1
		1:
			if not _free(player):
				return RUN
			if _clock > 3:
				_start_ash(player, Gen3ObjectEvents.ASH_PUFF, requests)
				_state = 2
				return RUN
			_clock += 1
			_hold(player, &"in_place_faster", player.facing)
			requests.append({"kind": "sound", "name": "lavaridge_fall_warp"})
		2:
			if _puffed():
				player.invisible = true
				_state = 3
		3:
			if not _screen.host.objects.field_effect_active(Gen3ObjectEvents.ASH_PUFF):
				_state = 4
				return FADE
		4:
			return _finish() if _gone() else RUN
	return RUN


func _pop_out(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_LavaridgeGymB1FWarpExit.
	match _state:
		0:
			_stop()
			player.invisible = true
			_state = 1
		1:
			if _screen.weather.is_not_fading_in():
				_start_ash(player, Gen3ObjectEvents.ASH_PUFF, requests)
				_state = 2
		2:
			if _puffed():
				player.invisible = false
				requests.append({"kind": "sound", "name": "m_dig"})
				_hold(player, &"jump", Gen3ObjectEvents.Direction.EAST)
				_state = 3
		3:
			if _free(player):
				_screen.host.objects.unfreeze_all()
				return _finish()
	return RUN


func _sprite_y(player: Gen3ObjectEvents.ObjectEvent) -> int: # `sprite->y`, which `gSpriteCoordOffsetY` is added to.
	var objects: Gen3ObjectEvents = _screen.host.objects
	var info: Dictionary = objects.graphics_info(player.graphics_id)
	return -_above(player) - int(info.get("height", 0)) / 2 - objects.camera.sprite_coord_offset().y


func _spin(player: Gen3ObjectEvents.ObjectEvent) -> int: # TrySpinPlayerForWarp: the way the player turns, or still faces.
	_clock = mini(_clock + 1, SPIN_DELAY)
	if _clock < SPIN_DELAY or Gen3ObjectEvents.held_movement_status(player) == 0:
		return player.facing
	var to: int = Gen3FieldWarp.SPIN_TURNS[player.facing]
	Gen3ObjectEvents.clear_held_movement(player)
	_hold(player, &"face", to)
	_clock = 0
	return to


func _lift(player: Gen3ObjectEvents.ObjectEvent, priority: int) -> void: # The spin leaves `SUBSPRITES_OFF` behind it.
	_kept = Vector3i(player.priority, player.subpriority, 0)
	player.fixed_priority = true
	player.priority = priority
	player.subpriority = 0
	player.subsprite_mode = Gen3ObjectSprites.Subsprites.OFF


func _spin_out(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_SpinExitWarp, FRLG's Task_TeleportWarp.
	match _state:
		0:
			_screen.host.objects.freeze_except_player()
			requests.append({"kind": "sound", "name": "warp_in"})
			_state = 1
		2:
			_state = 3
			return FADE
		3:
			return DONE if _gone() else RUN
	if _state == 1 and not _raised:
		if not _free(player):
			return RUN
		_raised = true
		spin_facing = player.facing
		_speed = 1
		_height = (_sprite_y(player) + player.jump_y) * 16
		_lift(player, 0)
	if _state == 1:
		_spin(player)
		_height -= _speed
		_speed += 3
		player.jump_y = (_height >> 4) - _sprite_y(player)
		if (_height >> 4) + _screen.host.objects.camera.pixel_offset.y < OFF_SCREEN_Y:
			_state = 2
	return RUN


func _spin_in(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> int: # Task_SpinEnterWarp, FRLG's Task_TeleportWarpIn.
	if _state == 0:
		_screen.host.objects.freeze_except_player()
		requests.append({"kind": "sound", "name": "warp_out"})
		_hold(player, &"face", Gen3FieldWarp.SPIN_TURNS[spin_facing])
		_lift(player, 1)
		_speed = 116
		_height = OFF_SCREEN_Y * 16
		_shake = 0
		_state = 1
	if _state == 4:
		if not _screen.weather.is_not_fading_in():
			return RUN
		_screen.host.objects.unfreeze_all()
		return DONE
	var facing: int = _spin(player)
	match _state:
		1:
			_height += _speed
			_speed = maxi(_speed - 3, 4)
			player.jump_y = mini((_height >> 4) - _sprite_y(player), 0)
			_state = 2 if player.jump_y == 0 else 1
		2:
			_shake += 1
			_state = 3 if _shake > 8 else 2
		3:
			if facing == spin_facing:
				player.fixed_priority = false
				player.priority = _kept.x
				player.subpriority = _kept.y
				_state = 4
	return RUN
