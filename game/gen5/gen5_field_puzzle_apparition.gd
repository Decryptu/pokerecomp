class_name Gen5FieldPuzzleApparition
extends Gen5FieldPuzzle
## Where a Pokémon given at an event comes out of its Ball before somebody (`sp_poke_gimmick`): the Ball on its way, the
## light it opens with and the one it goes back in, and what each of the four places has of its own besides.

const ACTORS: StringName = &"sp_poke_actors"
const SCENES: Dictionary[StringName, Dictionary] = { ## By the machinery's number.
	Gen5Layout.FIRST: {46: 1, 47: 0, 48: 2}, Gen5Layout.SECOND: {26: 3, 27: 2, 28: 1, 57: 0},
}
const SWORDS: int = 57
const FLASH: int = 2 ## A thing: the light in which somebody changes.
const HALF: float = 8.0 ## Units, as scripts count heights.
const OPENS: Array[int] = [5, 34] ## Pictures, out of the Ball and back into it.
const SWAPS: int = 15
const CHANGES: int = 12
const CURVES: StringName = &"sp_poke_curve"
const CHASE: int = 3 ## Its member.
const LOOKS: Dictionary[int, int] = {554: 374, 835: 123} ## Frames of the chase, and who comes out of the light.
const LANDS := Vector2i(5, 7)
const SWORD_PLACES: Dictionary[int, Vector3] = {
	2: Vector3(248, 0, 216), 3: Vector3(280, 0, 216), 4: Vector3(248, 48, 216), 5: Vector3(216, 0, 216),
}
const SWORD_ORDER: Array[int] = [5, 3, 4]
const SOUND_THROWN: StringName = &"SEQ_SE_NAGERU"
const SOUND_OUT: StringName = &"SEQ_SE_BOWA2"
const SOUND_IN: StringName = &"SEQ_SE_FLD_146"

var _chased: Gen5Actor = null
var _chasing: bool = false


func enter() -> void:
	lay(ACTORS, SCENES[field.family][number])
	for index: int in things.size():
		place(index, SWORD_PLACES.get(index, Vector3.ZERO) if number == SWORDS else Vector3.ZERO, false)
	for thing: Gen5Thing in things:
		_still(thing)


func _still(thing: Gen5Thing) -> void:
	for motion: Gen5Thing.Motion in thing.motions:
		motion.on = false


func _show(thing: Gen5Thing, at: Vector3, motions: Array = range(thing.motions.size())) -> void: ## Those of its animations, once.
	_still(thing)
	thing.at = at
	thing.shown = true
	for index: int in motions:
		thing.motions[index].start()


static func _spot(values: PackedInt32Array) -> Vector3:
	return Vector3(values[1] * TILE + TILE / 2.0, values[2] * HALF, values[3] * TILE + TILE / 2.0)


func special_mon_jump(values: PackedInt32Array) -> void: ## 0 from the player's hand, 1 back into it, then where, how high and for how long.
	var hand: Vector3 = Vector3(body().position) / Gen4Object.UNIT
	var back: bool = values[0] != 0
	var from: Vector3 = _spot(values) if back else hand
	var to: Vector3 = hand if back else _spot(values)
	var ball: Gen5Thing = things[int(back)]
	if not back:
		field.sound(SOUND_THROWN)
	_show(ball, from, [])
	for frame: int in range(1, values[5] + 1):
		var rises: int = frame if frame < (values[5] + 1) / 2 else values[5] - frame
		ball.at = from.lerp(to, float(frame) / values[5]) + Vector3.UP * values[4] * HALF * rises / values[5]
		await field.passed
	ball.shown = not back


func special_mon_appear(values: PackedInt32Array) -> void:
	field.sound(SOUND_IN if values[0] != 0 else SOUND_OUT)
	_show(things[int(values[0] != 0)], _spot(values))


func special_mon_wait_frame(values: PackedInt32Array) -> void:
	var back: int = int(values[0] != 0)
	while things[back].motions[0].at < OPENS[back]:
		await field.passed


func special_mon_wait_anim_end(values: PackedInt32Array) -> void:
	await played(things[int(values[0] != 0)])


func start_swap_npc_event(values: PackedInt32Array) -> void: ## In a flash, somebody is gone and another of the zone's people stands there.
	var gone: Gen5Actor = field.crowd.find(values[0]) as Gen5Actor
	if gone == null or things.size() <= FLASH:
		return
	var light: Gen5Thing = things[FLASH]
	_show(light, Vector3(gone.position) / Gen4Object.UNIT)
	while light.motions[0].at < SWAPS:
		await field.passed
	field.crowd.remove(gone)
	field.crowd.add_from_zone(values[1])
	await played(light)


func plugin16_start_chase(values: PackedInt32Array) -> void:
	_chased = field.crowd.find(values[0]) as Gen5Actor
	if _chased != null:
		_chasing = true
		field.run_task(_chase)


func plugin16_wait_chase(_values: PackedInt32Array) -> void:
	while _chasing:
		await field.passed


func _chase() -> void: ## Through the air, changing its look on the way.
	var curve: Gen5Curve = Gen5Curve.parse(field.files.member(CURVES, CHASE))
	var from: Vector3 = Vector3(_chased.position) / Gen4Object.UNIT
	var light: Gen5Thing = things[FLASH]
	var look: int = _chased.gfx
	_chased.flies = true
	for frame: int in curve.frames:
		var at: Vector3 = from + curve.place(frame)
		_chased.stand_at(Vector3i(at * Gen4Object.UNIT), false)
		light.at = at
		if LOOKS.has(frame):
			look = LOOKS[frame]
			_show(light, at)
		if light.shown and light.motions[0].at >= CHANGES:
			_chased.gfx = look
			light.shown = light.going()
		await field.passed
	_chasing = false


func plugin16_drop_actor(_values: PackedInt32Array) -> void:
	field.run_task(_drop)


func _drop() -> void: ## Down to the ground, a unit a frame.
	var middle := Vector2i(Gen4FieldGround.centre(LANDS.x), Gen4FieldGround.centre(LANDS.y))
	var ground: int = field.ground.height(_chased.position.y, middle.x, middle.y)
	while _chased.position.y > ground:
		_chased.stand_at(_chased.position - Vector3i(0, Gen4Object.UNIT, 0), false)
		await field.passed
	_chased.stand_at(Vector3i(middle.x, ground, middle.y), true)
	_chased.flies = false


func plugin16_call_form_event(_values: PackedInt32Array) -> void: ## Three swords come one by one, and go together.
	_show(things[FLASH], things[FLASH].at)
	field.sound(&"SEQ_SE_SW_KERTIO_FORM_01")
	await field.go_on(60)
	for index: int in SWORD_ORDER:
		_show(things[index], things[index].at, [0, 1])
		field.sound(&"SEQ_SE_SW_KERTIO_FORM_02")
		await played(things[index])
		_show(things[index], things[index].at, [2, 3])
	await field.go_on(20)
	for index: int in SWORD_ORDER:
		_show(things[index], things[index].at, [4, 5, 6])
	field.sound(&"SEQ_SE_SW_KERTIO_FORM_06")
	await played(things[SWORD_ORDER[0]], 4)
	for index: int in SWORD_ORDER:
		things[index].shown = false


func plugin16_hide_actor2(_values: PackedInt32Array) -> void:
	things[FLASH].shown = false
	_still(things[FLASH])
