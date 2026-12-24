class_name Gen3FieldWarp
extends RefCounted # Ruby's `field_fadetransition.c`, FRLG's and Emerald's `field_screen_effect.c`: the tasks leaving and entering a map.

enum Task { NONE, ENTER_DOOR, LEAVE, EXIT_DOOR, EXIT_NON_ANIM_DOOR, EXIT_NON_DOOR, ESCAPE_OUT, ESCAPE_IN, TELEPORT_OUT, TELEPORT_IN, SCENE_OUT, SCENE_IN, CROSSING }

const SPIN_TURNS: Array[int] = [1, 3, 4, 2, 1]
const TELEPORT_HEIGHT: int = Gen3ObjectEvents.DISPLAY_HEIGHT + 8
const ESCAPE_HEIGHT: int = 88
const WHITE_FADE_DELAY: int = 8
const FRLG_DOOR_FADE_DELAY: int = 3
const FRLG_DOOR_OPEN_DELAY: int = 25
const FRLG_DOOR_CLOSE_DELAY: int = 14
const SOUNDS: Dictionary = {"warp": "exit", "teleport": "warp_in", "warpteleport": "warp_in", "mossdeep_gym": "warp_in",
	"warpmossdeepgym": "warp_in"} # What each `Do*Warp` plays; a mode absent here plays none.
const ARRIVAL_SOUNDS: Dictionary = {"teleport": "warp_out", "warpteleport": "warp_out", "mossdeep_gym": "warp_out",
	"warpmossdeepgym": "warp_out"} # What each `FieldCB_*WarpExit` without a scene plays.
const WHITE_MODES: Array[String] = ["warpwhitefade"]
const UNFADED_MODES: Array[String] = ["warpspinenter"]

var task: int = Task.NONE
var preview: Gen3MapPreview # What covers the map just entered, or null.
var _state: int = 0
var _timer: int = 0
var _timer_b: int = 0
var _door := Vector2i.ZERO
var _from_white: bool = false
var _mode: String = ""
var _vertical_speed: int = 0
var _spin_delay: int = 0
var _turns: int = 0
var _facing: int = 0
var _player_priority: Vector3i
var _scene: Gen3WarpScene
var _screen_ref: WeakRef
var _screen: Gen3FieldScreen:
	get: return _screen_ref.get_ref()


func _init(screen: Gen3FieldScreen) -> void:
	_screen_ref = weakref(screen)
	_scene = Gen3WarpScene.new(screen)


func active() -> bool:
	return task != Task.NONE


func begin(request: Dictionary, requests: Array) -> void: # The host's `warp` request: the `Do*Warp` its mode names; one without its own presentation fades as `DoDiveWarp` does.
	var mode: String = request["mode"]
	_mode = mode
	_from_white = mode in WHITE_MODES
	_state = 0
	_timer = 0
	_timer_b = 0
	if mode in [Gen3Warp.ESCAPE, Gen3Warp.TELEPORT_MOVE]:
		_screen.host.objects.freeze_except_player()
		_reset_spin(_screen.host.avatar.object().facing)
		task = Task.ESCAPE_OUT if mode == Gen3Warp.ESCAPE else Task.TELEPORT_OUT
		return
	if mode in ["door", "warpdoor"]:
		task = Task.ENTER_DOOR
		return
	if _scene.leave(request):
		task = Task.SCENE_OUT
		return
	if _from_white:
		_screen.weather.fade_screen(Gen3FieldWeather.Fade.TO_WHITE, WHITE_FADE_DELAY)
	elif mode not in UNFADED_MODES:
		_fade_out()
	if SOUNDS.has(mode):
		requests.append({"kind": "sound", "name": SOUNDS[mode]})
	task = Task.LEAVE


func step(requests: Array) -> void:
	if preview != null and preview.step():
		preview = null
	match task:
		Task.CROSSING: land()
		Task.ENTER_DOOR: _enter_door(requests)
		Task.LEAVE: _leave()
		Task.EXIT_DOOR: _exit_door()
		Task.EXIT_NON_ANIM_DOOR: _exit_non_anim_door()
		Task.EXIT_NON_DOOR: _exit_non_door()
		Task.ESCAPE_OUT: _escape_out(requests)
		Task.ESCAPE_IN: _escape_in(requests)
		Task.TELEPORT_OUT: _teleport_out(requests)
		Task.TELEPORT_IN: _teleport_in(requests)
		Task.SCENE_OUT, Task.SCENE_IN: _step_scene(requests)


func arrive(mode: String = "") -> void: # FieldCB_DefaultWarpExit and FieldCB_WarpExitFadeFromWhite, on a map that just loaded.
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	var behavior: int = host.objects.camera.grid.behavior_at(player.current.x, player.current.y) & 0xFF
	_from_white = mode in WHITE_MODES
	_state = 0
	_timer = 0
	_timer_b = 0
	host.objects.events.controls_locked = true
	if mode == Gen3Porthole.MODE:
		var sea := Gen3Porthole.new(_screen)
		_screen.scene = func(requests: Array) -> bool: return sea.step(requests)
		_fade_in(0)
		return
	if mode in [Gen3Warp.ESCAPE, Gen3Warp.TELEPORT_MOVE]:
		host.objects.freeze_except_player()
		player.invisible = true
		_reset_spin(player.facing)
		task = Task.ESCAPE_IN if mode == Gen3Warp.ESCAPE else Task.TELEPORT_IN
		_fade_in(0)
		return
	if _scene.arrive(mode, behavior):
		task = Task.SCENE_IN
	elif ARRIVAL_SOUNDS.has(mode):
		_screen.request({"kind": "sound", "name": ARRIVAL_SOUNDS[mode]})
		task = Task.EXIT_NON_DOOR
	elif host.input.is_door(behavior):
		task = Task.EXIT_DOOR
		if host.avatar.frlg:
			_screen.vram.palette.faded.fill(_fill_color())
			return
	elif host.input.is_non_anim_door(behavior):
		task = Task.EXIT_NON_ANIM_DOOR
	else:
		task = Task.EXIT_NON_DOOR
	_fade_in(WHITE_FADE_DELAY if _from_white else 0)


func _step_scene(requests: Array) -> void:
	match _scene.step(requests):
		Gen3WarpScene.FADE: _fade_out()
		Gen3WarpScene.DONE when task == Task.SCENE_OUT: _load()
		Gen3WarpScene.DONE: _finish()


func _fade_out() -> void: # WarpFadeOutScreen: into a cave is to white.
	var data: GameData = _screen.data
	var camera: Gen3FieldCamera = _screen.host.objects.camera
	var target: Dictionary = _screen.host.warps.destination
	var to: Dictionary = data.world_map_header(int(target["group"]), int(target["number"]))
	var to_type: int = int(to.get("map_type", 0))
	var entering: bool = Gen3MapTransition.crosses(int(camera.header.get("map_type", 0)), to_type) and Gen3MapTransition.pictured(data, camera.header, to) != Gen3MapTransition.CAVE
	_screen.weather.fade_screen(Gen3FieldWeather.Fade.TO_WHITE if entering else Gen3FieldWeather.Fade.TO_BLACK, 0)


func _fade_in(delay: int) -> void: # WarpFadeInScreen: out of a cave is from white.
	var white: bool = _from_white or _leaves_cave()
	_screen.vram.palette.faded.fill(_fill_color())
	_screen.weather.fade_screen(Gen3FieldWeather.Fade.FROM_WHITE if white else Gen3FieldWeather.Fade.FROM_BLACK, delay)


func _fill_color() -> int: # FillPalBufferWhite is 0xFFFF, so bytes do.
	return 0xFF if _from_white or _leaves_cave() else 0


func _leaves_cave() -> bool:
	var camera: Gen3FieldCamera = _screen.host.objects.camera
	var last: Dictionary = _screen.host.warps.last
	if last.is_empty():
		return false
	var from_type: int = int(_screen.data.world_map_header(int(last["group"]), int(last["number"])).get("map_type", 0))
	return Gen3MapTransition.crosses(int(camera.header.get("map_type", 0)), from_type)


func _leave() -> void: # Task_WarpAndLoadMap, or FRLG's Task_Teleport2Warp.
	match _state:
		0:
			_screen.host.objects.freeze_except_player()
			_state = 1
		1:
			if not _screen.vram.palette.fade_active and not _screen.hears(&"map_music"):
				_state = 2
		2:
			_load()


func _load() -> void: # `CB2_LoadMap`: what [Gen3MapTransition] shows comes before the map; a host without pages lands a frame later.
	var crossing: Dictionary = Gen3MapTransition.between(_screen)
	if crossing.is_empty():
		land()
		return
	task = Task.CROSSING
	_screen.request({"kind": "map_transition", "look": crossing})


func land() -> void: # `CB2_LoadMap2`.
	task = Task.NONE
	var from: Dictionary = _screen.host.objects.camera.header
	_screen.load_warp()
	var to: Dictionary = _screen.host.objects.camera.header
	preview = Gen3MapPreview.new(_screen, int(to["region_map_section"])) if Gen3MapTransition.pictured(_screen.data, from, to) == Gen3MapTransition.FOREST else null
	arrive(_mode)


func _reset_spin(facing: int) -> void:
	_facing = facing
	_spin_delay = 0
	_turns = 0


func _spin_ready(player: Gen3ObjectEvents.ObjectEvent) -> bool:
	if Gen3ObjectEvents.movement_overridden(player) and Gen3ObjectEvents.clear_held_movement_if_finished(player) != 1:
		return false
	_spin_delay = maxi(_spin_delay - 1, 0)
	return _spin_delay == 0


func _turn(player: Gen3ObjectEvents.ObjectEvent) -> void:
	var host: Gen3ScriptHost = _screen.host
	host.objects.set_held_movement(player, host.avatar.action(&"face", SPIN_TURNS[player.facing]))


func _teleport_out(requests: Array) -> void: # field_effect.c's TeleportWarpOutFieldEffect_*.
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	match _state:
		0:
			Gen3ObjectEvents.clear_held_movement_if_finished(player)
			_teleport_turn(player, 8)
			if _turns == 8:
				host.avatar.set_surf_bob(Gen3ObjectEvents.Bob.JUST_MON)
				player.jump_y = 0
				_vertical_speed = 1
				_spin_delay = 4
				_timer = 8
				_state = 1
				requests.append({"kind": "sound", "name": "warp_in"})
		1:
			_teleport_turn(player, 4)
			player.jump_y -= _vertical_speed
			_timer -= 1
			if _timer == 0:
				_vertical_speed = mini(_vertical_speed * 2, 8)
				_timer = 4
			if player.jump_y < -8 and not player.fixed_priority:
				_raise_teleport_player(player)
			if player.jump_y <= -TELEPORT_HEIGHT:
				_fade_out()
				_state = 2
		2:
			if not _screen.vram.palette.fade_active:
				_load()


func _teleport_in(requests: Array) -> void: # TeleportWarpInFieldEffect_* uses y2, leaving the camera fixed.
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	match _state:
		0:
			if not _faded_in():
				return
			var info: Dictionary = host.objects.graphics_info(player.graphics_id)
			player.jump_y = -(Gen3ObjectSprites.corner(player, info, host.objects.camera.screen_origin()).y
				+ int(info.get("height", 0)))
			player.invisible = false
			_raise_teleport_player(player)
			_vertical_speed = 8
			requests.append({"kind": "sound", "name": "warp_in"})
			_state = 1
		1:
			_teleport_drop(player)
		2:
			_teleport_turn(player, 8)
			if _turns > 4 and player.facing == _facing:
				_finish_spin(player)


func _teleport_drop(player: Gen3ObjectEvents.ObjectEvent) -> void:
	player.jump_y = mini(player.jump_y + _vertical_speed, 0)
	if player.jump_y >= -8 and player.fixed_priority:
		_restore_player_priority(player)
		Gen3ObjectEvents.free_priority(player)
	if player.jump_y >= -48 and player.jump_y % 2 == 0:
		_vertical_speed = maxi(_vertical_speed - 1, 1)
	_teleport_turn(player, 4)
	if player.jump_y == 0:
		# TeleportWarpInFieldEffect_SpinGround compares with the saved subsprite mode (normally DIR_SOUTH).
		_reset_spin(_player_priority.z if _player_priority.z != Gen3ObjectSprites.Subsprites.OFF else _facing)
		_state = 2


func _teleport_turn(player: Gen3ObjectEvents.ObjectEvent, delay: int) -> void:
	_spin_delay -= 1
	if _spin_delay <= 0:
		Gen3ObjectEvents.turn(player, SPIN_TURNS[player.facing])
		_spin_delay = delay
		_turns += 1


func _raise_teleport_player(player: Gen3ObjectEvents.ObjectEvent) -> void:
	_player_priority = Vector3i(player.priority, player.subpriority, player.subsprite_mode)
	player.fixed_priority = true
	player.priority = 1
	if player.subsprite_mode != Gen3ObjectSprites.Subsprites.OFF:
		player.subsprite_mode = Gen3ObjectSprites.Subsprites.IGNORE_PRIORITY


func _escape_out(requests: Array) -> void: # EscapeRopeWarpOutEffect_Spin.
	var avatar: Gen3PlayerAvatar = _screen.host.avatar
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	_timer += 1
	if avatar.frlg:
		if _timer == 20:
			requests.append({"kind": "sound", "name": "warp_in"})
		if _timer > 60 and player.jump_y > -ESCAPE_HEIGHT:
			player.jump_y -= 8
			if player.jump_y == -16:
				_raise_player(player)
			if player.jump_y == -ESCAPE_HEIGHT:
				_fade_out()
	elif _timer == 64:
		_fade_out()
	var ready: bool = _spin_ready(player)
	var faded: bool = _timer >= (60 + ESCAPE_HEIGHT / 8 if avatar.frlg else 64) and not _screen.vram.palette.fade_active
	if faded and (ready or avatar.frlg):
		_load()
	elif ready:
		_turn(player)
		_turns = mini(_turns + 1, 12)
		_spin_delay = (12 >> _turns) if avatar.frlg else (8 >> (_turns >> 2))


func _escape_in(requests: Array) -> void: # EscapeRopeWarpInEffect_Spin.
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	if _state == 0:
		if _faded_in():
			_state = 1
			if host.avatar.frlg:
				requests.append({"kind": "sound", "name": "warp_out"})
				player.jump_y = -ESCAPE_HEIGHT
				_raise_player(player)
		return
	if host.avatar.frlg:
		_escape_drop(player, requests)
	elif _spin_ready(player):
		if _turns >= 32 and player.facing == _facing:
			_finish_spin(player)
			return
		_turn(player)
		_turns = mini(_turns + 1, 32)
		_spin_delay = _turns >> 2
	player.invisible = not host.avatar.frlg and not player.invisible


func _escape_drop(player: Gen3ObjectEvents.ObjectEvent, requests: Array) -> void:
	_timer += 1
	if player.jump_y < 0:
		player.jump_y += 4
		if player.jump_y == -16:
			_restore_player_priority(player)
		if player.jump_y == 0:
			requests.append({"kind": "sound", "name": "click"})
	if _timer > 8 and _spin_ready(player):
		if _timer >= 50 and player.facing == _facing:
			_finish_spin(player)
			return
		_turn(player)
		_turns = mini(_turns + 1, 12)
		_spin_delay = 12 >> _turns


func _raise_player(player: Gen3ObjectEvents.ObjectEvent) -> void:
	_player_priority = Vector3i(player.priority, player.subpriority, player.subsprite_mode)
	player.fixed_priority = true
	player.priority = 1
	player.subpriority = 0
	player.subsprite_mode = Gen3ObjectSprites.Subsprites.OFF


func _restore_player_priority(player: Gen3ObjectEvents.ObjectEvent) -> void:
	player.priority = _player_priority.x
	player.subpriority = _player_priority.y
	player.subsprite_mode = _player_priority.z


func _finish_spin(player: Gen3ObjectEvents.ObjectEvent) -> void:
	player.invisible = false
	player.fixed_priority = false
	_screen.host.objects.unfreeze_all()
	_finish()


func _enter_door(requests: Array) -> void: # Task_DoDoorWarp.
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	match _state:
		0:
			host.objects.freeze_except_player()
			_door = player.current + Vector2i.UP
			requests.append({"kind": "sound", "name": _screen.doors.sound(_door)})
			_screen.doors.open(_door)
			_state = 1
		1:
			if not _screen.doors.running:
				if player.held_movement_active:
					Gen3ObjectEvents.clear_held_movement(player)
				host.objects.set_held_movement(player, host.avatar.action(&"walk_normal", Gen3ObjectEvents.Direction.NORTH))
				_state = 2
		2:
			if host.avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION:
				_screen.doors.close(_door)
				Gen3ObjectEvents.clear_held_movement_if_finished(player)
				player.invisible = true
				_state = 3
		3:
			if not _screen.doors.running:
				_state = 4
		4:
			_fade_out()
			_state = 0
			task = Task.LEAVE


func _exit_door() -> void:
	if _screen.host.avatar.frlg:
		_exit_door_frlg()
		return
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	match _state:
		0:
			player.invisible = true
			host.objects.freeze_except_player()
			_door = player.current
			_screen.doors.set_opened(_door)
			_state = 1
		1:
			if _faded_in():
				_walk_out(player, Gen3ObjectEvents.Direction.SOUTH)
				_state = 2
		2:
			if host.avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION:
				_screen.doors.close(_door)
				Gen3ObjectEvents.clear_held_movement_if_finished(player)
				_state = 3
		3:
			if not _screen.doors.running:
				host.objects.unfreeze_all()
				_state = 4
		4:
			_finish()


func _exit_door_frlg() -> void: # FRLG's Task_ExitDoor opens the door after the fade starts and starts closing it 14 frames into the walk.
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	match _state:
		0:
			player.invisible = true
			host.objects.freeze_except_player()
			_fade_in(FRLG_DOOR_FADE_DELAY)
			_state = 1
		1:
			_timer += 1
			if _timer == FRLG_DOOR_OPEN_DELAY:
				_door = player.current
				_screen.request({"kind": "sound", "name": _screen.doors.sound(_door)})
				_screen.doors.open(_door)
				_state = 2
		2:
			if not _screen.doors.running:
				_walk_out(player, Gen3ObjectEvents.Direction.SOUTH)
				_state = 3
		3:
			_timer_b += 1
			if _timer_b == FRLG_DOOR_CLOSE_DELAY:
				_screen.doors.close(_door)
				_state = 4
		4:
			if _faded_in() and host.avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION and not _screen.doors.running:
				Gen3ObjectEvents.clear_held_movement_if_finished(player)
				_state = 5
		5:
			host.objects.unfreeze_all()
			_finish()


func _exit_non_anim_door() -> void:
	var host: Gen3ScriptHost = _screen.host
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	match _state:
		0:
			player.invisible = true
			host.objects.freeze_except_player()
			_state = 1
		1:
			if _faded_in():
				_walk_out(player, player.facing)
				_state = 2
		2:
			if host.avatar.tile_state != Gen3PlayerAvatar.Tile.TRANSITION:
				host.objects.unfreeze_all()
				_state = 3
		3:
			_finish()


func _exit_non_door() -> void:
	match _state:
		0:
			_screen.host.objects.freeze_except_player()
			_state = 1
		1:
			if _faded_in():
				_screen.host.objects.unfreeze_all()
				_finish()


func _walk_out(player: Gen3ObjectEvents.ObjectEvent, direction: int) -> void:
	var host: Gen3ScriptHost = _screen.host
	player.invisible = false
	host.objects.set_held_movement(player, host.avatar.action(&"walk_normal", direction))


func _faded_in() -> bool: # WaitForWeatherFadeIn, FRLG's `FieldFadeTransitionBackgroundEffectIsFinished`.
	return _screen.weather.is_not_fading_in() and preview == null


func _finish() -> void:
	task = Task.NONE
	_screen.host.objects.events.controls_locked = false
