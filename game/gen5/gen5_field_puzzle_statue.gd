class_name Gen5FieldPuzzleStatue
extends Gen5FieldPuzzle
## The Pokémon League's middle: the lights before the Elite Four's rooms, one for each of them, and the statue whose
## ground sinks to the Champion once all four are beaten.

const ARCHIVE: StringName = &"gimmick_league_statue"
const PLACES: Array[Vector3] = [
	Vector3(512, 0, 672), Vector3(512, 0, 672), Vector3(544, 0, 704),
	Vector3(448, 0, 624), Vector3(448, 0, 704), Vector3(544, 0, 624),
]
const FLOOR: int = 0
const FIRST_LIGHT: int = 2
const BEATEN: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [0x96B, 0x96A, 0x969, 0x96C], Gen5Layout.SECOND: [0x969, 0x968, 0x967, 0x96A]}
const SINKS: int = 24 ## A curve.
const BELOW: int = 138
const LOOKS_FOR: int = 20


func enter() -> void:
	lay(ARCHIVE)
	var beaten: Array = BEATEN[field.family].map(func(flag: int) -> bool: return field.state.flag(flag))
	for index: int in PLACES.size():
		place(index, PLACES[index])
		if index >= FIRST_LIGHT:
			things[index].play(int(beaten[index - FIRST_LIGHT]), true)
		elif false not in beaten:
			things[index].play(0, true)


func call_league_lift_warp(_values: PackedInt32Array) -> void:
	field.camera.take()
	field.camera.unbind()
	field.camera.move_to(0x1D7D, 0, 0x16C000, Vector3(0x1F8000, -0x40000, 0x264000), LOOKS_FOR)
	while field.camera.moving():
		await field.passed
	field.sound(Gen5FieldPuzzleLift.SOUND_RIDES)
	body().flies = true
	var sinks := NdsCurve.new(field.files.member(ARCHIVE, SINKS))
	for frame: int in sinks.frames:
		things[FLOOR].at.y = sinks.place_at(frame).y
		set_height(body(), things[FLOOR].at.y)
		await field.passed
	field.fade(true)
	while field.fading():
		await field.passed
	field.camera.give_back()
	await field.change_zone(&"plain", {"zone": BELOW, "at": Gen5FieldPuzzleLift.STANDS, "facing": Gen4Object.Way.SOUTH})
	await (field.puzzle as Gen5FieldPuzzleLift).arrive()
