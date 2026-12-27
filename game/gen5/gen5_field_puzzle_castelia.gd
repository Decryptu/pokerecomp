class_name Gen5FieldPuzzleCastelia
extends Gen5FieldPuzzle
## The sequels' Castelia Gym (`gym_insect.c`): tubes of silk that swallow whoever walks against them and carry them
## along a curve, two of them once their cocoon is open. Two lead to the leader's room, which has the same number.

const ARCHIVE: StringName = &"gym_insect"
const ROOM: int = 488
enum Thing { COCOONS, SILK = 2, BURST = 3 }
const COCOONS: Array[Vector3] = [Vector3(136, 0, 72), Vector3(408, 320, 248)]
const OPENED: Array[int] = [0x109, 0x10A] ## Flags.
const TUBE: int = 9 ## Bytes: curve, way and voice, kind, from, to.
const SHUT_TUBE: int = 8 ## Until the first cocoon is open.
enum Kind { ROOM_SIDE = 1, BACKWARDS = 2 } ## Bits; the rest is which script.
enum Tale { SWALLOW = 1, LET_OUT, LEAVE, COME_OUT }
const CENTRE := Vector3(256, 0, 256) ## Of the curves.
const FAR: float = 200.0
const FADES_AT: int = 20
const SOUND_SLIDE: StringName = &"SEQ_SE_GYM_M02"
const FLOORS: Array[Rect2i] = [
	Rect2i(3, 13, 3, 3), Rect2i(10, 1, 3, 4), Rect2i(19, 3, 3, 4), Rect2i(24, 13, 3, 4), Rect2i(1, 13, 13, 5), Rect2i(9, 1, 5, 12),
	Rect2i(18, 1, 5, 12), Rect2i(23, 9, 3, 4), Rect2i(18, 13, 13, 5),
]
const WALLED: int = 4 ## The first of them are what one bumps into, the rest a floor.
const WALL: int = 0x01810001
const FLOOR: int = 0x00800000
const FLOOR_HEIGHT: int = 0x140000
const FOG: Array[int] = [0x7EEF, 6]
const FOG_TABLE: Array[int] = [ ## Thicker where the threads are.
	0, 4, 8, 12, 16, 20, 24, 28, 33, 20, 22, 22, 22, 22, 57, 61, 66, 70, 74, 78, 82, 86, 90, 94, 99, 103, 107, 111, 115, 119, 123, 127,
]

var _tubes: PackedByteArray


func enter() -> void:
	_tubes = table(&"castelia_tubes")
	for index: int in FLOORS.size():
		field.ground.slabs.append({"on": true, "area": FLOORS[index], "height": FLOOR_HEIGHT, "square": WALL if index < WALLED else FLOOR})
	if field.zone == ROOM:
		return
	lay(ARCHIVE)
	for index: int in COCOONS.size():
		place(index, COCOONS[index]).rest(field.state.flag(OPENED[index]))
	things[Thing.SILK].shown = false
	things[Thing.BURST].shown = false
	haze = {"offset": FOG[0], "slope": FOG[1], "table": PackedByteArray(FOG_TABLE)}


func step() -> void:
	super()
	if not things.is_empty() and things[Thing.BURST].shown and not things[Thing.BURST].going():
		things[Thing.BURST].shown = false


func _square(at: int) -> Vector3i:
	return Vector3i(_tubes[at], _tubes[at + 1], _tubes[at + 2])


## The tube whose mouth is there, two squares ahead or one in the leader's room, as where it begins in the table.
func _tube_ahead(way: int) -> int:
	var room: bool = field.zone == ROOM
	var mouth: Vector3i = body().grid() + Vector3i(Gen4Object.STEPS[way].x, 0, Gen4Object.STEPS[way].y) * (1 if room else 2)
	for at: int in range(0, _tubes.size(), TUBE):
		var fits: bool = room or _tubes[at + 1] & 15 == way
		var open: bool = at != SHUT_TUBE * TUBE or field.state.flag(OPENED[0])
		if bool(_tubes[at + 2] & Kind.ROOM_SIDE) == room and fits and open and _square(at + 3) == mouth:
			return at
	return -1


func bumps(_x: int, _z: int) -> bool:
	return _tube_ahead(body().facing) >= 0


func on_push(way: int) -> bool:
	var tube: int = _tube_ahead(way) if Gen5FieldTiles.shut(field.player.square_ahead(way)) else -1
	if tube < 0:
		return false
	field.run_task((_leave_room if field.zone == ROOM else _ride).bind(tube))
	return true


func _ride(tube: int) -> void:
	while not body().ready():
		await field.passed
	await field.host.within(Tale.SWALLOW)
	field.camera.zoom(FAR, FADES_AT)
	var leads_out: bool = _tubes[tube + 2] >> 2 != 0
	await _slide(tube, leads_out)
	while field.fading():
		await field.passed
	var told: Array[int] = [tube / TUBE, _tubes[tube + 1] >> 4]
	await field.host.within(Tale.LEAVE if leads_out else Tale.LET_OUT, null, told)
	if not leads_out:
		field.camera.zoom(-FAR, FADES_AT / 2)
		await field.go_on(FADES_AT / 2)


func _leave_room(tube: int) -> void:
	while not body().ready():
		await field.passed
	await field.host.within(1 + (_tubes[tube + 2] >> 2))
	await (field.puzzle as Gen5FieldPuzzleCastelia).come_out(tube)


func come_out(tube: int) -> void: ## In the other zone, that the script has led to.
	body().hidden = true
	field.camera.set_late(false)
	field.fade(false, false, true)
	await _slide(tube, false)
	field.camera.set_late(true)
	while field.fading():
		await field.passed
	await field.host.within(Tale.COME_OUT + (_tubes[tube + 2] >> 2))


func _slide(tube: int, fades: bool) -> void:
	var curve := NdsCurve.new(field.files.member(ARCHIVE, _tubes[tube]))
	var by: int = -1 if _tubes[tube + 2] & Kind.BACKWARDS else 1
	var frame: int = 0 if by > 0 else curve.frames - 1
	field.sound(SOUND_SLIDE)
	body().flies = true
	while frame < curve.frames and (by > 0 or frame > 0):
		_sit(curve, frame, by)
		if fades and frame == FADES_AT:
			field.fade(true)
		await field.passed
		frame += by
	body().flies = false
	var to: Vector3i = _square(tube + 6)
	if to != Vector3i.ZERO:
		body().put_on_grid(to, body().facing)
	field.put({"kind": "stop_sounds"})
	things[Thing.SILK].shown = false


## The player and the silk around them, and the sound higher the faster they go.
func _sit(curve: NdsCurve, frame: int, by: int) -> void:
	var here: Vector3 = curve.place_at(frame)
	var next: Vector3 = curve.place_at(clampi(frame + by, 0, curve.frames - 1))
	curve.frame = frame
	body().stand_at(Vector3i((here + CENTRE) * Gen4Object.UNIT), false)
	field.put({"kind": "adjust_sound", "id": SOUND_SLIDE, "pitch": int((here.distance_to(next) - 5.0) * 70.0)})
	var silk: Gen5Thing = things[Thing.SILK]
	silk.at = here + CENTRE
	silk.turn = Basis.from_euler(curve.turn_at(frame) * TAU / 360.0, EULER_ORDER_ZYX)
	silk.size = curve.size()
	silk.shown = silk.size.x + silk.size.y + silk.size.z > 0.0


func gym_insect_play_object(values: PackedInt32Array) -> void: ## A cocoon opens.
	things[values[0]].play_all()


func gym_insect_show_effect(_values: PackedInt32Array) -> void: ## Threads wrap the player.
	var burst: Gen5Thing = things[Thing.BURST]
	var way: Vector2i = Gen4Object.STEPS[body().facing]
	burst.at = Vector3(body().position) / Gen4Object.UNIT + Vector3(way.x, 0, way.y) * TILE * 2.0
	burst.turn = Basis(Vector3.UP, -way.x * TAU / 4.0)
	burst.shown = true
	burst.play_all()
	field.sound(&"SEQ_SE_GYM_M01")
