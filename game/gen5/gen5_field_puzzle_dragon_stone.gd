class_name Gen5FieldPuzzleDragonStone
extends Gen5FieldPuzzle
## Where a dragon of legend wakes from its stone, in N's castle and at the top of the Dragonspiral Tower: the stone
## opens in a great light over the player, or flies from a hand and bursts.

const ARCHIVE: StringName = &"gimmick_dragonspiral_tower_9"
const LIGHT_STONE: Array[StringName] = [RomRegistry.BLACK, RomRegistry.WHITE2] ## The others have the dark one.
const OPENS: int = 0 ## The two things.
const THROWN: int = 1
const SOUNDS: Dictionary[int, StringName] = { ## By picture; one that is late waits for the next frame.
	0: &"SEQ_SE_FLD_165", 131: &"SEQ_SE_FLD_162", 108: &"SEQ_SE_FLD_163", 250: &"SEQ_SE_FLD_175",
}
const BLINDS: int = 101
const BLIND: int = 15
const PEAK: int = 5
const SOUND_THROWN: StringName = &"SEQ_SE_NAGERU"
const SOUND_BURST: StringName = &"SEQ_SE_BOWA2"


func enter() -> void:
	lay(ARCHIVE, int(field.data.id in LIGHT_STONE))
	for index: int in things.size():
		place(index, Vector3.ZERO, false)


func arc_effect_player(_values: PackedInt32Array) -> void:
	var stone: Gen5Thing = only(OPENS, range(things[OPENS].motions.size()))
	stone.at = where(body())
	var due: Array = SOUNDS.keys()
	while stone.going():
		var picture: int = int(stone.motions[0].at)
		var now: Array = due.filter(func(at: int) -> bool: return at <= picture)
		if not now.is_empty():
			due.erase(now[0])
			field.put({"kind": "stop_sounds"})
			field.sound(SOUNDS[now[0]])
		if picture == BLINDS:
			_blind()
		await field.passed


func _blind() -> void:
	field.fade_screens(Gen5FieldFade.MAIN_WHITE, 0, Gen5FieldFade.FULL, 0)
	while field.fading():
		await field.passed
	await field.go_on(BLIND)
	field.fade_screens(Gen5FieldFade.MAIN_WHITE, Gen5FieldFade.FULL, 0, 0)


func arc_effect_start(values: PackedInt32Array) -> void: ## From somebody's hand to a square, so many frames through the air.
	var who: Gen5Actor = field.crowd.find(values[0]) as Gen5Actor
	if who == null:
		return
	field.sound(SOUND_THROWN)
	await toss(only(THROWN, []), where(who), over(values[1], values[2], values[3]), values[4] * HALF, values[5])


func arc_effect_show(values: PackedInt32Array) -> void:
	field.sound(SOUND_BURST)
	only(THROWN, range(things[THROWN].motions.size())).at = over(values[0], values[1], values[2])


func arc_effect_wait_peak(_values: PackedInt32Array) -> void:
	while things[THROWN].motions[0].at < PEAK:
		await field.passed


func arc_effect_wait_end(_values: PackedInt32Array) -> void:
	await played(things[THROWN])


func plugin14_call_dt9_release_event(values: PackedInt32Array) -> void:
	await arc_effect_player(values)


func plugin14_call_dt9_throw_event(values: PackedInt32Array) -> void:
	await arc_effect_start(values)


func plugin14_play_dt9_thrown(values: PackedInt32Array) -> void:
	arc_effect_show(values)


func plugin14_call_dt9_wait_fifth_frame_event(values: PackedInt32Array) -> void:
	await arc_effect_wait_peak(values)


func plugin14_call_dt9_wait_thrown_done_event(values: PackedInt32Array) -> void:
	await arc_effect_wait_end(values)
