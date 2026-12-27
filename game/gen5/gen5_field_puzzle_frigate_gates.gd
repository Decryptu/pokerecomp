class_name Gen5FieldPuzzleFrigateGates
extends Gen5FieldPuzzle
## The Plasma Frigate's way below in Black 2 and White 2: four beams across it, which go out one by one at switches in
## the one game and all together at a password in the other.

const ARCHIVE: StringName = &"gimmick_plasma_frigate"
const SCENE: int = 1
const COUNT: int = 4
const HELD: int = 0 ## The animations of a beam, and
const GOES: int = 1
const UP: int = 0 ## those of a switch.
const DOWN: int = 1
const SWITCHES: Array[Vector3] = [Vector3(104, 0, 120), Vector3(104, 0, 200), Vector3(264, 0, 120), Vector3(264, 0, 200)]
const BEAM := Vector3(184, 0, 112)
const APART: float = -16.0
const PASSWORDS: StringName = &"frigate_passwords"
const SOUND_SWITCH: StringName = &"SEQ_SE_SW_PLAZMASHIP_04"
const SOUND_BEAM: StringName = &"SEQ_SE_SW_PLAZMASHIP_05"

var _levers: int = 0 ## The first of either in [member things].
var _beams: int = COUNT


func enter() -> void:
	lay(ARCHIVE, SCENE)
	_stand(SWITCHES, BEAM, field.data.id == RomRegistry.BLACK2)


func _stand(switches: Array[Vector3], beam: Vector3, by_switches: bool) -> void:
	for index: int in COUNT:
		place(_levers + index, switches[index], by_switches)
		place(_beams + index, beam + Vector3(0, 0, APART * index)).play(HELD, true)


func _leave_at(index: int, motion: int) -> Gen5Thing: ## The end of one of its animations.
	var out: Gen5Thing = only(index, [motion])
	out.motions[motion].finish()
	return out


func frigate_set_switch_light_state(values: PackedInt32Array) -> void: ## Whether that beam is out already.
	var lever: Gen5Thing = things[_levers + values[0]]
	var seen: bool = lever.shown
	_leave_at(_levers + values[0], DOWN if values[1] == 1 else UP).shown = seen
	if values[1] == 1:
		_leave_at(_beams + values[0], GOES)
	else:
		only(_beams + values[0], [HELD], true)


func frigate_play_switch_anim(values: PackedInt32Array) -> void:
	only(_levers + values[0], [DOWN])
	field.sound(SOUND_SWITCH)


func frigate_play_switch_light_anim(values: PackedInt32Array) -> void:
	things[_beams + values[0]].play(GOES)
	field.sound(SOUND_BEAM)


func frigate_get_password_index(_values: PackedInt32Array) -> int:
	return field.state.trainer_id % _passwords().size()


func frigate_enter_password(values: PackedInt32Array) -> int: ## Whether it was the player's.
	field.ask({"kind": "screen", "screen": "naming", "what": "password"}, func(_answer: Variant) -> void: pass)
	while field.asking:
		await field.passed
	return int(field.answered != null and String(field.answered).to_lower() == _passwords()[frigate_get_password_index(values)].to_lower())


func _passwords() -> PackedStringArray:
	return Gen5Records.texts(field.data.id, field.files, PASSWORDS)
