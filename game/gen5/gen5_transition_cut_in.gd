class_name Gen5TransitionCutIn
extends Gen5Transition

## The transitions that are a scene of their own (`encounter_event_encounter_cutin.c`): the two sides face to face, or the marks of a legendary Pokémon.

const QUICK: int = -1
const READING: int = 17 ## Frames in white, as long as the cartridge takes to read it all.

var _scene: Gen5CutIn


func _show() -> void:
	var cast := Gen5CutInCast.new(page.data, number, battle)
	keep(Gen5CutIn.dims(page.files, cast.number))
	await wait(2)
	await shade(Gen5FieldFade.MAIN_WHITE, 0, Gen5FieldFade.FULL, QUICK)
	_scene = Gen5CutIn.new(page, still, cast.number, true, cast.dress)
	await wait(READING)
	await shade(Gen5FieldFade.MAIN_WHITE, Gen5FieldFade.FULL, 0, QUICK)
	while not _scene.done:
		_scene.step()
		await ticked
	await end(QUICK)


func finish() -> void:
	super()
	if _scene != null:
		_scene.close()
