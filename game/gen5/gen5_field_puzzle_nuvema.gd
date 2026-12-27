class_name Gen5FieldPuzzleNuvema
extends Gen5FieldPuzzle
## Nuvema Town as the journey begins in Black and White: the birds that rise around the friends and the sun's glare, or
## the bats of the night. Scripts say beforehand that they will be seen, and they are gone for good once they were.

const ARCHIVE: StringName = &"gimmick_nuvema"
const PLACE := Vector3(784 * 16, 0, 752 * 16)
const WAITS: String = "nuvema" ## In [member lasting].
const PEAK: int = 60
const SOUND_NIGHT: StringName = &"SEQ_SE_OPEN_01"
const SOUND_DAY: StringName = &"SEQ_SE_OPEN_02"
const SOUND_PEAK: StringName = &"SEQ_SE_OPEN_03"

var _night: bool = false
var _plays: bool = false


func enter() -> void:
	_night = field.clock.night()
	lay(ARCHIVE, int(_night))
	place(0, PLACE, lasting.get(WAITS, false))
	if things[0].shown:
		things[0].rest()


func step() -> void:
	super()
	if not _plays:
		return
	var flock: Gen5Thing = things[0]
	if not _night and flock.motions[0].at == PEAK:
		field.sound(SOUND_PEAK)
	if not flock.going():
		flock.shown = false
		_plays = false
		lasting.erase(WAITS)


func nuvema_gimmick_set_visible(_values: PackedInt32Array) -> void: ## Before the town is.
	lasting[WAITS] = true


func nuvema_gimmick_play(_values: PackedInt32Array) -> void:
	_plays = true
	things[0].shown = true
	things[0].play_all()
	field.sound(SOUND_NIGHT if _night else SOUND_DAY)


func nuvema_gimmick_wait_anim(_values: PackedInt32Array) -> void:
	while _plays:
		await field.passed
