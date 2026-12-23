class_name Gen3EvolutionSwirl
extends RefCounted # `StartBgAnimation`: two rings of tiles circling over each other while one palette runs through its steps. FireRed and Emerald.

const START_DELAY: int = 20
const STAGES: int = 4
const SHEET: int = 16 # Tiles a row.
const CELLS := Vector2i(32, 23)
const FLIPS: Array[int] = [0, Gen3Canvas.HFLIP, Gen3Canvas.VFLIP, Gen3Canvas.HFLIP | Gen3Canvas.VFLIP]

var running: bool = false
var loaded: bool = false # A step puts its palette over whatever fade the last one was under.
var _scene_ref: WeakRef
var _scene: Gen3Scene:
	get: return _scene_ref.get_ref()
var _assets: Gen3Assets
var _angle: int = 0
var _wait: int = 0
var _timer: int = 0
var _stage: int = 0
var _cycles: int = 0
var _index: int = 0
var _palette: int = -1
var _drawn: int = -2
var _layers: Array[Image] = []


func _init(scene: Gen3Scene, assets: Gen3Assets) -> void:
	_scene_ref = weakref(scene)
	_assets = assets


func start() -> void:
	running = true
	_palette = -1


func step() -> void:
	loaded = false
	if not running or _stage == STAGES:
		return
	_step_palette()
	_angle = (_angle + 5) & 255


func _control(column: int) -> int: # `sBgAnim_PaletteControl`: the first and last palette, the cycles and the frames each stays.
	return _assets.bytes("swirl_control")[_stage * 4 + column]


func _step_palette() -> void: # `Task_UpdateBgPalette`.
	_wait += 1
	if _wait <= START_DELAY:
		return
	_timer += 1
	if _timer <= _control(3) + 1:
		return
	if _index == _control(1):
		_cycles += 1
		_index = _control(0)
		if _cycles == _control(2):
			_cycles = 0
			_stage += 1
	else:
		_palette = _index
		_index += 1
		_timer = 0
		loaded = true


func draw(canvas: Gen3Canvas) -> void: # Halves of the inner ring lie over the outer one, by `BLDALPHA_BLEND(8, 8)`.
	if _drawn != _palette:
		_drawn = _palette
		_layers = [_layer("swirl_inner", false), _layer("swirl_outer", false), _layer("swirl_inner", true)]
	if _stage == STAGES:
		canvas.draw(_layers[0], Vector2i.ZERO)
		return
	for index: int in 3:
		var angle: int = _angle + (128 if index == 1 else 0)
		canvas.draw(_layers[index], -Vector2i(8 + Gen3Scene.cosine(angle, 4), 16 + Gen3Scene.sine(angle, 4)))


func _layer(map_name: String, half: bool) -> Image:
	var map: PackedByteArray = _assets.bytes(map_name)
	var sheets: Array = FLIPS.map(_sheet.bind(half))
	var out: Image = Image.create_empty(CELLS.x * 8, CELLS.y * 8, false, Image.FORMAT_RGBA8)
	for cell: int in CELLS.x * CELLS.y:
		var word: int = map.decode_u16(cell * 2)
		var tile: int = word & 0x3FF
		if tile == 0:
			continue
		var flip: int = FLIPS.find(word & 0xC00)
		var from := Vector2i(tile % SHEET, tile / SHEET)
		var size: Vector2i = sheets[flip].get_size() / 8
		if flip & 1:
			from.x = size.x - 1 - from.x
		if flip & 2:
			from.y = size.y - 1 - from.y
		out.blit_rect(sheets[flip], Rect2i(from * 8, Vector2i(8, 8)), Vector2i(cell % CELLS.x, cell / CELLS.x) * 8)
	return out


func _sheet(flip: int, half: bool) -> Image:
	return _scene.cached(["swirl", _palette, flip, half], func() -> Image:
		if flip == 0:
			return Gen3Canvas.tiles(_assets.bytes("swirl_tiles"), _colors(half), SHEET)
		var out: Image = _sheet(0, half).duplicate()
		if flip & Gen3Canvas.HFLIP:
			out.flip_x()
		if flip & Gen3Canvas.VFLIP:
			out.flip_y()
		return out)


func _colors(half: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("swirl_start" if _palette < 0 else "swirl_palette"), true)
	for index: int in 16:
		var color: int = colors[index if _palette < 0 else _assets.bytes("swirl_steps")[_palette * 16 + index]]
		out.append(color & 0x80FFFFFF if half else color)
	return out
