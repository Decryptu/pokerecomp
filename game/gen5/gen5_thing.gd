class_name Gen5Thing
extends RefCounted
## One model of a place's machinery, which is no prop of its map (`FieldExpObj`): where it stands and how far its
## animations are. Who draws the field looks at them after every step.

var model: Array ## `[archive, member, number in it]`
var texture: Array ## `[archive, member]`
var at := Vector3.ZERO ## In units, 16 to a tile.
var turn := Basis.IDENTITY
var size := Vector3.ONE
var shown: bool = true
var alpha: int = 31
var painted: Dictionary = {} ## By name of a texture of it, the [Gen5Plate] over it, whose `like` names another with the colours that it takes.
var clear: bool = false ## Fog leaves it as it is,
var lamp := Vector2.ZERO ## and what is seen through it: how wide a cone from its foot, and what share of that its top is.
var motions: Array[Motion] = []


class Motion extends RefCounted:
	var file: Array ## `[archive, member, number in it]`
	var on: bool = false ## The model follows it, moving or not.
	var paused: bool = false
	var loops: bool = true
	var ended: bool = false ## It came to its last picture and stays there.
	var pace: float = 1.0 ## Pictures a frame, below 0 for backwards.
	var at: float = 0.0
	var frames: int = 0

	func step() -> void:
		if not on or paused or frames <= 0:
			return
		at += pace
		if loops:
			at = fposmod(at, frames)
		else:
			ended = at < 0.0 or at > frames - 1
			at = clampf(at, 0.0, frames - 1)


	func start(again: bool = false, speed: float = 1.0) -> void: ## From its first picture, or its last when it goes backwards.
		on = true
		paused = false
		ended = false
		loops = again
		pace = speed
		at = 0.0 if speed >= 0.0 else float(frames - 1)


	func rest(picture: float = 0.0) -> void: ## Stands still on one.
		on = true
		paused = true
		at = picture


	func finish() -> void: ## Stands on its last.
		rest(frames - 1)
		ended = true


	func going() -> bool:
		return on and not paused and not ended


static func from(files: Gen4Files, scene: Dictionary, row: Array) -> Gen5Thing:
	var out := Gen5Thing.new()
	var held: Array = scene.files
	out.model = [StringName(held[int(row[0])][0]), int(held[int(row[0])][1]), int(row[1])]
	out.texture = [StringName(held[int(row[2])][0]), int(held[int(row[2])][1])]
	for pair: Array in row[3]:
		var motion := Motion.new()
		motion.file = [StringName(held[int(pair[0])][0]), int(held[int(pair[0])][1]), int(pair[1])]
		motion.frames = NdsModelAnimation.length(files.member(motion.file[0], motion.file[1]), motion.file[2])
		out.motions.append(motion)
	return out


func step() -> void:
	for motion: Motion in motions:
		motion.step()


func play(index: int, loops: bool = false, pace: float = 1.0) -> void:
	motions[index].start(loops, pace)


func play_all(loops: bool = false, pace: float = 1.0) -> void:
	for index: int in motions.size():
		play(index, loops, pace)


func rest(ended: bool = false) -> void: ## All its animations stand still, on their first picture or their last.
	for motion: Motion in motions:
		if ended:
			motion.finish()
		else:
			motion.rest()


func going(index: int = 0) -> bool:
	return motions[index].going()
