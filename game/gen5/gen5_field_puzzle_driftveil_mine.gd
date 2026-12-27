class_name Gen5FieldPuzzleDriftveilMine
extends Gen5FieldPuzzleDriftveilCage
## The shaft of Black and White's Driftveil Gym (`field_gimmick_lift_elevator`): six lifts between its floors, the last
## of which breaks through the bottom, and the cage back to the entrance.

const LIFTS: int = 6
const FLOORS: int = 8 ## Pieces of ground that the land has not.
const FLOOR_ROWS: int = 144 ## Where they are in the table.
const HARD: int = 0x800000 ## What kind of square both are.
const RUBBLE: int = 6 ## Things.
const CAGE: int = 7
const CAGE_AT := Vector3(248, 800, 408)
const CAGE_TOP: float = 880.0
const RUBBLE_AT := Vector3(248, -640, 392)
const BIG: int = 5
const PACES: Array[float] = [4.0, 8.0, 2.0] ## Of a lift, the big one, and that one past the rubble.
const JOLTS: Array[float] = [2.0, 4.0]
const STALLS: int = 100
const LEVEL: float = 16.0 ## Whoever is this near the player's height comes along.
const DEEP: float = -640.0
const FOG_DOWN: float = -784.0
const FOG_UP: float = -672.0
const FOG: Array[int] = [0x7FDF, 9]
const MOVED: String = "moved"
const BROKEN: String = "broken"
const SOUND_BREAKS: StringName = &"SEQ_SE_FLD_62"

var _table: PackedByteArray


func enter() -> void:
	_table = table(&"driftveil_mine")
	lay(ARCHIVE)
	for index: int in FLOORS:
		_lay_ground(FLOOR_ROWS + index * 20, _table.decode_s32(FLOOR_ROWS + index * 20 + 16))
	for index: int in LIFTS:
		var middle: Vector2 = Vector2(_area(index * 24).position) + Vector2(_area(index * 24).size) / 2.0
		_lay_ground(index * 24, 0)
		place(index, Vector3(middle.x, 0, middle.y) * TILE)
		_settle(index)
	place(CAGE, CAGE_AT).motions[0].rest()
	place(RUBBLE, RUBBLE_AT).motions[0].rest(kept.get(BROKEN, false))
	if body().position.y / float(Gen4Object.UNIT) <= DEEP:
		fog(0, FOG[0], FOG[1])


func _area(at: int) -> Rect2i:
	return Rect2i(_table.decode_s32(at), _table.decode_s32(at + 4), _table.decode_s32(at + 8), _table.decode_s32(at + 12))


func _lay_ground(at: int, height: int) -> void:
	field.ground.slabs.append({"on": true, "area": _area(at), "height": height, "square": HARD})


func _end(lift: int, moved: bool) -> float: ## One of the two heights it goes between.
	return _table.decode_s32(lift * 24 + 16 + int(moved) * 4) / float(Gen4Object.UNIT)


func _is_up(lift: int) -> int: ## Also which of its animations shows its gate.
	var moved: bool = bit(kept, MOVED, lift)
	return int(_end(lift, moved) > _end(lift, not moved))


func _settle(lift: int) -> void:
	var height: float = _end(lift, bit(kept, MOVED, lift))
	field.ground.slabs[FLOORS + lift].height = int(height * Gen4Object.UNIT)
	things[lift].at.y = height
	things[lift].motions[1 - _is_up(lift)].on = false
	things[lift].motions[_is_up(lift)].rest()


func _aboard(lift: int) -> Array[Gen5Actor]:
	var out: Array[Gen5Actor] = [body()]
	for who: Gen5Actor in field.crowd.list:
		var near: bool = absi(who.position.y - body().position.y) < LEVEL * Gen4Object.UNIT
		if who != body() and near and _area(lift * 24).has_point(Vector2i(who.tile.x, who.tile.z)):
			out.append(who)
	return out


func driftveil_gym_call_elevator(values: PackedInt32Array) -> void:
	var lift: int = values[0]
	var to: float = _end(lift, not bit(kept, MOVED, lift))
	var sign_of: float = signf(to - things[lift].at.y)
	await shake(sign_of, 2)
	field.camera.set_late(false)
	field.sound(SOUND_LEAVES)
	var riders: Array[Gen5Actor] = _aboard(lift)
	if lift == BIG:
		await _go_deep(riders, to)
	else:
		await carry(things[lift], riders, to, PACES[0])
	field.sound(SOUND_STOPS)
	await shake(sign_of * JOLTS[int(lift == BIG)], 4)
	field.camera.set_late(true)
	things[lift].play(_is_up(lift))
	await played(things[lift], _is_up(lift))
	set_bit(kept, MOVED, lift, not bit(kept, MOVED, lift))
	_settle(lift)


func _go_deep(riders: Array[Gen5Actor], to: float) -> void:
	var lift: Gen5Thing = things[BIG]
	if to > lift.at.y:
		await carry(lift, riders, FOG_UP, PACES[1])
		fog(16)
		await carry(lift, riders, to, PACES[1])
		return
	var pace: float = PACES[1]
	if not kept.get(BROKEN, false):
		await carry(lift, riders, RUBBLE_AT.y + TILE * 5, pace)
		pace = PACES[2]
		await _break_through()
	await carry(lift, riders, FOG_DOWN, pace)
	fog(32 if pace == PACES[2] else 16, FOG[0], FOG[1])
	await carry(lift, riders, to, pace)


func _break_through() -> void:
	kept[BROKEN] = true
	things[RUBBLE].play(0)
	field.sound(SOUND_BREAKS)
	field.run_task(_fall_silent)
	field.sound(SOUND_STOPS)
	await shake(-JOLTS[1], 4)
	await field.go_on(STALLS)
	field.sound(SOUND_LEAVES)


func _fall_silent() -> void:
	await played(things[RUBBLE])
	field.put({"kind": "stop_sound", "id": SOUND_BREAKS})


func driftveil_gym_prepare_freight(_values: PackedInt32Array) -> void:
	_wait_at(things[CAGE], CAGE_TOP)


func driftveil_gym_call_freight(values: PackedInt32Array) -> void: ## Whether it goes up.
	if values[0] != 0:
		await _leave_with(things[CAGE], CAGE_AT.y, CAGE_TOP)
	else:
		await _come_with(things[CAGE], CAGE_TOP, CAGE_AT.y, 1, 4)
