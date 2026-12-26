class_name Gen4TitleEntrance
extends RefCounted

## What Platinum shows between its movie and its title (`TitleScreen_ShowIntro`): Giratina's face comes out of a portal,
## which draws the camera in, then Giratina itself out of the dark.

const PORTAL: Array[int] = [16, 17, 18] ## Members of the title's archive: a model, then what moves it.
const FACE: Array[int] = [19, 20, 21]
const DISTANCE: int = 160 << 12
const HALF_VIEW: int = 4004
const CLIP := Vector2(Gen4TitleView.NEAREST, Gen4TitleView.FARTHEST)
const FROM: int = 153600 ## How much nearer the camera and what it looks at begin,
const COMES: int = 2560 ## and what they lose a step,
const COMES_FOR: int = 60 ## for so many.
const FACE_COUNT: int = 75
const RISE_COUNT: int = 250 ## From here on the camera goes round to look straight down,
const PITCH := Vector2i(58243, 49169)
const RISES: int = 302
const NARROWS := Vector3i(30720, 640, 4096) ## then its view narrows: by how much at first, how much less each time, and the least, in 256ths.
const FLASH: int = 10 ## Steps.
const GONE_COUNT: int = 367
const GIRATINA_COUNT: int = 418
const RISING_COUNT: int = 428
const LAST_COUNT: int = 579
const CAMERA := Vector3(0, 192, 600) ## Where the title's own stands at first,
const NEARS_FOR: int = 60 ## and for how many steps it comes nearer.

var _page: Gen4TitlePlatinum
var _view: Gen4CutsceneView
var _portal: Gen4CutsceneView.Actor
var _face: Gen4CutsceneView.Actor
var _acts: Array[Array] = []
var _count: int = 0
var _ahead: int = FROM
var _pitch: int = PITCH.x
var _half_view: int = HALF_VIEW
var _narrows: int = NARROWS.x
var _flash := Vector2i.ZERO ## Its first step, and which way it goes.
var _stand: Vector3 ## Where the title's own camera comes to,
var _target: Vector3 ## and what it looks at.


func _init(page: Gen4TitlePlatinum, stand: Vector3, target: Vector3, ways: Array[Vector3]) -> void:
	_page = page
	_stand = stand
	_target = target
	_view = Gen4CutsceneView.over(page.bottom, 1)
	_portal = _act(PORTAL)
	_face = _act(FACE)
	_view.light(ways)
	for layer: Gen4Layer in _layers():
		layer.visible = false
	page.view.visible = false
	page.view.look(CAMERA, target)
	var both: Array[Gen4Surface] = [page.top, page.bottom]
	_acts = [[0, _wipe.bind(false, 15, 3, false, both)], [314, _flare.bind(1)], [324, _flare.bind(-1)], [334, _flare.bind(1)], [344, _flare.bind(-1)],
		[356, _wipe.bind(true, 5, 2, true, both)], [GONE_COUNT, _leave_portal], [416, _darken],
		[RISING_COUNT, _rise], [RISING_COUNT + NEARS_FOR, _show_all]]


func _layers() -> Array[Gen4Layer]:
	return [_page.top.layer(1), _page.top.layer(2), _page.top.layer(3), _page.bottom.layer(1), _page.bottom.layer(3)]


func _act(members: Array[int]) -> Gen4CutsceneView.Actor:
	return _view.act(_page.files, Gen4TitlePage.ARCHIVE, members[0], members.slice(1))


func step() -> bool: ## Whether it is over.
	if _view != null:
		_view.aim(Vector3i(0, 0, _ahead), DISTANCE, Vector2i(_pitch, 0), _half_view, CLIP)
		_view.step()
		_move()
	if not _acts.is_empty() and int(_acts[0][0]) == _count:
		(_acts.pop_front()[1] as Callable).call()
	_shine()
	if _count >= GONE_COUNT:
		_approach()
	_count += 1
	return _count > LAST_COUNT


func _move() -> void: ## `TitleScreen_UpdateIntroCamera` and `TitleScreen_RenderIntroGraphics`
	if _count < COMES_FOR:
		_ahead -= COMES
	var rises: int = PITCH.x - maxi(_count - RISE_COUNT, 0) * RISES
	_pitch = maxi(rises, PITCH.y)
	if rises - RISES < PITCH.y:
		_half_view -= _narrows >> 8
		_narrows = maxi(_narrows - NARROWS.y, NARROWS.z)
	for film: Gen4CutsceneView.Film in _portal.films:
		film.turn(1.0)
	if _count >= FACE_COUNT:
		for film: Gen4CutsceneView.Film in _face.films:
			film.forward(1.0)
		_face.shown = _face.films.any(func(film: Gen4CutsceneView.Film) -> bool: return film.frame < film.frames)


func _flare(way: int) -> void:
	_flash = Vector2i(_count, way)


func _shine() -> void: ## `BrightnessController_StepTransition`
	var since: int = _count - _flash.x
	if _flash.y == 0 or since > FLASH:
		return
	var bright: int = Gen4Page.WHITE * since / FLASH
	bright = bright if _flash.y > 0 else Gen4Page.WHITE - bright
	_page.top.brightness = bright
	_view.brightness = bright


func _wipe(out: bool, steps: int, every: int, white: bool, screens: Array[Gen4Surface]) -> void:
	_page.ask(_page.wipe.bind(out, 0, steps, every, white, Callable(), screens))


func drop_portal() -> void:
	if _view != null:
		_view.queue_free()
		_view = null


func _leave_portal() -> void:
	drop_portal()
	_wipe(false, 16, 3, true, [_page.bottom])


func _darken() -> void: ## `SetScreenColorBrightness`, on the step the fade before it ends.
	_page.ask(_page.bottom.set.bind(&"brightness", Gen4Page.DARK))


func _rise() -> void:
	_page.bottom.layer(3).visible = true
	_wipe(false, 48, 1, false, [_page.bottom])


func _show_all() -> void:
	settle()
	_wipe(false, 16, 3, true, [_page.top])


func _approach() -> void: ## Giratina already moves where nothing is seen of it.
	var near: float = clampf(float(_count - RISING_COUNT) / NEARS_FOR, 0.0, 1.0)
	_page.view.look(CAMERA.lerp(_stand, near), _target)
	_page.view.step()
	_page.view.visible = _count >= GIRATINA_COUNT


func settle() -> void: ## All there is of the title's backgrounds shows.
	for layer: Gen4Layer in _layers():
		layer.visible = true
