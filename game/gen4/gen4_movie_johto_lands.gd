class_name Gen4MovieJohtoLands
extends Gen4MovieJohtoScene

## The first half of the third scene of HeartGold's and SoulSilver's movie (`intro_movie_scene_3.c`): three towns seen
## from the air. What is drawn on a step is seen on the next, so that a wipe opens on a last sight of the town before.

const TOWNS: Array[int] = [103, 100, 97]
const FILMS: Array[Array] = [[104, 105], [101, 102], [98, 99]] ## Of the joints and of the textures.
const ANGLE: int = 0xD602
const DISTANCE: int = 0x19AEC1
const HALF_VIEW: int = 0x981
const CLIP := Vector2(150, 900)
const LIGHTS: int = 5
const TARGET := Vector3i(0, 0, 96 << FX)
const WAYS: Array[Vector3] = [Vector3(-1922, -3548, -296), Vector3(-1914, -3548, -296), Vector3(-1914, -3548, -296)] ## The first light's: the third shines from the front.
const FRONT := Vector3(0, 0, 4096)
const COLOURS: Array[Array] = [[Vector3(22, 22, 20), Vector3(0, 4, 9)], [Vector3(11, 11, 16), Vector3(18, 10, 0)], [Vector3(19, 16, 12), Vector3(16, 6, 0)]]
const MATERIALS: Array[Array] = [ ## As in [Gen4MovieLand].
	[Vector3i(15, 15, 15), Vector3i(9, 11, 11), Vector3i(16, 16, 16), Vector3i(14, 14, 14)],
	[Vector3i(14, 14, 16), Vector3i(10, 10, 10), Vector3i(14, 14, 16), Vector3i(8, 8, 11)],
	[Vector3i(15, 15, 15), Vector3i(11, 12, 12), Vector3i(17, 17, 17), Vector3i(8, 8, 7)],
]
const NONE: int = -1

var _view: Gen4MovieLand
var _town: int = 0 ## The one drawn from now on,
var _drawn: int = NONE ## the one drawn on the last step,
var _lit: int = NONE ## and the one in whose light they all are.


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[0, _load], [1, _show.bind(0, Sweep.FROM_WHITE)]]
	for town: Array in [[41, 1], [47, 2]]:
		_acts.append_array([[town[0], _sweep.bind(top, Sweep.TO_BLACK)], [SWEEP, _show.bind(town[1], Sweep.FROM_BLACK)]])
	_acts.append_array([[99, _sweep.bind(top, Sweep.TO_BLACK)], [SWEEP, _nothing]])


func _load() -> void:
	_open(false, Gen4Page.WHITE)
	bottom.brightness = Gen4Page.DARK
	_view = Gen4MovieLand.on_background(top, 0)
	_view.aim(TARGET, DISTANCE, Vector2i(ANGLE, 0), HALF_VIEW, CLIP)
	_view.light_by(LIGHTS)
	for town: int in TOWNS.size():
		var films: Array[int] = []
		films.assign(FILMS[town])
		var actor: Gen4CutsceneView.Actor = _view.act(page.files, ARCHIVE, TOWNS[town], films, Vector3.ZERO, true)
		actor.shown = false


func _show(town: int, kind: Sweep) -> void:
	_town = town
	_sweep(top, kind)


func _move() -> void: ## `IntroMovie_Scene3_Animate3DMap`
	super()
	if _view == null:
		return
	_view.step()
	if _lit != _drawn:
		_light(_drawn)
	for town: int in TOWNS.size():
		_view.actors[town].shown = town == _town
	for film: Gen4CutsceneView.Film in _view.actors[_town].films:
		film.frame = minf(film.frame + 1.0, film.frames - 1)
	_sort()
	_drawn = _town


func _sort() -> void: ## Each step: a light and a shadow that end a line apart change places as the town goes by.
	var actor: Gen4CutsceneView.Actor = _view.actors[_town]
	actor.body.sort_blended(_view.camera.transform, int(actor.films[0].frame))


func _light(town: int) -> void:
	_lit = town
	var material: Array[Vector3i] = []
	material.assign(MATERIALS[town])
	_view.shine([WAYS[town], Vector3.ZERO, FRONT, FRONT], [COLOURS[town][0], Vector3.ZERO, COLOURS[town][1], Vector3.ZERO], material)
