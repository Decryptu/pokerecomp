class_name Gen5FieldPuzzleFrigate
extends Gen5FieldPuzzleFrigateGates
## The Plasma Frigate's hold in Black 2 and White 2: four switches to stand on, each between four halves of bridges that
## slide out or in at once. Two that meet carry the player over; one that is in leaves the way below it free.

const BRIDGES: int = 16
const FLOOR_SWITCHES: Array[Vector3] = [Vector3(136, 0, 712), Vector3(136, 0, 824), Vector3(360, 0, 712), Vector3(360, 0, 824)]
const GATE_SWITCHES: Array[Vector3] = [Vector3(152, 0, 264), Vector3(152, 0, 344), Vector3(344, 0, 264), Vector3(344, 0, 344)]
const GATE := Vector3(248, 0, 272)
const FIRST_HALF: int = 12 ## The things: the halves that slide, those that stay, and the two flashes of each of a switch's four.
const FLASHES: int = 46
const LINKS: int = 50
const IN: int = 0 ## The animations of a half.
const LIT: int = 1
const OUT: int = 2
const PLACES: StringName = &"frigate_bridges"
const PLACE_ROW: int = 16
const TURNS: Array[float] = [90.0, 270.0, 180.0, 0.0]
const WAYS: Array[Vector3] = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT] ## Where each of them points.
const ACROSS: float = 112.0
const FLOORS: StringName = &"frigate_floors"
const FLOOR_HEIGHTS: Array[int] = [-0x3002F, -0x8000] ## Of what is left when a half is in, and of the half when it is out.
const STARTS: Dictionary[StringName, int] = {RomRegistry.BLACK2: 0xD9B9, RomRegistry.WHITE2: 0x9999} ## Those that are out, as bits.
const EXTENDED: String = "bridges" ## In [member kept], and
const PRESSED: String = "pressed" ## the switch that is down.
const SOUND_OUT: StringName = &"SEQ_SE_SW_PLAZMASHIP_06"
const SOUND_IN: StringName = &"SEQ_SE_SW_PLAZMASHIP_07"

var _turns: PackedInt32Array = [] ## Of every half, as [constant TURNS] counts them.
var _moving: int = 0


func enter() -> void:
	lay(ARCHIVE)
	_beams = COUNT
	_levers = COUNT * 2
	_stand(GATE_SWITCHES, GATE, field.data.id == RomRegistry.WHITE2)
	kept.get_or_add(EXTENDED, STARTS[field.data.id])
	for index: int in COUNT:
		place(index, FLOOR_SWITCHES[index])
		_leave_at(index, DOWN if int(kept.get(PRESSED, -1)) == index else UP)
	_lay_bridges()
	_lay_floors()
	for index: int in range(FLASHES, things.size()):
		things[index].shown = false


func _lay_bridges() -> void:
	var rows: PackedByteArray = table(PLACES)
	for index: int in rows.size() / PLACE_ROW:
		_turns.append(rows.decode_s32(index * PLACE_ROW + 12))
		place(FIRST_HALF + index, spot(rows, index * PLACE_ROW)).turn = Basis(Vector3.UP, deg_to_rad(TURNS[_turns[index]]))
	for half: int in _turns.size():
		var thing: int = FIRST_HALF + half
		if half >= BRIDGES:
			if _is_out(_mate(half)):
				only(thing, [LIT])
		elif not _is_out(half):
			_leave_at(thing, IN)
		else:
			_leave_at(thing, OUT)
			if _is_out(_mate(half)):
				things[thing].motions[LIT].finish()


func _is_out(half: int) -> bool: ## Those that stay always are, as is what is not there.
	return half not in range(BRIDGES) or bit(kept, EXTENDED, half)


func _mate(half: int) -> int: ## The one that it meets, -1 for none.
	var there: Vector3 = things[FIRST_HALF + half].at + WAYS[_turns[half]] * ACROSS
	for other: int in _turns.size():
		if things[FIRST_HALF + other].at == there and _turns[other] == _turns[half] ^ 1:
			return other
	return -1


func _lay_floors() -> void: ## Under two that meet and are both in, the squares between them are free as well.
	var rows: PackedByteArray = table(FLOORS)
	field.ground.slabs.clear()
	for half: int in BRIDGES:
		var out: bool = _is_out(half)
		var at: int = (half if out else half + BRIDGES) * 4
		var area := Rect2i(rows[at], rows[at + 1], rows[at + 2], rows[at + 3])
		var mate: int = _mate(half)
		if not out and mate in range(half, BRIDGES) and not _is_out(mate):
			area.size.y += 1
		field.ground.slabs.append({"on": true, "area": area, "height": FLOOR_HEIGHTS[int(out)], "square": HARD})


func leave() -> void:
	field.ground.slabs.clear()


func frigate_press_switch(values: PackedInt32Array) -> void:
	var first: int = values[0] * COUNT
	kept[EXTENDED] = int(kept[EXTENDED]) ^ ((1 << COUNT) - 1) << first
	kept[PRESSED] = values[0]
	_lay_floors()
	for index: int in COUNT:
		only(index, [DOWN if index == values[0] else UP])
		if _is_out(first + index):
			_extend(first + index)
		else:
			_withdraw(first + index)
	field.sound(SOUND_SWITCH)
	while _moving > 0:
		await field.passed


func _withdraw(half: int) -> void:
	_moving += 1
	var mate: int = _mate(half)
	if _is_out(mate):
		things[FIRST_HALF + mate].motions[LIT].on = false
	field.sound(SOUND_IN)
	await played(only(FIRST_HALF + half, [IN]), IN)
	_moving -= 1


func _extend(half: int) -> void:
	_moving += 1
	_flash(FLASHES + half % COUNT, half)
	field.sound(SOUND_OUT)
	await played(only(FIRST_HALF + half, [OUT]), OUT)
	var mate: int = _mate(half)
	if _is_out(mate):
		only(FIRST_HALF + mate, [LIT])
		only(FIRST_HALF + half, [LIT])
		_flash(LINKS + half % COUNT, half)
		field.sound(SOUND_IN)
	_moving -= 1


func _flash(index: int, half: int) -> void:
	var over_it: Gen5Thing = only(index, range(things[index].motions.size()))
	over_it.at = things[FIRST_HALF + half].at
	over_it.turn = things[FIRST_HALF + half].turn


func frigate_set_lights_state(values: PackedInt32Array) -> void:
	frigate_set_switch_light_state(values)


func frigate_play_group_a_second(values: PackedInt32Array) -> void:
	frigate_play_switch_light_anim(values)


func frigate_play_group_b_second(values: PackedInt32Array) -> void:
	frigate_play_switch_anim(values)
