class_name Gen5FieldPuzzleLeague
extends Gen5FieldPuzzle
## What the rooms of the sequels' League share: the one who waits there, and the way in, which is shut once they are met.

const MIDDLE := Vector3(256, 0, 256)
const CAMERAS: Array[int] = [0x1C, 0x1D, 0x1E, 0x1F]
const HOST: int = 0
const LANDING: int = 5 ## Frames before the ground is met that it shakes.


func furnish(archive: StringName, at: Vector3 = MIDDLE) -> void: ## Everything there, hidden.
	lay(archive)
	for index: int in things.size():
		place(index, at, false)


func who_waits() -> Gen5Actor:
	return field.crowd.find(HOST) as Gen5Actor


func league_disable_rail_lines(values: PackedInt32Array) -> void:
	for line: int in 3 if values[0] == 1 else 2:
		field.rails.set_open(line + 1, false)


func league_set_camera(values: PackedInt32Array) -> void:
	field.camera.set_setup(CAMERAS[values[0] - 1])


func quake(by: int, times: int, after: int) -> void: ## Up and down (`MarshalRoom_CameraShakeTask`).
	await field.go_on(after)
	field.camera.shake(PackedInt32Array([0, by, 3, times, 0, 0, 0, 0]))
	while field.camera.shaking():
		await field.passed
