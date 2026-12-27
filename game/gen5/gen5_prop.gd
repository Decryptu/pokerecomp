class_name Gen5Prop
extends RefCounted
## A thing of the land that somebody holds, so that it moves by itself (`FieldPropHandle`).

const NOT_OF_LAND := Vector3i(-1, -1, -1)

var key: Vector3i = NOT_OF_LAND ## The block and the place in its list of the one it stands for.
var index: int = 0 ## In the [Gen5PropSet].
var at := Vector3.ZERO ## In units.
var turn: int = 0
var motions: Array[Gen5Thing.Motion] = []
var together: int = 1
var current: int = 0


static func from(things: Gen5PropSet, row: Dictionary, of_key: Vector3i = NOT_OF_LAND) -> Gen5Prop:
	var out := Gen5Prop.new()
	out.key = of_key
	out.at = row.at
	out.turn = row.turn
	out.become(things, row.index)
	return out


func become(things: Gen5PropSet, which: int) -> void:
	index = which
	together = maxi(things.together(index), 1)
	motions.clear()
	for number: int in things.movements(index):
		var motion := Gen5Thing.Motion.new()
		motion.frames = things.length(index, number)
		motions.append(motion)


func play(which: int, loops: bool, pace: float) -> void:
	current = which
	for number: int in motions.size():
		motions[number].on = false
		if number / together == which:
			motions[number].start(loops, pace)


func set_paused(on: bool) -> void:
	for motion: Gen5Thing.Motion in motions:
		motion.paused = on


func finish(which: int) -> void:
	play(which, false, 1.0)
	for motion: Gen5Thing.Motion in motions:
		if motion.on:
			motion.finish()


func playing() -> bool:
	return motions.any(func(motion: Gen5Thing.Motion) -> bool: return motion.going())


func step() -> void:
	for motion: Gen5Thing.Motion in motions:
		motion.step()
