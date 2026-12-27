class_name Gen5FieldPuzzleCaitlin
extends Gen5FieldPuzzleLeague
## Caitlin's room: a way of stars, and the dream out of which she floats down.

const ARCHIVE: StringName = &"gimmick_league_caitlin"
enum Part { PILLARS, DREAM, LANDING, SKY, STARS, DARK }
const SOUND: StringName = &"SEQ_SE_SW_CATTLEYA_03"
const SPEED_PART: float = 256.0 / 4096.0


func enter() -> void:
	furnish(ARCHIVE)
	if kept.get("awake", false):
		only(Part.PILLARS, [0, 1], true)
		return
	who_waits().hidden = true
	only(Part.DARK, [0], true)
	only(Part.DREAM, [4], true)
	if not kept.get("risen", false):
		only(Part.SKY, [0], true)
		things[Part.STARS].shown = true


func leave() -> void:
	hush(SOUND)


func league_play_caitlin_ambience(_values: PackedInt32Array) -> void:
	hum(SOUND)


func league_play_caitlin_models34_or5(values: PackedInt32Array) -> void:
	if values[0] == 0:
		kept["risen"] = true
		things[Part.SKY].play(1)
		things[Part.SKY].play(2)
		only(Part.STARS, [0, 1])
	else:
		kept["awake"] = true
		things[Part.DARK].play(1)


func league_call_caitlin_model1_event(_values: PackedInt32Array) -> void:
	await come_round(things[Part.DREAM], 4)
	only(Part.DREAM, [0, 1, 2, 3])


func league_play_caitlin_model0(_values: PackedInt32Array) -> void:
	only(Part.PILLARS, [0, 1], true)
	things[Part.PILLARS].play(2)


func league_drop_caitlin_actor(values: PackedInt32Array) -> void:
	_float_down(field.crowd.find(values[0]) as Gen5Actor, values[1] * SPEED_PART)


func _float_down(who: Gen5Actor, speed: float) -> void:
	var ground: float = where(body()).y
	var height: float = where(who).y
	who.hidden = false
	who.flies = true
	while height > ground:
		height -= speed
		set_height(who, height)
		await field.passed
	set_height(who, ground)
	who.flies = false
	only(Part.LANDING, range(things[Part.LANDING].motions.size()))
