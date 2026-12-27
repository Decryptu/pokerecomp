class_name Gen5FieldPuzzleDriftveilLift
extends Gen5FieldPuzzle
## The lift behind the entrance of the sequels' Driftveil Gym: one that the player rides alone, one with the leader.

const PLACE := Vector3(120, 0, 72)
const BOTTOM: float = -80.0
const SPEED: float = 2.0
const RIDER := Vector2i(7, 4)
const RIDES: int = 0x4000 ## A variable: 1 once the leader is there.


func enter() -> void:
	lay(&"gym_driftveil", 1)
	var with_rider: bool = field.state.variable(RIDES) == 1
	for index: int in 2:
		place(index, PLACE, with_rider == (index == 1)).motions[0].rest()
	if with_rider:
		things[1].play(0, true)


func _riders(with_rider: bool) -> Array[Gen5Actor]:
	var out: Array[Gen5Actor] = [body()]
	if with_rider and who_stands(RIDER.x, RIDER.y) != null:
		out.append(who_stands(RIDER.x, RIDER.y))
	return out


func driftveil_lift_place_at_bottom(values: PackedInt32Array) -> void:
	field.camera.unbind()
	if values[0] == 1:
		things[0].shown = false
		things[1].shown = true
	things[values[0]].at.y = BOTTOM
	for rider: Gen5Actor in _riders(values[0] == 1):
		rider.flies = true
		set_height(rider, BOTTOM)


func driftveil_lift_call_move(values: PackedInt32Array) -> void: ## 0 up, 1 down, 2 up with somebody.
	var down: bool = values[0] == 1
	var lift: Gen5Thing = things[int(values[0] == 2)]
	lift.at.y = 0.0 if down else BOTTOM
	lift.play(0, true)
	if down:
		field.camera.unbind()
	field.sound(&"SEQ_SE_FLD_59" if down else &"SEQ_SE_FLD_75")
	await carry(lift, _riders(values[0] == 2), BOTTOM if down else 0.0, SPEED)
	if down:
		return
	field.sound(&"SEQ_SE_FLD_60")
	field.camera.rebind()
	lift.play(0)
	while lift.going():
		await field.passed
	lift.motions[0].rest()
