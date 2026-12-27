class_name Gen5FieldPuzzleVirbank
extends Gen5FieldPuzzle
## Virbank's Gym: a band whose song loses a voice with each of its musicians who is beaten, louder the nearer the player
## is to the stage, and the loudspeakers beside it. Its two rooms share it.

const STAGE_ZONE: int = 502
const SONG: StringName = &"SEQ_BGM_POISONE_GYM_01"
const VOICES: Dictionary[int, int] = {1: 0x4000, 2: 0x4001, 3: 0x4002, 4: 0x4003} ## Heard as long as the variable is 0.
const SINGER: int = 0x4002
const SPEAKERS: Array[Vector3] = [Vector3(29, 0, 78), Vector3(243, 0, 78), Vector3(227, 18, 25)]
const LEVELS: Array[int] = [127, 78, 38, 12]
const NOWHERE: int = -1
const FADE: int = 30
const HALL := Rect2i(0, 0, 12, 18)
const HALL_NEAR: int = 11 ## Rows before the door, which is farther.
const STAGE := Rect2i(0, 0, 17, 16)
const LOUD: Dictionary[int, Array] = { ## Squares beside the loudspeakers, by row.
	1: [12], 2: [12], 3: [1, 2, 3, 12, 13, 14, 15], 4: [3, 13], 5: [3], 6: [1, 2, 3, 13, 14, 15],
}

var _level: int = NOWHERE


func enter() -> void:
	lay(&"gym_virbank")
	for index: int in SPEAKERS.size():
		place(index, SPEAKERS[index], field.zone == STAGE_ZONE).play_all(true)
		if field.state.variable(SINGER) == 1:
			virbank_gym_stop_model_animations([index])
	var heard: Dictionary = {}
	for voice: int in VOICES:
		heard[voice] = field.state.variable(VOICES[voice]) == 0
	_level = _level_here()
	sing(SONG, heard, NdsSound.NONE if _level == NOWHERE else LEVELS[_level], FADE)


func step() -> void:
	super()
	var level: int = _level_here()
	if level != NOWHERE and level != _level:
		_level = level
		sing(SONG, {}, LEVELS[level], FADE)


func _level_here() -> int:
	var at := Vector2i(body().tile.x, body().tile.z)
	if field.zone == STAGE_ZONE:
		if not STAGE.has_point(at):
			return NOWHERE
		return 0 if LOUD.has(at.y) and at.x in LOUD[at.y] else 1
	if not HALL.has_point(at):
		return NOWHERE
	return 2 if at.y < HALL_NEAR else 3


func virbank_gym_stop_model_animations(values: PackedInt32Array) -> void:
	for motion: Gen5Thing.Motion in things[values[0]].motions:
		motion.on = false


func virbank_gym_set_actor_flag(values: PackedInt32Array) -> void: ## That musician plays no more.
	var who: Gen4Object = field.crowd.find(values[0])
	if who != null:
		who.frozen = true
