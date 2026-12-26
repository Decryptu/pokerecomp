class_name Gen4FieldWarps
extends RefCounted
## Leaving a map and coming into the next (`unk_02056B30.c`, `field_map_change.c`), told step by step to the field.

enum Kind { FADE, DOOR, MOVING_STAIRS, STAIRS, INTO_CAVE, OUT_OF_CAVE, INDOORS, LADDER, LADDER_DOWN }
enum Travel { FLY, TELEPORT, ESCAPE_ROPE, DIG } ## From another map altogether, with a picture of its own.

const DOOR_TAG: int = 1
const STAIRS_TAG: int = 2
const FADE_STEPS: int = 6
const CAVE_WIPE: int = 16 ## `FADE_TYPE_*`
const DOOR_WIPE: int = 9
const WIPES: Array[int] = [3, 5, 7, 39] ## Into the open, by the way faced.
const TURN_BACK: int = 7 ## The frames of a spin tile's step.
const SPIN: Array[int] = [2, 3, 1, 0] ## `ov5_021E11E0`
const TOWER_FRAMES: int = 24
const TOWER_VIEW: int = 0x5C1
const TOWER_CLIP := Vector2(150.0, 1110.0)
const TOWERS: Dictionary[int, Dictionary] = { ## `ov01_02206428`: the camera draws back from two towers, by the model of the door.
	61: {"angle": 0xE882, "offset": Vector3(0.0, 0x5D4C3, -0x23FBD) / 4096.0, "distance": 0x29AEC1 / 4096.0},
	224: {"angle": 0xE262, "offset": Vector3(0.0, 0x5209B, -0x39426) / 4096.0, "distance": 0x2C7EC1 / 4096.0},
}
const PICTURE_STEPS: int = 16
const PICTURE_HELD: int = 60 ## Frames, or until A.
const PICTURE_GOES: int = 32

var _field: Gen4Field
var _ladders: Gen4FieldLadders


func _init(field: Gen4Field) -> void:
	_field = field
	_ladders = Gen4FieldLadders.new(field)


static func kind_between(from: Dictionary, to: Dictionary) -> int: ## `sub_02056C18`
	if is_cave(from):
		return Kind.OUT_OF_CAVE if is_outdoors(to) else Kind.INDOORS
	if is_outdoors(from):
		return Kind.INTO_CAVE if is_cave(to) else (Kind.INDOORS if is_building(to) else Kind.FADE)
	return Kind.INDOORS if is_building(from) and is_building(to) else Kind.FADE


static func is_cave(header: Dictionary) -> bool:
	return header.get("type", 0) == 3


static func is_outdoors(header: Dictionary) -> bool:
	return header.get("type", 0) in [1, 2]


static func is_building(header: Dictionary) -> bool:
	return header.get("type", 0) in [4, 5]


func take(to: Dictionary, kind: int) -> void: ## `sub_02056CFC`
	await _field.follower.leave_for(to.map)
	_field.music.leave_for(_field.song_of(to.map))
	var pictured: bool = not is_cave(_field.header) and not Gen4PlacePicture.members(_field.files, to.map).is_empty()
	await _leave(kind)
	await _field.change_map(to)
	_step_back(kind)
	while _field.music.fading():
		await _field.ticked
	_field.play_music()
	if not is_building(_field.header): ## `FieldSystem_RequestLocationName`
		_field.show_name()
	if pictured:
		await _show_picture(kind == Kind.LADDER_DOWN)
	else:
		await _arrive(kind)


func _show_picture(climbs: bool) -> void: ## `Task_MapPreviewGraphic_ShowImage`: instead of all that [method _arrive] does.
	_field.put({"kind": "place_picture", "map": _field.map, "part": _field.clock.part()})
	_field.start_fade(false, PICTURE_STEPS, 1, 1)
	await _field.wait_fade()
	for frame: int in PICTURE_HELD:
		await _field.ticked
		if _field.pad.hit(PokeButton.A):
			break
	_field.put({"kind": "place_picture_goes"})
	if climbs:
		_ladders.come_down()
	for frame: int in PICTURE_GOES:
		await _field.ticked


func jump(to: Dictionary) -> void: ## `FieldTask_ChangeMapFull`: a script's own warp, which fades by itself.
	_field.music.leave_for(_field.song_of(to.map))
	await _field.change_map(to)
	while _field.music.fading():
		await _field.ticked
	_field.play_music()


func step_through(to: Dictionary) -> void: ## `FieldTask_MapChangeWarp`: a warp panel.
	await _field.follower.vanish()
	await _field.ask({"kind": "warp_effect", "out": true})
	await jump(to)
	_field.follower.call_back(true)
	_field.follower.pops = true
	await _field.ask({"kind": "warp_effect", "out": false})


func travel(to: Dictionary, how: int, together: bool = how == Travel.ESCAPE_ROPE) -> void: ## `FieldTask_MapChangeFly`, `FieldTask_MapChangeByFieldWarp`
	var row: Dictionary = {"kind": "travel", "how": how, "out": true}
	if together and _field.follower.body() != null:
		row["mate"] = _field.follower.body()
	await _field.ask(row)
	_field.music.leave_for(_field.song_of(to.map))
	_field.player.change(Gen4FieldPlayer.Ride.WALK)
	await _field.change_map(to)
	_field.follower.call_back(true)
	while _field.music.fading():
		await _field.ticked
	_field.state.set_flag(Gen4FieldFlags.SAFARI, false)
	if how == Travel.FLY or how == Travel.TELEPORT:
		_field.roamers.scatter()
	_field.play_music()
	_field.ambience.listen()
	_field.show_name()
	await _field.ask({"kind": "travel", "how": how, "out": false})


func fade(out: bool, wipe: int = -1, white: bool = false) -> void:
	_field.start_fade(out, FADE_STEPS, 1, wipe if wipe >= 0 else (0 if out else 1), white)
	await _field.wait_fade()


func _leave(kind: int) -> void:
	match kind:
		Kind.DOOR:
			await _go_in()
			await fade(true)
		Kind.MOVING_STAIRS:
			await _ride_off()
		Kind.STAIRS:
			await _walk(Gen4ObjectAction.WALK_SLOW, _field.player.body.facing)
			_field.sound(&"SEQ_SE_DP_KAIDAN2")
			await fade(true)
		Kind.INTO_CAVE:
			_field.sound(&"SEQ_SE_DP_KAIDAN2")
			_zoom(true)
			await fade(true, CAVE_WIPE)
		Kind.OUT_OF_CAVE:
			_field.player.body.hidden = true
			_field.sound(&"SEQ_SE_DP_KAIDAN2")
			_zoom(true)
			await fade(true, -1, true)
		_:
			if kind >= Kind.LADDER:
				await _ladders.leave(kind == Kind.LADDER)
			_field.sound(&"SEQ_SE_DP_KAIDAN2")
			await fade(true)


func _arrive(kind: int) -> void:
	var body: Gen4Object = _field.player.body
	if kind == Kind.MOVING_STAIRS:
		await _ride_on()
	elif kind == Kind.STAIRS:
		_field.start_fade(false, FADE_STEPS, 1, 1)
		await _walk_on(Gen4ObjectAction.WALK_SLOW)
		await _field.wait_fade()
	elif kind >= Kind.LADDER:
		_field.start_fade(false, FADE_STEPS, 1, 1)
		await _ladders.arrive(kind == Kind.LADDER)
	elif _field.ground.behaviour(body.tile.x, body.tile.z) == Gen4FieldTiles.DOOR and kind != Kind.OUT_OF_CAVE:
		await _come_out()
	else:
		var wipe: int = WIPES[body.facing] if kind == Kind.FADE else 1
		if kind == Kind.OUT_OF_CAVE and body.facing == Gen4Object.Way.SOUTH and _field.is_heartgold() \
				and _field.props.hold_door(_field.ground, body.tile.x, body.tile.z, DOOR_TAG):
			await _come_out(true)
			return
		if kind == Kind.FADE or kind == Kind.OUT_OF_CAVE:
			_zoom(false)
		await _step_in(wipe, kind == Kind.OUT_OF_CAVE)


func _step_in(wipe: int, white: bool) -> void: ## `ov5_021D5020` and its like: facing south, a step into the open.
	var body: Gen4Object = _field.player.body
	_field.start_fade(false, FADE_STEPS, 1, wipe, white)
	if body.facing == Gen4Object.Way.SOUTH:
		body.hidden = true
		await _field.ticked
		body.hidden = false
		await _walk_on(Gen4ObjectAction.WALK)
	else:
		body.hidden = false
	await _field.wait_fade()


func _step_back(kind: int) -> void: ## `sub_02057300`, `sub_02057368`: where the stairs begin.
	var body: Gen4Object = _field.player.body
	var way: int = body.facing
	if kind == Kind.STAIRS:
		if body.under == Gen4FieldTiles.STAIRS_EAST:
			way = Gen4Object.Way.WEST
		elif body.under == Gen4FieldTiles.STAIRS_WEST:
			way = Gen4Object.Way.EAST
	elif kind >= Kind.LADDER:
		_ladders.hang(kind == Kind.LADDER)
		return
	elif kind != Kind.MOVING_STAIRS:
		return
	body.put(body.ahead(Gen4Object.opposite(way)), way)
	_field.settle(body)


func _walk(action: int, way: int) -> void:
	var body: Gen4Object = _field.player.body
	body.order(action + way)
	await _field.ticked
	while not body.finished():
		await _field.ticked
	body.release()


func _walk_on(action: int) -> void: ## The first step on the new map, after which `ov01_02205790` has the follower wait for the next.
	_field.follower.stay_in()
	await _walk(action, _field.player.body.facing)
	_field.follower.call_back(true)


func _zoom(nearer: bool) -> void: ## `ov5_021D4798` and `ov5_021D47DC`: the camera leans in, or eases back.
	_field.put({"kind": "camera_zoom", "nearer": nearer})


func _go_in() -> void: ## `ov5_021D433C`: the door opens, and closes behind the player; `ov01_021E90E4` leaves it open.
	var body: Gen4Object = _field.player.body
	var props: Gen4FieldProps = _field.props
	var ahead: Vector3i = body.tile
	if not props.hold_door(_field.ground, ahead.x, ahead.z, DOOR_TAG, true):
		return
	var tower: Dictionary = TOWERS.get(props.model_of(DOOR_TAG), {}) if _field.is_heartgold() else {}
	if not tower.is_empty():
		_field.put({"kind": "camera_path", "frames": TOWER_FRAMES, "half_view": TOWER_VIEW, "clip": TOWER_CLIP}.merged(tower))
		await _field.wait(TOWER_FRAMES + 1)
	if props.moves_camera(_field.ground, DOOR_TAG):
		_field.crowd.rest_camera()
		if tower.is_empty():
			_zoom(true)
	props.turn_door(_field.ground, DOOR_TAG, true)
	await _wait_prop(DOOR_TAG)
	await _walk(Gen4ObjectAction.WALK, Gen4Object.Way.NORTH)
	body.hidden = true
	if not _field.is_heartgold():
		props.turn_door(_field.ground, DOOR_TAG, false)
		await _wait_prop(DOOR_TAG)
	props.let_go(DOOR_TAG)


func _come_out(white: bool = false) -> void: ## `ov5_021D453C`; [param white] out of a tower of Johto, `ov01_021E9C40`.
	var body: Gen4Object = _field.player.body
	var props: Gen4FieldProps = _field.props
	body.hidden = not white
	await _field.ticked
	if props.hold_door(_field.ground, body.tile.x, body.tile.z, DOOR_TAG):
		if white or props.moves_camera(_field.ground, DOOR_TAG):
			_zoom(false)
		_field.start_fade(false, FADE_STEPS, 1, 1 if white else DOOR_WIPE, white)
		props.turn_door(_field.ground, DOOR_TAG, true, true)
		await _wait_prop(DOOR_TAG)
		body.hidden = false
		await _walk_on(Gen4ObjectAction.WALK)
		props.turn_door(_field.ground, DOOR_TAG, false, true)
		await _wait_prop(DOOR_TAG)
		props.let_go(DOOR_TAG)
	else:
		_field.start_fade(false, FADE_STEPS, 1, 1)
	await _field.wait_fade()
	body.hidden = false


func _wait_prop(tag: int) -> void:
	await _field.ticked
	while not _field.props.finished(tag):
		await _field.ticked


func _ride_off() -> void: ## `ov5_021D4A24`: carried out of sight, standing still.
	var body: Gen4Object = _field.player.body
	if not _field.props.hold_stairs(_field.ground, body.tile.x, body.tile.z, body.facing, STAIRS_TAG):
		return
	body.frozen = true
	_field.props.play(STAIRS_TAG, 0, &"SEQ_SE_DP_ESUKA")
	await _walk(Gen4ObjectAction.WALK_SLOW, body.facing)
	body.frozen = false
	await fade(true)
	await _leave_stairs()


func _ride_on() -> void: ## `ov5_021D4858`
	var body: Gen4Object = _field.player.body
	if not _field.props.hold_stairs(_field.ground, body.tile.x, body.tile.z, body.facing, STAIRS_TAG):
		_field.start_fade(false, FADE_STEPS, 1, 1)
		return
	_field.start_fade(false, FADE_STEPS, 1, 1)
	body.frozen = true
	_field.props.play(STAIRS_TAG, 0, &"SEQ_SE_DP_ESUKA")
	await _walk(Gen4ObjectAction.WALK_SLOW, body.facing)
	body.frozen = false
	await _walk_on(Gen4ObjectAction.WALK_SLOW)
	await _field.wait_fade()
	await _leave_stairs()


func _leave_stairs() -> void:
	await _wait_prop(STAIRS_TAG)
	_field.props.let_go(STAIRS_TAG)
	_field.put({"kind": "stop_sound", "id": &"SEQ_SE_DP_ESUKA"})


func spin(way: int) -> void: ## `ov5_021E120C`: arrows on the ground that whirl the player along.
	var player: Gen4FieldPlayer = _field.player
	var body: Gen4Object = player.body
	var viridian := _field.features.puzzle as Gen4FieldPuzzleJohtoViridian
	_field.sound(&"SEQ_SE_DP_F209")
	if viridian != null:
		viridian.light(body.under)
	body.frozen = true
	while true:
		while not body.ready() and not body.finished():
			await _field.ticked
		body.order(Gen4ObjectAction.WALK + way)
		body.facing = way
		for left: int in range(TURN_BACK, 0, -1):
			await _field.ticked
			if left in [6, 4, 2]:
				way = SPIN[way]
				body.facing = way
		var tile: int = body.under
		var arrow: bool = tile in Gen4FieldTiles.SLIDES
		way = Gen4FieldTiles.SLIDES.find(tile) if arrow else SPIN[way]
		if arrow and viridian != null:
			viridian.light(tile)
		if player.collision(way) != 0 or viridian != null and tile == Gen4FieldPuzzleJohtoViridian.STOP:
			break
	body.way_locked = false
	body.frozen = false
	body.facing = way
	_field.put({"kind": "stop_sound", "id": &"SEQ_SE_DP_F209"})
