class_name Gen5FieldPuzzleDriftveil
extends Gen5FieldPuzzle
## The upper floor of the sequels' Driftveil Gym: pads that carry the player over the gaps, their switches, and the lifts.

const ARCHIVE: StringName = &"gym_driftveil"
const REACHES: Array[int] = [7, 4, 18, 14] ## Tiles, by the kind of a pad.
const PAD_ROW: int = 8 ## `{kind: u32, x, z, way, the switch it lands on}`
const LONG: int = 2 ## From this kind on they pass over people.
const PADS: int = 41 ## A model for two.
const SWITCHES: int = 36
const COLUMNS: int = 6
const FIRST_SWITCH: int = 41 ## Things.
const FIRST_LIFT: int = 77
const LIFTS: Array[Vector3] = [Vector3(264, 0, 472), Vector3(744, 0, 472), Vector3(264, 0, 1000), Vector3(744, 0, 1000)]
const FREIGHT_WITH: int = 81
const FREIGHT: int = 82
const LIFT_RIDERS: Array[int] = [83, 84] ## Unseen here: the bodies themselves are drawn in front.
const FREIGHTS: Dictionary[int, Vector3] = {FREIGHT_WITH: Vector3(744, 0, 296), FREIGHT: Vector3(184, 0, 1400)}
const UP: float = 80.0
const LAMP := Vector2(0.95, 0.6)
const LIFT_SWITCH: int = 30
const COVERS: Array[Vector3] = [ ## Of the way in, from a corner to the one across.
	Vector3(144, 48, 1264), Vector3(224, 48, 1488), Vector3(144, 48, 1108), Vector3(224, 48, 1256), Vector3(168, 48, 1256), Vector3(200, 48, 1264),
	Vector3(104, 48, 1264), Vector3(320, 48, 1328), Vector3(90, 40, 1104), Vector3(130, 40, 1224), Vector3(128, 48, 1176), Vector3(144, 48, 1224),
	Vector3(90, 16, 1224), Vector3(144, 48, 1224), Vector3(136, 48, 1488), Vector3(232, 176, 1472),
	Vector3(144, 32, 1224), Vector3(144, 48, 1248),
]
const LIFT_SQUARE := Vector2i(6, 63)
const RIDER := Vector2i(46, 18)
const PAD_PACE: float = 6.3125
const FRAMES_A_TILE: int = 4
const PASSES: int = 12 ## Frames from either end while nobody is in the way.
const RIDES: int = 0x40B7 ## A variable: 1 while the pads stand still.
const SOUND_PAD: StringName = &"SEQ_SE_SW_GRGYM_01"
const SOUND_SWITCH: StringName = &"SEQ_SE_SW_GRGYM_02"

var _pads: PackedByteArray


func enter() -> void:
	_pads = Gen5Tables.of(field.files, &"driftveil_pads")
	lay(ARCHIVE)
	for index: int in PADS:
		var ends: Array[Vector3] = [_middle(index * 2), _middle(index * 2 + 1)]
		place(index, (ends[0] + ends[1]) / 2.0).motions[0].rest()
	for index: int in SWITCHES:
		place(FIRST_SWITCH + index, Vector3(10 * (index % COLUMNS) + 6.5, 0, 11 * (index / COLUMNS) + 7.5) * TILE, false).motions[0].rest()
		things[FIRST_SWITCH + index].lamp = LAMP
	for index: int in LIFTS.size():
		place(FIRST_LIFT + index, LIFTS[index]).motions[0].rest()
	for index: int in FREIGHTS:
		place(index, FREIGHTS[index]).motions[0].rest()
	things[FREIGHT_WITH].play(0, true)
	for index: int in range(FREIGHT + 1, things.size()):
		things[index].shown = false
	for index: int in range(0, COVERS.size(), 2):
		var half: Vector3 = (COVERS[index + 1] - COVERS[index]) / 2.0
		var along: Vector3 = Vector3(half.x, 0.0, 0.0) if half.x != 0.0 else Vector3(0.0, 0.0, half.z)
		covers.append(Transform3D(along, half - along, along.cross(half - along).normalized(), COVERS[index] + half))
	for index: int in SWITCHES:
		if bit(lasting, "pressed", index):
			_press(index, false)


func _come_upon(index: int) -> void:
	if not bit(lasting, "pressed", index):
		_press(index)


func _middle(pad: int) -> Vector3:
	return Vector3(_pads[pad * PAD_ROW + 4] + 0.5, 0, _pads[pad * PAD_ROW + 5] + 0.5) * TILE


func _press(index: int, now: bool = true) -> void:
	if now:
		set_bit(lasting, "pressed", index)
		field.sound(SOUND_SWITCH)
	things[FIRST_SWITCH + index].shown = true
	things[FIRST_SWITCH + index].play(0, true)


func step() -> void:
	super()
	var at: Vector3i = body().grid()
	if LIFT_SQUARE == Vector2i(at.x, at.z):
		_come_upon(LIFT_SWITCH)


func on_push(way: int) -> bool:
	if field.state.variable(RIDES) == 1:
		return false
	var at: Vector3i = body().grid()
	for pad: int in _pads.size() / PAD_ROW:
		var row: int = pad * PAD_ROW
		if _pads[row + 4] == at.x and _pads[row + 5] == at.z and _pads[row + 6] == way:
			field.run_task(_ride.bind(pad))
			return true
	return false


func _ride(pad: int) -> void:
	var row: int = pad * PAD_ROW
	var way: int = _pads[row + 6]
	await jump_ahead()
	var tiles: int = REACHES[_pads[row]]
	var to: Vector2i = Vector2i(body().tile.x, body().tile.z) + Gen4Object.STEPS[way] * tiles
	var carrier: Gen5Thing = things[pad >> 1]
	carrier.play(0, true, PAD_PACE if way in [Gen4Object.Way.NORTH, Gen4Object.Way.EAST] else -PAD_PACE)
	field.sound(SOUND_PAD)
	var frames: int = tiles * FRAMES_A_TILE
	field.slide(body(), Vector3(to.x, body().grid().y, to.y), frames)
	for frame: int in frames:
		if _pads[row] >= LONG:
			body().solid = frame < PASSES or frame >= frames - PASSES
		await field.passed
	while not body().finished():
		await field.passed
	_come_upon(_pads[row + 7])
	await jump_ahead()
	carrier.motions[0].paused = true
	field.put({"kind": "stop_sound", "id": SOUND_PAD})


func driftveil_gym_call_elevator(values: PackedInt32Array) -> void: ## Which, and whether it goes down.
	var lift: Gen5Thing = things[FIRST_LIFT + values[0]]
	var down: bool = values[1] != 0
	lift.at.y = UP if down else 0.0
	lift.clear = true
	if not down:
		lift.play(0, true)
	field.sound(&"SEQ_SE_FLD_59")
	await carry(lift, [body()], 0.0 if down else UP, 3.0)
	if down:
		lift.motions[0].rest()
	lift.clear = false
	field.put({"kind": "stop_sound", "id": &"SEQ_SE_FLD_59"})


func driftveil_gym_prepare_freight(_values: PackedInt32Array) -> void:
	field.camera.unbind()
	things[FREIGHT].at.y = UP
	set_height(body(), UP)
	body().flies = true


func driftveil_gym_call_freight(values: PackedInt32Array) -> void: ## 0 down, 1 up, 2 up with somebody.
	await _freight(values[0] != 0, values[0] == 2)


func _freight(up: bool, with_rider: bool) -> void:
	var lift: Gen5Thing = things[FREIGHT_WITH if with_rider else FREIGHT]
	var riders: Array[Gen5Actor] = [body()]
	if with_rider and who_stands(RIDER.x, RIDER.y) != null:
		riders.append(who_stands(RIDER.x, RIDER.y))
	lift.play(0, true)
	lift.clear = with_rider
	lift.at.y = 0.0 if up else UP
	if up:
		field.camera.unbind()
	field.sound(&"SEQ_SE_FLD_59" if up else &"SEQ_SE_FLD_75")
	await carry(lift, riders, UP if up else 0.0, 2.0)
	if up:
		return
	field.sound(&"SEQ_SE_FLD_60")
	await shake(-2, 4)
	field.camera.rebind()
	lift.motions[0].start(false)
	while lift.going():
		await field.passed
	lift.motions[0].rest()
