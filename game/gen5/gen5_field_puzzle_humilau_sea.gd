class_name Gen5FieldPuzzleHumilauSea
extends Gen5FieldPuzzle
## The sea around Humilau City in Black 2 and White 2, out of which Marlon jumps onto the pier.

const ARCHIVE: StringName = &"gym_humilau"
const SPLASH: int = 22
const MOVEMENTS: Array[int] = [23, 24]
const FROM := Vector3(791 * 16 + 8, -80, 151 * 16 + 8)
const HEIGHTS: Array[int] = [2, 6, 10, 14, 18, 21, 24, 27, 30, 32, 34, 36, 38, 38, 36, 34, 33, 31, 29, 28, 26, 24, 22] ## By frame, in units.
const SKY: float = 250.0
const SOUND_SPLASH: StringName = &"SEQ_SE_SW_SHIZUI"
const SOUND_LANDS: StringName = &"SEQ_SE_FLD_17"


func enter() -> void:
	build(ARCHIVE, SPLASH, MOVEMENTS).shown = false


func plugin15_show_splash(values: PackedInt32Array) -> void:
	only(0, [0, 1]).at = Vector3(values[0], signed(values[1]), values[2]) * TILE
	field.sound(SOUND_SPLASH)


func plugin15_jump_actor_out(values: PackedInt32Array) -> void: ## To a square, by any way.
	var who: Gen5Actor = field.crowd.find(values[0]) as Gen5Actor
	if who == null:
		return
	var to: Vector3 = over(values[1], 0, values[2])
	to.y = field.ground.height(int(SKY * Gen4Object.UNIT), int(to.x * Gen4Object.UNIT), int(to.z * Gen4Object.UNIT)) / float(Gen4Object.UNIT)
	who.flies = true
	for frame: int in HEIGHTS.size():
		var at: Vector3 = FROM.lerp(to, float(frame) / (HEIGHTS.size() - 1))
		_put(who, Vector3(at.x, FROM.y + HEIGHTS[frame], at.z))
		await field.passed
	while where(who).y > to.y:
		set_height(who, where(who).y - 1.0)
		await field.passed
	who.flies = false
	_put(who, to, true)
	field.sound(SOUND_LANDS)


func _put(who: Gen5Actor, at: Vector3, to_stay: bool = false) -> void:
	who.stand_at(Vector3i(at * Gen4Object.UNIT), to_stay)
