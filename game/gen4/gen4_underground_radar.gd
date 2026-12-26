class_name Gen4UndergroundRadar
extends RefCounted
## What a touch of the Underground's floor finds (`TouchRadar_Task`): a ring of light goes out from the pen, and what
## lies near the square under it sparkles for as long.

const ARCHIVE: StringName = &"ug_trap"
const TILES: int = 17
const CELLS: int = 16
const SEQUENCES: int = 15
const COLOURS: int = 18
const FRAMES: int = 20
const TENTHS: float = 10.0
const WHOLE: float = 16.0
const MIDDLE := Vector2(128.0, 96.0)
const TURN: float = TAU / 4096.0

enum Light { RING, TRAP, THING }

var _shows: Gen4FieldShows
var _screen: Gen4Surface
var _camera: Gen4MapViewCamera


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_screen = shows.page.top
	_camera = shows.page.view.camera


## `ov5_GetPositionFromTouchCoordinates`: the square under a pixel. Its angles go evenly over the screen, which is a
## little off towards the edges.
func square(pixel: Vector2i) -> Vector2i:
	var down: float = _coarse(_camera.half_view * (MIDDLE.y - pixel.y) / MIDDLE.y)
	var across: float = _coarse(atan(tan(_camera.half_view) * MIDDLE.x / MIDDLE.y) * (MIDDLE.x - pixel.x) / MIDDLE.x)
	var ray: Vector3 = Basis(Vector3.RIGHT, _coarse(_camera.angles.x)) * Basis(Vector3.UP, across) * Basis(Vector3.RIGHT, down) * Vector3.FORWARD
	var from: Vector3 = _camera.away()
	var at: Vector3 = (_camera.target + from - ray * from.y / ray.y) / Gen4MapView.TILE
	return Vector2i(floori(at.x), floori(at.z))


static func _coarse(angle: float) -> float: ## `FX_SinIdx`: a step is about a pixel here, and always down the screen.
	return floorf(angle / TURN + 0.001) * TURN


func pixel(of_square: Vector2i) -> Vector2: ## `NNS_G3dWorldPosToScrPos`, of its middle.
	var seen: Vector3 = _camera.transform.affine_inverse() * (Vector3(of_square.x + 0.5, 0.0, of_square.y + 0.5) * Gen4MapView.TILE)
	var nearer: float = MIDDLE.y / (-seen.z * tan(_camera.half_view))
	return (MIDDLE + Vector2(seen.x, -seen.y) * nearer).floor()


func ring(at: Vector2i, near: Dictionary) -> void:
	_shows.page.sound(&"SEQ_SE_PL_UG_006")
	_screen.sprite_colours.load(_shows.page.files, ARCHIVE, COLOURS)
	var cells: Gen4Cells = Gen4Cells.open(_shows.page.files, ARCHIVE, TILES, CELLS, SEQUENCES)
	var lights: Array[Gen4Sprite] = [_light(cells, Light.RING, at)]
	for trap: Vector2i in near.traps:
		lights.append(_light(cells, Light.TRAP, pixel(trap)))
	for thing: Vector2i in near.things:
		lights.append(_light(cells, Light.THING, pixel(thing)))
	lights[0].speed = 0.0
	for frame: int in FRAMES + 1:
		lights[0].scale = Vector2.ONE * frame / TENTHS
		for light: Gen4Sprite in lights:
			light.modulate.a = (WHOLE - frame / 2) / WHOLE
		await _shows.ticked
	for light: Gen4Sprite in lights:
		light.free()


func _light(cells: Gen4Cells, look: Light, at: Vector2) -> Gen4Sprite: ## Added to what is behind it.
	var out: Gen4Sprite = _screen.sprite(cells, look, at)
	var added: ShaderMaterial = (out.material as ShaderMaterial).duplicate()
	added.shader = Shader.new()
	added.shader.code = Gen4Palette.INDEXED.replace("unshaded", "unshaded, blend_add")
	out.material = added
	out.speed = Gen4Sprite.SPEED
	return out
