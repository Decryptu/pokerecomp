class_name Gen4HeartGoldLegendPage
extends Gen4EndingPage

## Ho-Oh coming down on the Bell Tower and Lugia out of its waterfall (`ScriptCinematic_HoOh`, `ScriptCinematic_Lugia`),
## in the light of the place they come to.

enum { HO_OH, LUGIA }
enum Shot { MODELS, DISTANCE, ANGLES, HALF_VIEW, TARGET, CLIP }
const ARCHIVES: Array[StringName] = [&"a/2/4/3", &"a/2/4/4"]
const LUGIA_EDGES: Array[Vector3i] = [Vector3i.ZERO, Vector3i(9, 20, 30), NdsEdgeLines.DARK]
const FADE: int = 6
const LAST_FADE: int = 10
const SETTLES: int = 2 ## Steps from the last of a fade in to the first that is counted.
const MOVES: int = 4
const SETS: int = 5 ## Ho-Oh's first shot has a model and its movements for the day, the evening and the night,
const LAST_SETS: int = 4 ## and so has its second,
const LAST_FROM: int = 15 ## after them.
const COMES := {Shot.DISTANCE: 0x4B4152, Shot.ANGLES: Vector2i(0x0C80, 0xD8E0), Shot.HALF_VIEW: 0x881, Shot.TARGET: Vector3i(2467828, 2369583, -2477699), Shot.CLIP: Vector2(9, 1700)}
const LANDS := {Shot.DISTANCE: 0x1BA152, Shot.ANGLES: Vector2i(0xECA2, 0x8380), Shot.HALF_VIEW: 0x381, Shot.TARGET: Vector3i(-75767, -134660, 241555), Shot.CLIP: Vector2(150, 1700)}
const RISES := {Shot.DISTANCE: 0x153B51, Shot.ANGLES: Vector2i(0x0982, 0x1E20), Shot.HALF_VIEW: 0xA01, Shot.TARGET: Vector3i(19948, 525261, 176885), Shot.CLIP: Vector2(123, 1700)}
const COMES_SOUNDS: Dictionary[int, StringName] = {0: &"SEQ_SE_GS_SUZUNOONPA_APRI", 40: &"SEQ_SE_GS_HAKKOUTAI_SYUTUGEN", 78: &"SEQ_SE_GS_HAKKOUTAI_HIROGARI2", 98: &"SEQ_SE_GS_HAKKOUTAI_HIROGARI"}
const COMES_MUSIC: int = 78
const COMES_DARK: int = 129
const WINGS: StringName = &"SEQ_SE_GS_HOUOUHABATAKI_APRI"
const WINGS_EVERY: int = 64
const LANDS_WHITE: int = 190
const FALLS: StringName = &"SEQ_SE_GS_TAKI_RUGIADEMO"
const FALLS_STEPS: int = 10 ## Until they are as loud as they get,
const FALLS_LOUDER: int = 3 ## by so much a step.
const RISES_SOUND: int = 115
const RISES_CRY: int = 145
const RISES_DARK: int = 232
const TRAIL := Vector2i(5, 13) ## Sixteenths of the new picture and of the one before.

var _scene: int
var _part: int = 0 ## Of the day: day, evening or night.
var _light: Gen4MapViewLight
var _seconds: int
var _view: Gen4CutsceneView


func _init(game_data: GameData, game_state: Gen4State, scene: int, light: Gen4MapViewLight, seconds: int) -> void:
	super(game_data, game_state)
	_scene = scene
	_light = light
	_seconds = seconds
	_part = clampi(Gen4MapViewLight.part_of_day(seconds / 3600) - Gen4FieldClock.Part.DAY, 0, 2)
	_view = Gen4CutsceneView.over(top, 0)
	_view.outline(NdsEdgeLines.BLACK_FIRST if scene == HO_OH else LUGIA_EDGES)


func _show(shot: Dictionary, models: Array[int], moves: int = MOVES) -> void:
	_view.clear()
	for index: int in models.size():
		var movements: Array[int] = []
		movements.assign(range(models[index] + 1, models[index] + 1 + (moves if index == 0 else 1)))
		_view.act(files, ARCHIVES[_scene], models[index], movements, Vector3.ZERO, index > 0)
	_view.aim(shot[Shot.TARGET], shot[Shot.DISTANCE], shot[Shot.ANGLES], shot[Shot.HALF_VIEW], shot[Shot.CLIP])
	_view.light_as(_light, _seconds)


func _play() -> void:
	if _scene == LUGIA:
		await _lugia()
	else:
		await _ho_oh()
	finish()


func _ho_oh() -> void:
	_show(COMES, [_part * SETS])
	fade(WHITE, 0, FADE)
	await _run(_comes)
	_show(LANDS, [LAST_FROM + _part * LAST_SETS], LAST_SETS - 1)
	fade(DARK, 0, FADE)
	await _run(_lands)


func _lugia() -> void:
	_show(RISES, [0, SETS])
	fade(DARK, 0, FADE)
	await _run(_rises)
	sounds.append({"kind": "stop_sound", "id": FALLS})


func _run(each: Callable) -> void: ## [param each] is told every step after the fade in, until the models are still.
	await lit()
	await wait(SETTLES)
	var time: int = 0
	while _moving() or fading():
		each.call(time)
		time += 1
		await stepped


func _moving() -> bool:
	return _view.actors.any(func(actor: Gen4CutsceneView.Actor) -> bool: return actor.most())


func _comes(time: int) -> void:
	if time == COMES_MUSIC:
		music(&"SEQ_GS_E_HOUOU")
	if COMES_SOUNDS.has(time):
		sound(COMES_SOUNDS[time])
	if time == COMES_DARK:
		fade(0, DARK, FADE)


func _lands(time: int) -> void:
	if time % WINGS_EVERY == 0:
		sound(WINGS)
	if time == LANDS_WHITE:
		fade(0, WHITE, LAST_FADE)


func _rises(time: int) -> void:
	match time:
		0:
			sounds.append({"kind": "sound", "id": FALLS, "volume": 0})
		RISES_SOUND:
			sound(&"SEQ_SE_GS_RUGIA_TAKISHUTUGEN")
		RISES_CRY:
			sounds.append({"kind": "cry", "species": 249})
			_view.trail(TRAIL)
		RISES_DARK:
			fade(0, DARK, FADE)
	if time > 0 and time <= FALLS_STEPS:
		sounds.append({"kind": "adjust_sound", "id": FALLS, "volume": time * FALLS_LOUDER})


func _step_scene() -> void:
	_view.step()
	for actor: Gen4CutsceneView.Actor in _view.actors:
		for film: Gen4CutsceneView.Film in actor.films:
			film.frame = minf(film.frame + 1.0, film.frames - 1)
