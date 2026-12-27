class_name Gen5FieldPuzzleCasteliaDoors
extends Gen5FieldPuzzle
## The Castelia Gym of Black and White: switches that light the plates beside the walls of honey, and the walls that
## one can push through once both of theirs are lit.

const SWITCHES: int = 8
const PLATES: int = 10
const WALLS: int = 7
const FIRST_PLATE: int = 8 ## Things.
const FIRST_SHUT: int = 18
const FIRST_OPEN: int = 25
const GLOW: int = 32
const STIFF: int = 33 ## Stand for the wall that moves: pushed from either side, bumped into from either side, then melting.
const YIELDS: int = 34
const MELTS: int = 4 ## From this motion on.
const SIDE_BUMP: int = 2
const LAST_WALL: int = 6 ## Always open.
const GLOWS: Array[Vector3] = [Vector3(616, 0, 408), Vector3(328, 0, 472)]
const GLOW_SCRIPTS: Array[int] = [3, 4]
const TALK_SCRIPTS: Array[int] = [5, 6]
const FOUND: String = "found" ## Bits; for the whole journey too.
const LIT: String = "lit"
const DEPTH: int = 32 ## Units that one pushes, one for every two frames of the button.
const STRAIN: int = 24 ## Walks on the spot, very slowly.
const BUTTONS: Array[int] = [PokeButton.UP, PokeButton.DOWN]
const SOUND_PUSH: StringName = &"SEQ_SE_FLD_51"
const SOUND_THROUGH: StringName = &"SEQ_SE_FLD_52"
const SOUND_BACK: StringName = &"SEQ_SE_FLD_53"
const SOUND_BUMP: StringName = &"SEQ_SE_FLD_54"
const SOUND_MELT: StringName = &"SEQ_SE_FLD_57"
const SOUND_OPEN: StringName = &"SEQ_SE_FLD_77"

var _doors: PackedByteArray
var _pushes: bool = false


func enter() -> void:
	lay(&"gym_insect")
	_doors = table(&"castelia_doors")
	var spots: PackedByteArray = table(&"castelia_places")
	for index: int in SWITCHES:
		place(index, spot(spots, (WALLS + index) * 12)).rest(bit(kept, FOUND, index))
	for index: int in PLATES:
		place(FIRST_PLATE + index, spot(spots, (WALLS + SWITCHES + index) * 12)).rest(bit(kept, LIT, index))
	for index: int in WALLS:
		place(FIRST_SHUT + index, spot(spots, index * 12))
		place(FIRST_OPEN + index, spot(spots, index * 12))
		_show(index)
	things[STIFF].shown = false
	things[YIELDS].shown = false


func _open(wall: int) -> bool:
	if wall == LAST_WALL:
		return true
	for plate: int in PLATES:
		if _doors[plate] == wall and not bit(kept, LIT, plate):
			return false
	return true


func _show(wall: int) -> void:
	things[FIRST_SHUT + wall].shown = not _open(wall)
	things[FIRST_OPEN + wall].shown = _open(wall)


func castelia_gym_restore(_values: PackedInt32Array) -> Array: ## What was found on an earlier visit, for the script's own variables.
	var links: PackedByteArray = table(&"castelia_switch_plates")
	var out: Array = []
	for index: int in SWITCHES:
		out.append(1 if bit(lasting, FOUND, index) else null)
		if out[-1] == null:
			continue
		set_bit(kept, FOUND, index)
		for end: int in 2:
			if links.decode_s8(index * 2 + end) >= 0:
				set_bit(kept, LIT, links[index * 2 + end])
	return out


func castelia_gym_press_switch(values: PackedInt32Array) -> void:
	things[values[0]].play_all()
	await played(things[values[0]])
	set_bit(kept, FOUND, values[0])
	set_bit(lasting, FOUND, values[0])


func castelia_gym_light_plate(values: PackedInt32Array) -> void:
	var plate: Gen5Thing = things[FIRST_PLATE + values[0]]
	var wall: int = _doors[values[0]]
	var was_open: bool = _open(wall)
	plate.play_all()
	await played(plate)
	set_bit(kept, LIT, values[0])
	if was_open or not _open(wall):
		return
	var melting: Gen5Thing = _stand_in(wall, false)
	field.sound(SOUND_MELT)
	for motion: int in range(MELTS, melting.motions.size()):
		melting.play(motion)
	await played(melting, MELTS)
	_put_back(wall, melting)
	field.sound(SOUND_OPEN)


func castelia_gym_show_switch(values: PackedInt32Array) -> void: ## One that a trainer stands on.
	things[GLOW].at = GLOWS[values[0]]
	things[GLOW].play_all()
	await field.host.within(GLOW_SCRIPTS[values[0]])
	await played(things[GLOW])
	await field.host.within(TALK_SCRIPTS[values[0]])


func _stand_in(wall: int, open: bool) -> Gen5Thing: ## The model that moves takes the wall's place.
	things[(FIRST_OPEN if open else FIRST_SHUT) + wall].shown = false
	return place(YIELDS if open else STIFF, things[FIRST_SHUT + wall].at)


func _put_back(wall: int, mover: Gen5Thing) -> void:
	for motion: Gen5Thing.Motion in mover.motions:
		motion.on = false
	mover.shown = false
	_show(wall)


func on_push(way: int) -> bool:
	if way != Gen4Object.Way.NORTH and way != Gen4Object.Way.SOUTH:
		return false
	var to: Vector2i = Vector2i(body().tile.x, body().tile.z) + Gen4Object.STEPS[way]
	for wall: int in WALLS:
		var at: Vector3 = things[FIRST_SHUT + wall].at / TILE
		if int(at.z) == to.y and absi(int(at.x) - to.x) <= 1:
			field.run_task(_push.bind(wall, way) if int(at.x) == to.x and _open(wall) else _bump.bind(wall, way, int(at.x) != to.x))
			return true
	return false


func _bump(wall: int, way: int, aside: bool) -> void:
	var mover: Gen5Thing = _stand_in(wall, _open(wall))
	field.sound(SOUND_BUMP)
	mover.play(way + (SIDE_BUMP if aside else 0))
	await played(mover, way + (SIDE_BUMP if aside else 0))
	_put_back(wall, mover)


func _push(wall: int, way: int) -> void: ## For as long as the button is held; whoever lets go is thrown back.
	while not body().ready():
		await field.passed
	var mover: Gen5Thing = _stand_in(wall, true)
	var from: Vector3i = body().position
	var step: int = Gen4Object.STEPS[way].y * Gen4Object.UNIT
	var held: int = 0
	_pushes = true
	_strain(STRAIN + way)
	while held < DEPTH * 2 and field.pad.down(BUTTONS[way]):
		held += 1
		if held % 2 == 0:
			body().position.z += step
			mover.motions[way].rest(held >> 2)
			if held == 4:
				field.sound(SOUND_PUSH)
		await field.passed
	_pushes = false
	while not body().finished():
		await field.passed
	field.put({"kind": "stop_sounds"})
	if held < DEPTH * 2:
		await _throw_back(mover.motions[way], from, step)
	else:
		field.sound(SOUND_THROUGH)
		body().stand_at(body().position, false)
		mover.motions[way].paused = false
		mover.motions[way].loops = false
		await act(Gen4ObjectAction.WALK + way)
		await played(mover, way)
	_put_back(wall, mover)


func _strain(action: int) -> void:
	while _pushes:
		await act(action)


func _throw_back(motion: Gen5Thing.Motion, from: Vector3i, step: int) -> void: ## Faster and faster.
	var speed: int = 0
	var heard: bool = false
	while body().position.z != from.z:
		speed += absi(step)
		body().position.z = move_toward(body().position.z, from.z, speed)
		var depth: float = absf(body().position.z - from.z) / (2.0 * Gen4Object.UNIT)
		if depth > 0.0 and not heard:
			field.sound(SOUND_BACK)
			heard = true
		motion.rest(depth)
		await field.passed
