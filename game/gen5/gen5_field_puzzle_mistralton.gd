class_name Gen5FieldPuzzleMistralton
extends Gen5FieldPuzzle
## Black and White's Mistralton Gym (`field_gimmick_cannons`): walking against a cannon loads the player into it, and
## it shoots them where that side of it aims, the camera looking after them.

const ARCHIVE: StringName = &"gym_mistralton"
const CANNONS: int = 10
const TURNS: Array[int] = [0, 0, 1, 3, 1, 2, 3, 0, 1, 2] ## Quarters that each is turned by.
const RING: Array[int] = [0, 2, 1, 3] ## The four sides one after the other, as its animations count them.
const SIDES: Array[int] = [0, 1, 3, 2] ## Of the ways, as the table counts them.
const FLIGHT: int = 20 ## Bytes of a row: the curve or -1, the square one lands on, the view.
const VIEW: int = 8
const PLACES: int = 112 ## After the views.
const GET_IN: int = 2 ## A script.
const LOADS: Array[int] = [1, 1, 15, 15] ## Pictures of its animation, by its side.
const LOADED: Array[int] = [15, 15, 30, 30]
const SETS_OFF: Array[int] = [30, 30, 45, 45]
const SHOOTS: Array[int] = [69, 69, 84, 84]
const COMES_DOWN: Array[int] = [12, 11, 14, 24, 10, 13, 13, 12, 11, 10, 15, -1, 12, 16] ## Frames from the end, by the view.
const CROSSING: int = 11 ## The view of a flight that goes through a ring.
const RING_FRAME: int = 70
const KICK: float = 8.0

var _views: PackedByteArray
var _flights: PackedByteArray


func enter() -> void:
	_views = table(&"cannon_views")
	_flights = table(&"cannon_flights")
	lay(ARCHIVE)
	for index: int in CANNONS:
		place(index, spot(_views, PLACES + index * 12)).turn = Basis(Vector3.UP, TURNS[index] * TAU / 4.0)


func on_push(way: int) -> bool:
	var before: Vector2i = Vector2i(body().tile.x, body().tile.z) + Gen4Object.STEPS[way] * 2
	for index: int in CANNONS:
		var row: int = (index * 4 + SIDES[way]) * FLIGHT
		if Vector2i(int(things[index].at.x / TILE), int(things[index].at.z / TILE)) == before:
			if _flights.decode_s32(row) >= 0:
				field.run_task(_shoot.bind(things[index], row, RING[(RING.find(SIDES[way]) + TURNS[index]) % 4]))
			return _flights.decode_s32(row) >= 0
	return false


func _until(motion: Gen5Thing.Motion, picture: int) -> void:
	while motion.at < picture:
		await field.passed


func _shoot(cannon: Gen5Thing, row: int, side: int) -> void:
	var curve: Gen5Curve = Gen5Curve.parse(field.files.member(ARCHIVE, _flights.decode_s32(row)))
	var view: int = _flights.decode_s32(row + 16)
	var barrel: Gen5Thing.Motion = cannon.motions[side * 2]
	var rest: Gen5Thing.Motion = cannon.motions[side * 2 + 1]
	field.camera.take()
	barrel.start()
	rest.start()
	await _until(barrel, LOADS[side])
	field.sound(&"SEQ_SE_FLD_39")
	await _until(barrel, LOADED[side])
	barrel.paused = true
	rest.paused = true
	field.camera.turn_to(_views.decode_u16(view * VIEW), _views.decode_u16(view * VIEW + 2), _views[view * VIEW + 4])
	await field.host.within(GET_IN)
	while field.camera.moving():
		await field.passed
	field.camera.stand(field.camera.eye, field.camera.target)
	_vanish(true)
	barrel.paused = false
	rest.paused = false
	field.sound(&"SEQ_SE_FLD_40")
	await _until(barrel, SETS_OFF[side])
	field.sound(&"SEQ_SE_FLD_47")
	field.run_task(_follow.bind(barrel, SHOOTS[side], curve.frames, view))
	await _fly(curve, cannon.at, view)
	body().put_on_grid(Vector3i(_flights.decode_s32(row + 4), _flights.decode_s32(row + 8), _flights.decode_s32(row + 12)), body().facing)
	_vanish(false)
	barrel.on = false
	rest.on = false


func _vanish(into: bool) -> void:
	body().hidden = into
	body().flies = into
	body().no_shadow = into


func _fly(curve: Gen5Curve, from: Vector3, view: int) -> void:
	for frame: int in curve.frames:
		body().stand_at(Vector3i((from + curve.place(frame)) * Gen4Object.UNIT), false)
		if frame == RING_FRAME and view == CROSSING:
			field.sound(&"SEQ_SE_FLD_48")
		elif frame == curve.frames - 1 - COMES_DOWN[view]:
			field.sound(&"SEQ_SE_FLD_38")
			body().no_shadow = false
		await field.passed


## The camera stays behind until it has jumped at the shot, turns after the player, and goes back to where it was.
func _follow(barrel: Gen5Thing.Motion, shot: int, frames: int, view: int) -> void:
	var camera: Gen5FieldCamera = field.camera
	var back: int = _views[view * VIEW + 6]
	var end: int = _views[view * VIEW + 5]
	if end + back >= frames:
		end = frames - back - 1
	var frame: int = 0
	while barrel.at < shot:
		await field.passed
		frame += 1
	field.sound(&"SEQ_SE_FLD_37")
	body().hidden = false
	camera.unbind()
	await shake(KICK, 2)
	frame += 8
	var from: Vector3 = camera.target
	var left: int = maxi(end - frame, 1)
	for index: int in left:
		camera.target = from.lerp(Vector3(body().position) / Gen4Object.UNIT, (index + 1.0) / left)
		await field.passed
	camera.turn_from_here()
	camera.rebind()
	camera.go_back(back)
	while camera.moving():
		await field.passed
	camera.give_back()
