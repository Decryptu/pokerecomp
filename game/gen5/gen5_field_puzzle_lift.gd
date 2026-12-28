class_name Gen5FieldPuzzleLift
extends Gen5FieldPuzzle
## Under the Pokémon League: the ground from above comes down with the player.

const PLACE := Vector3(480, 2, 1296)
const STANDS := Vector3i(30, 0, 83)
const LANDS: int = 25 ## A curve.
const QUAKE: Array[int] = [2, 0, 3, 2, 0, 1, 2, 0]
const SOUND_RIDES: StringName = &"SEQ_SE_FLD_148"
const SOUND_LANDS: StringName = &"SEQ_SE_FLD_94"
enum Part { FLOOR, GLOW }


func enter() -> void:
	lay(Gen5FieldPuzzleStatue.ARCHIVE, 1)
	place(Part.FLOOR, PLACE)
	place(Part.GLOW, PLACE, false)


func arrive() -> void:
	var lands := NdsCurve.new(field.files.member(Gen5FieldPuzzleStatue.ARCHIVE, LANDS))
	field.camera.set_late(false)
	body().flies = true
	_lower(lands, 0)
	things[Part.GLOW].shown = true
	for thing: Gen5Thing in things:
		thing.play_all()
	field.fade(false)
	while field.fading():
		await field.passed
	for frame: int in lands.frames:
		_lower(lands, frame)
		await field.passed
	body().flies = false
	field.put({"kind": "stop_sound", "id": SOUND_RIDES})
	field.sound(SOUND_LANDS)
	field.camera.shake(PackedInt32Array(QUAKE))
	for thing: Gen5Thing in things:
		await played(thing)
	place(Part.GLOW, PLACE, false)
	field.camera.set_late(true)


func _lower(lands: NdsCurve, frame: int) -> void:
	things[Part.FLOOR].at.y = lands.place_at(frame).y
	set_height(body(), things[Part.FLOOR].at.y)
