class_name Gen4FieldPuzzleHearthome
extends Gen4FieldPuzzle
## The dark rooms of Platinum's Hearthome Gym (`gym_features.c`, `ov5_021F47B0.c`): everybody carries a light, and a sign
## somewhere on the floor tells which door leads on.

const ROOMS: Dictionary[int, Array] = { ## By map: the first sign, the doors' columns, the room's size, its table.
	89: [0, [4, 8, 12], Vector2i(15, 8), &"hearthome_clues_1"],
	90: [3, [4, 9, 14, 19, 24], Vector2i(27, 20), &"hearthome_clues_2"],
}
const DARKEST: int = 90 ## A map.
const DOOR_ROW: int = 2
const CORNER := Vector2i(1, 3)
const NO_DOOR: int = 8
const ENTRANCE: int = 88 ## Where a wrong door leads, and by which of its warps.
const ENTRANCE_WARP: int = 1
const BADGE: int = 4
const SLOPE: int = 5 ## `GX_FOGSLOPE_0x0020`
const DARKNESS: Array[int] = [109, 119, 91] ## In a room, in [constant DARKEST], once the badge is won.
const LOOKS: Dictionary[int, int] = {Gen4FieldPlayer.Dress.WALK: 210, Gen4FieldPlayer.Dress.SAVE: 272, Gen4FieldPlayer.Dress.WATCH: 274} ## `gFogIgnoredModels`
const SIGN_TAG: int = 90
const SIGN: int = 116 ## In `fldeff`, the first of eight.
const SIGN_FROM := Vector3(0, -3, -4)
const BEAM_TAG: int = 100
const BEAM: int = 115
const BEAM_MOVES: int = 199
const BEAM_TIP: float = 0.087 ## Its end by the bearer, against the other.
const OWN_REACH: int = 2 ## Squares.
const RAISED := Vector3(0, 16, 0)
const TURNS: Array[Vector3] = [Vector3(0xC000, 0x8000, 0), Vector3(0x4000, 0x8000, 0x8000), Vector3(0, 0xC000, 0xC000), Vector3(0, 0x4000, 0x4000)] ## By way.
const TILE: int = 0x10000
const STEPS: int = 10 ## Between two of the table's rows.
const SIGHT: int = 2 ## Squares from which a trainer notices the player's light.
const WANDERS: int = 3 ## `MOVEMENT_TYPE_WANDER_AROUND`

var _beams: PackedByteArray
var _bearers: Array[Gen4Object] = []
var _reaches: Array[int] = []


func enter() -> void:
	_darken()
	field.player.looks = LOOKS.duplicate()
	field.player.dress()
	_beams = Gen4Tables.of(field.data.gen4_files(), &"hearthome_beams")
	for who: Gen4Object in field.crowd.list:
		var reach: int = OWN_REACH if who == field.player.body else (who.data[0] if who.trainer == 1 else 0)
		if reach != 0:
			_bearers.append(who)
			_reaches.append(reach)
			field.props.add_effect(BEAM_TAG + _bearers.size() - 1, BEAM, PackedInt32Array([BEAM_MOVES]), Vector3.ZERO, Vector3.ZERO, true)
			field.props.play(BEAM_TAG + _bearers.size() - 1, 0, &"", 0)
	step()
	field.put({"kind": "lamps", "models": PackedInt32Array([BEAM]), "tip": BEAM_TIP})
	if not kept.has("door"):
		_choose()
	if int(kept["door"]) != NO_DOOR:
		_lead_astray()
		var x: int = Gen4FieldGround.centre(int(kept["x"]))
		var z: int = Gen4FieldGround.centre(int(kept["z"]))
		var at := Vector3(x, field.ground.height(field.player.body.position.y, x, z), z) / Gen4Object.UNIT
		field.props.add_effect(SIGN_TAG, SIGN + int(kept["door"]), PackedInt32Array(), at + SIGN_FROM)


func leave() -> void:
	field.player.looks.clear()
	field.player.dress()


func _darken() -> void: ## `HearthomeGym_InitFog`
	var table := PackedByteArray()
	table.resize(32)
	table.fill(DARKNESS[2] if field.state.badges >> BADGE & 1 != 0 else DARKNESS[int(field.map == DARKEST)])
	var spares := PackedInt32Array()
	for first: int in LOOKS.values():
		spares.append_array([first, first + 1])
	field.put({"kind": "fog", "colour": Color(1 / 31.0, 1 / 31.0, 1 / 31.0), "slope": SLOPE, "offset": 0, "table": table, "people": true, "spares": spares})


func _choose() -> void:
	kept["set"] = true
	kept["door"] = NO_DOOR
	if not ROOMS.has(field.map):
		return
	var room: Array = ROOMS[field.map]
	var size: Vector2i = room[2]
	var clues: PackedByteArray = Gen4Tables.of(field.data.gen4_files(), room[3])
	kept["door"] = int(room[0]) + field.state.random.next() % (room[1] as Array).size()
	while true:
		var spot := Vector2i(field.state.random.next() % size.x, field.state.random.next() % size.y)
		if clues[spot.y * size.x + spot.x] == 0 and _is_empty(spot + CORNER):
			kept["x"] = spot.x + CORNER.x
			kept["z"] = spot.y + CORNER.y
			return


func _is_empty(square: Vector2i) -> bool:
	return not field.crowd.list.any(func(who: Gen4Object) -> bool: return Vector2i(who.tile.x, who.tile.z) == square)


func _is_right(column: int) -> bool:
	var room: Array = ROOMS[field.map]
	return int(room[0]) + (room[1] as Array).find(column) == int(kept["door"])


func _lead_astray() -> void:
	for warp: Dictionary in field.events.warps:
		if int(warp.z) == DOOR_ROW and int(warp.x) in ROOMS[field.map][1] and not _is_right(int(warp.x)):
			warp.map = ENTRANCE
			warp.warp = ENTRANCE_WARP


func way_through(door: Vector2i, way: int) -> int: ## `HearthomeGym_CheckIfEnteredIncorrectDoor`
	if way != Gen4Object.Way.NORTH or int(kept["door"]) == NO_DOOR or door.y == DOOR_ROW and _is_right(door.x):
		return way
	return Gen4Object.Way.SOUTH


func on_idle() -> bool: ## `HearthomeGym_CheckIfPlayerSeesTrainer`
	var back: int = Gen4Object.opposite(field.player.body.facing)
	for who: Gen4Object in field.crowd.list:
		if who == field.player.body or not Gen4FieldSight.waits(field.state, who):
			continue
		var distance: int = Gen4FieldSight.distance_to_player(who, field.crowd, back, SIGHT)
		if distance > 0:
			field.approaching = [Gen4FieldApproach.from_sight({"object": who, "distance": distance, "way": back}, 0, false)]
			field.crowd.set_paused(true)
			field.run_script(Gen4FieldInput.APPROACH[field.family])
			return true
	return false


func fought(trainer: Gen4Object) -> bool: ## `HearthomeGym_SetTrainerPostBattleMovement`
	trainer.first = trainer.tile
	trainer.range_x = 2
	trainer.range_z = 2
	field.crowd.set_movement(trainer, WANDERS)
	return true


func step() -> void: ## `ov5_021F4908`
	for index: int in _bearers.size():
		var who: Gen4Object = _bearers[index]
		var beam: Array[Vector3i] = _beam(who, _reaches[index])
		var tag: int = BEAM_TAG + index
		field.props.move(tag, Vector3(who.position + beam[1]) / Gen4Object.UNIT + RAISED)
		field.props.turn(tag, TURNS[who.facing])
		field.props.stretch(tag, Vector3(beam[0]) / Gen4Object.UNIT)


func _row(way: int, length: int) -> Array[Vector3i]: ## The size and the place of a light that falls [param length] squares away.
	var out: Array[Vector3i] = []
	for half: int in 2:
		var at: int = (half * 24 + way * 6 + length) * 12
		out.append(Vector3i(_beams.decode_s32(at), _beams.decode_s32(at + 4), _beams.decode_s32(at + 8)))
	return out


func _beam(who: Gen4Object, reach: int) -> Array[Vector3i]: ## It ends at the first thing in its way, `ov5_021F4AB4` and `ov5_021F4B6C`.
	var at: Vector3i = who.tile
	for _square: int in reach:
		at += Vector3i(Gen4Object.STEPS[who.facing].x, 0, Gen4Object.STEPS[who.facing].y)
		var met: int = who.collision_at(field.ground, field.crowd.list, at, who.facing)
		if met & ~Gen4Object.OUT_OF_RANGE != 0:
			return _shortened(who, reach, _end_of(at, met))
	return _row(who.facing, reach)


func _end_of(square: Vector3i, met: int) -> Vector3i:
	if met == Gen4Object.SOMEONE:
		for other: Gen4Object in field.crowd.list:
			if other.tile.x == square.x and other.tile.z == square.z or other.before.x == square.x and other.before.z == square.z:
				return other.position
	return Vector3i(Gen4FieldGround.centre(square.x), 0, Gen4FieldGround.centre(square.z))


func _shortened(who: Gen4Object, reach: int, end: Vector3i) -> Array[Vector3i]:
	var step_ahead: Vector2i = Gen4Object.STEPS[who.facing]
	var away: int = (end.x - who.position.x) * step_ahead.x + (end.z - who.position.z) * step_ahead.y
	var near: int = maxi(mini(absi(away / TILE), reach) - 1, 0)
	away %= TILE
	var next: int = clampi(near + signi(away), 0, reach)
	var out: Array[Vector3i] = _row(who.facing, near)
	var further: Array[Vector3i] = _row(who.facing, next)
	for part: int in 2:
		out[part] += (further[part] - out[part]) / STEPS * absi(away / (TILE / STEPS))
	return out
