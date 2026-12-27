class_name Gen5FieldPuzzleMistraltonWind
extends Gen5FieldPuzzle
## The sequels' Mistralton Gym: fans at the end of a hall that blow harder and harder, then throw whoever stands in the
## open back down it, until a wall or somebody stops them. The last square before the leader blows them out of the hall.

enum Square { OPEN, WALL, START, GUST, CALM }
enum Wind { WEAK, FRESH, STRONG }

const ARCHIVE: StringName = &"gym_mistralton"
const COLUMNS: int = 23
const ROWS: int = 51
const LAST_ROW: int = 50
const FANS: Array[Vector2i] = [
	Vector2i(10, 8), Vector2i(12, 8), Vector2i(1, 13), Vector2i(12, 17), Vector2i(21, 18), Vector2i(7, 20), Vector2i(1, 22),
	Vector2i(19, 25), Vector2i(6, 26), Vector2i(16, 27), Vector2i(4, 28), Vector2i(21, 33), Vector2i(3, 34), Vector2i(1, 41),
	Vector2i(21, 41), Vector2i(9, 42), Vector2i(13, 42),
]
const FIRST_FAN: int = 1 ## Things.
const DOORS: Dictionary[int, int] = {18: 26, 19: 36} ## The rows they are on.
const DOOR_COLUMN: int = 11
const FIRST_BREEZE: int = 20 ## Lines in the air: always there, then those of the two stronger winds.
const LASTS: int = 60 ## Frames that a wind takes to grow.
const TURNS: Array[float] = [1.0, 2.0, 3.0] ## Pictures a frame of the big fan, and of the others.
const FAN_TURNS: Array[float] = [2.0, 5.0, 11.0]
const TURN_GAIN: float = 0x260 / 4096.0
const FAN_GAIN: float = 0x300 / 4096.0
const PITCHES: Array[int] = [-256, 128, 256]
const PITCH_GAIN: int = 16
const OPAQUE: int = 31
const STARTED: String = "started"
const FRAMES: String = "frames"
const BUBBLE: int = 0x4B ## Actions.
const MARCH: int = 0x24
const FAR_PITCH: int = 0x20D8 ## The camera's, when the player leaves.
const FAR: int = 0xD5000
const LONG: int = 120
const SHORT: int = 90
const JOLT: Array[int] = [0, 2, 3, 4, 0, 0, 0, 0]
const HUMS: StringName = &"SEQ_SE_GYM_H02"
const BLOWS: StringName = &"SEQ_SE_GYM_H05"
const FEARS: StringName = &"SEQ_SE_GYM_H07"
const THROWS: StringName = &"SEQ_SE_GYM_H01"
const HITS_SOMEBODY: StringName = &"SEQ_SE_GYM_H03"
const HITS_WALL: StringName = &"SEQ_SE_GYM_H08"
const OPENS: StringName = &"SEQ_SE_GYM_H06"

var _grid: PackedByteArray
var _wind: Wind = Wind.WEAK
var _pitch: int = 0
var _comes: Array[bool] = [false, false]
var _goes: bool = false
var _due: bool = false ## The strong wind has come, for when the player has finished their step.


func enter() -> void:
	_grid = table(&"mistralton_grid")
	lay(ARCHIVE)
	_wind = _wind_at(int(kept.get(FRAMES, 0)))
	_pitch = PITCHES[_wind]
	place(0, Vector3.ZERO).play(0, true, TURNS[_wind])
	for index: int in FANS.size():
		place(FIRST_FAN + index, Vector3(FANS[index].x, 0, FANS[index].y) * TILE).play(0, true, FAN_TURNS[_wind])
	for index: int in DOORS:
		place(index, Vector3(DOOR_COLUMN, 0, DOORS[index]) * TILE).motions[0].rest()
	for index: int in 3:
		place(FIRST_BREEZE + index, Vector3.ZERO, index <= int(_wind == Wind.FRESH)).play(0, true)
	for index: int in 2:
		things[FIRST_BREEZE + 1 + index].alpha = 0


func gym0601_fan_ambience_start(_values: PackedInt32Array) -> void:
	hum(HUMS)
	field.put({"kind": "adjust_sound", "id": HUMS, "pitch": _pitch})


func leave() -> void:
	hush(HUMS)


static func _wind_at(frames: int) -> Wind:
	return mini(frames / LASTS, Wind.STRONG) as Wind


func _square(at: Vector2i) -> Square:
	if at.x < 0 or at.x >= COLUMNS or at.y < 0 or at.y >= ROWS:
		return Square.WALL
	return _grid.decode_s32((at.y * COLUMNS + at.x) * 4) as Square


func _here() -> Vector2i:
	return Vector2i(body().tile.x, body().tile.z)


func step() -> void:
	if field.idle():
		_count()
	_turn_faster(things[0], TURNS[_wind], TURN_GAIN)
	for index: int in FANS.size():
		_turn_faster(things[FIRST_FAN + index], FAN_TURNS[_wind], FAN_GAIN)
	_fade(things[FIRST_BREEZE + 1], things[FIRST_BREEZE + 2])
	if _pitch != PITCHES[_wind]:
		_pitch = move_toward(_pitch, PITCHES[_wind], PITCH_GAIN)
		field.put({"kind": "adjust_sound", "id": HUMS, "pitch": _pitch})
	super()


static func _turn_faster(thing: Gen5Thing, to: float, gain: float) -> void:
	thing.motions[0].pace = move_toward(thing.motions[0].pace, to, gain)


func _fade(fresh: Gen5Thing, strong: Gen5Thing) -> void:
	var lines: Array[Gen5Thing] = [fresh, strong]
	for index: int in 2:
		if _comes[index]:
			lines[index].alpha = mini(lines[index].alpha + 2, OPAQUE)
			_comes[index] = lines[index].alpha < OPAQUE
	if not _goes:
		return
	if strong.alpha > 0:
		strong.alpha = maxi(strong.alpha - 2, 0)
		return
	things[FIRST_BREEZE].shown = true
	fresh.alpha = maxi(fresh.alpha - 4, 0)
	if fresh.alpha == 0:
		_goes = false
		for line: Gen5Thing in lines:
			line.shown = false


func _blow(wind: Wind) -> void:
	_wind = wind
	if wind == Wind.WEAK:
		_goes = true
		return
	if wind == Wind.STRONG:
		kept[FRAMES] = 0
		things[FIRST_BREEZE].shown = false
	things[FIRST_BREEZE + wind].shown = true
	things[FIRST_BREEZE + wind].motions[0].paused = false
	_comes[wind - 1] = true


func _count() -> void: ## A frame more in the wind, whether the player walks or not.
	var square: Square = _square(_here())
	if not kept.get(STARTED, false):
		kept[STARTED] = square == Square.START
		return
	if square in [Square.CALM, Square.GUST] or _due:
		return
	kept[FRAMES] = int(kept.get(FRAMES, 0)) + 1
	var wind: Wind = _wind_at(kept[FRAMES])
	if wind != _wind:
		_blow(wind)
		_due = wind == Wind.STRONG


func on_idle() -> bool:
	var square: Square = _square(_here())
	if kept.get(STARTED, false) and square == Square.GUST:
		field.run_task(_blow_out)
	elif _due:
		_due = false
		field.run_task(_throw if square == Square.OPEN else _hold_on)
	else:
		return false
	return true


func _stopped_by(square: Vector2i) -> StringName: ## Nothing for an open one.
	if _square(square) != Square.OPEN:
		return HITS_WALL
	return HITS_SOMEBODY if who_stands(square.x, square.y) != null else &""


func _get_scared() -> void:
	field.sound(FEARS)
	await act(BUBBLE)
	field.sound(BLOWS)


func _calm_down() -> void:
	for sound: StringName in [BLOWS, FEARS] as Array[StringName]:
		field.put({"kind": "stop_sound", "id": sound})


func _march(times: int) -> void:
	for turn: int in times:
		await act(Gen4ObjectAction.towards(body().facing, MARCH))


func _throw() -> void:
	var from: Vector2i = _here()
	var to: Vector2i = from
	while _stopped_by(to + Vector2i.DOWN) == &"":
		to.y += 1
	var began: int = field.frame
	await _get_scared()
	await _march(4)
	if to != from:
		field.sound(THROWS)
		_jolt_after((to.y - from.y) * 3 - 6)
	await _whirl(body(), to.y, (to.y - from.y) * 3)
	if to != from:
		field.put({"kind": "stop_sound", "id": THROWS})
		field.sound(_stopped_by(to + Vector2i.DOWN))
	while field.frame - began < LONG:
		_spin(body())
		await field.passed
	_calm_down()
	body().face(Gen4Object.Way.SOUTH if _stopped_by(to + Vector2i.DOWN) == HITS_SOMEBODY and _wake(to + Vector2i.DOWN) else Gen4Object.Way.NORTH)


func _wake(at: Vector2i) -> bool: ## A trainer still to be beaten turns to the player.
	var who: Gen5Actor = who_stands(at.x, at.y)
	if who == null or field.state.trainer_beaten(field.sight.trainer_of(who)):
		return false
	who.face(Gen4Object.Way.NORTH)
	return true


func _jolt_after(frames: int) -> void:
	if frames > 0:
		await field.go_on(frames)
	field.camera.shake(JOLT)


static func _spin(who: Gen5Actor) -> void:
	who.face((who.facing + 1) % 4)


func _whirl(who: Gen5Actor, row: int, frames: int) -> void: ## Down the hall to that row.
	if frames <= 0:
		return
	who.flies = true
	field.slide(who, Vector3(who.tile.x, who.grid().y, row), frames)
	while not who.finished():
		_spin(who)
		await field.passed
	who.flies = false


func _hold_on() -> void: ## Behind a wall.
	var began: int = field.frame
	await _get_scared()
	field.player.pose(Gen5FieldPlayer.Look.POSE_5)
	await field.go_on(20)
	for frame: int in 24:
		body().nudge.x = int(sin(TAU * frame / 4.0) * Gen4Object.UNIT)
		await field.passed
	body().nudge.x = 0
	while field.frame - began < SHORT:
		await field.passed
	field.player.clear_look()
	_calm_down()


func _until_fast() -> void:
	while things[0].motions[0].pace != TURNS[_wind] or things[FIRST_FAN].motions[0].pace != FAN_TURNS[_wind]:
		await field.passed


func _blow_out() -> void:
	for index: int in [1, 2] as Array[int]:
		things[FIRST_BREEZE + index].motions[0].pace = 1.5
	await _get_scared()
	_blow(Wind.STRONG)
	field.camera.move_to(FAR_PITCH, field.camera.yaw, FAR, Vector3.ZERO, 30)
	await _until_fast()
	await _march(4)
	while field.camera.moving():
		await _march(1)
	field.sound(THROWS)
	field.run_task(_open_doors)
	await _whirl(body(), LAST_ROW, (LAST_ROW - body().tile.z) * 2)
	field.put({"kind": "stop_sound", "id": THROWS})
	field.put({"kind": "stop_sound", "id": BLOWS})
	await field.changes.take_warp(field.events.warp_at(body().position))


func _open_doors() -> void: ## Each as the player comes through.
	for index: int in DOORS:
		while body().position.z < DOORS[index] * TILE * Gen4Object.UNIT:
			await field.passed
		things[index].motions[0].start()
		field.sound(OPENS)


func mistralton_gym_fire_cannon(values: PackedInt32Array) -> void: ## Somebody is blown ten squares down, onto the player.
	var who: Gen5Actor = field.crowd.find(values[0]) as Gen5Actor
	field.sound(FEARS)
	await field.go_on(21)
	field.sound(BLOWS)
	_blow(Wind.STRONG)
	await _until_fast()
	field.sound(THROWS)
	_jolt_after(24)
	await _whirl(who, who.tile.z + 10, 30)
	field.put({"kind": "stop_sound", "id": THROWS})
	field.sound(HITS_SOMEBODY)
	_blow(Wind.WEAK)
	var way: int = body().facing
	field.slide(body(), Vector3(body().tile.x, body().grid().y, body().tile.z + 1), 2)
	while not body().finished():
		await field.passed
	body().face(way)
	_calm_down()
