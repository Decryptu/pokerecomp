class_name Gen5FieldPuzzleBadges
extends Gen5FieldPuzzle
## The way to the Pokémon League of Black 2 and White 2: eight gates that each look for a badge, and the great one behind.

const ARCHIVE: StringName = &"gimmick_badge_gate"
const GATES: int = 9
const LOOKING: int = 0 ## Things, by gate: while it looks for the badge; the last one has none.
const CLOSED: int = 8
const GREAT: int = 17 ## The last one as it opens.
const OPEN: int = 18
const FIRST_GATE := Vector3(77, 5, 53)
const NEXT_GATE := Vector3(-5, 0, 0)
const LAST_GATE := Vector3(36, 5, 47)
const FIRST_VARIABLE: int = 0x40E4
const PASSED: int = 2
const SOUND_LOOKS: StringName = &"SEQ_SE_SW_BCG_06"
const SOUND_FOUND: StringName = &"SEQ_SE_SW_BCG_01"
const FOUND_AT: int = 50
enum Great { OPENS, GLOWS, OPENED }
const GREAT_SOUNDS: Dictionary[int, Array] = {
	0: [&"SEQ_SE_SW_BCG_02"], 100: [&"SEQ_SE_SW_BCG_03"],
	140: [&"SEQ_SE_SW_BCG_04", &"SEQ_SE_SW_BCG_07"], 330: [&"SEQ_SE_SW_BCG_05"],
}
const QUAKES: Array[Vector3i] = [Vector3i(138, 315, 1), Vector3i(385, 430, 2)] ## From and to which frame, and how far.
const QUAKE_PERIOD: int = 4


func enter() -> void:
	for scene: int in 4:
		lay(ARCHIVE, scene)
	for gate: int in GATES:
		var at: Vector3 = (LAST_GATE if gate == GATES - 1 else FIRST_GATE + NEXT_GATE * gate) * TILE
		var is_open: bool = field.state.variable(FIRST_VARIABLE + gate) == PASSED
		if gate < GATES - 1:
			place(LOOKING + gate, at, false).rest()
		place(CLOSED + gate, at, not is_open)
		place(OPEN + gate, at, is_open).rest()
		if is_open:
			_glow(gate)
	place(GREAT, LAST_GATE * TILE, false).rest()
	things[GREAT].motions[Great.OPENED].on = false


func _glow(gate: int) -> void: ## In step with those that are open.
	var others: int = range(GATES).find_custom(func(other: int) -> bool: return things[OPEN + other].going())
	things[OPEN + gate].play(0, true)
	if others >= 0:
		things[OPEN + gate].motions[0].at = things[OPEN + others].motions[0].at


func gate_play_check(values: PackedInt32Array) -> void:
	var looking: Gen5Thing = things[LOOKING + values[0]]
	things[CLOSED + values[0]].shown = false
	looking.shown = true
	looking.play_all()
	field.sound(SOUND_LOOKS)
	await field.go_on(FOUND_AT)
	field.sound(SOUND_FOUND)
	await played(looking)
	looking.shown = false
	things[OPEN + values[0]].shown = true
	_glow(values[0])


func gate_play_last_gate(_values: PackedInt32Array) -> void:
	var great: Gen5Thing = things[GREAT]
	await darken(true)
	field.camera.move_to(0x1DD8, 0, 0x18D000, Vector3(0x1F8000, 0x6005F, 0x26E000), 1)
	await darken(false)
	things[CLOSED + GATES - 1].shown = false
	great.shown = true
	great.play(Great.GLOWS)
	for frame: int in QUAKES[-1].y:
		for id: StringName in GREAT_SOUNDS.get(frame, []):
			field.sound(id)
		_quake(frame)
		if not great.going(Great.GLOWS) and great.motions[Great.GLOWS].on:
			great.motions[Great.GLOWS].on = false
			great.play(Great.OPENS)
			great.play(Great.OPENED, true)
		await field.passed
	field.camera.nudge = Vector3.ZERO
	great.shown = false
	things[OPEN + GATES - 1].shown = true
	_glow(GATES - 1)


func _quake(frame: int) -> void:
	for quake: Vector3i in QUAKES:
		if frame >= quake.x and frame <= quake.y:
			var angle: float = TAU * (frame - quake.x) / QUAKE_PERIOD
			field.camera.nudge = Vector3(sin(angle), cos(angle), 0.0) * (quake.z if frame < quake.y else 0)
