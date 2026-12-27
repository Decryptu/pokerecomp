class_name Gen5FieldPuzzleDriftveilCage
extends Gen5FieldPuzzle
## The lift behind the entrance of Black and White's Driftveil Gym (`field_gimmick_lift`): down to the mine, and back.

const ARCHIVE: StringName = &"gym_driftveil"
const SPEED: float = 2.0
const PLACE := Vector3(120, 0, 72)
const BOTTOM: float = -80.0
const SOUND_LEAVES: StringName = &"SEQ_SE_FLD_59"
const SOUND_COMES: StringName = &"SEQ_SE_FLD_75"
const SOUND_STOPS: StringName = &"SEQ_SE_FLD_60"


func enter() -> void:
	lay(ARCHIVE, 1)
	place(0, PLACE).motions[1].rest()


func _leave_with(cage: Gen5Thing, from: float, to: float) -> void: ## The camera stays.
	cage.at.y = from
	field.camera.unbind()
	field.sound(SOUND_LEAVES)
	await carry(cage, [body()], to, SPEED)


## Its gate opens at the end, one of its two animations; the other one is how it stands.
func _come_with(cage: Gen5Thing, from: float, to: float, gate: int, jolt: int = 0) -> void:
	cage.at.y = from
	cage.motions[1 - gate].on = false
	cage.motions[gate].rest()
	field.sound(SOUND_COMES)
	await carry(cage, [body()], to, SPEED)
	field.sound(SOUND_STOPS)
	await shake(-2.0, jolt)
	field.camera.rebind()
	cage.play(gate)
	await played(cage, gate)
	cage.motions[gate].on = false
	cage.motions[1 - gate].rest()


func _wait_at(cage: Gen5Thing, height: float) -> void: ## Behind a dark screen, before it comes.
	field.camera.unbind()
	cage.at.y = height
	set_height(body(), height)
	body().flies = true


func driftveil_lift_place_at_bottom(_values: PackedInt32Array) -> void:
	_wait_at(things[0], BOTTOM)


func driftveil_lift_call_move(values: PackedInt32Array) -> void: ## Whether it goes down.
	if values[0] != 0:
		await _leave_with(things[0], 0.0, BOTTOM)
	else:
		await _come_with(things[0], BOTTOM, 0.0, 0)
