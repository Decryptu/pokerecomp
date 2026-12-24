class_name Gen3SceneBox
extends RefCounted # A message window off the field: its frame drawn once, with a [Gen3Printer] inside.

const FRLG_ROWS: Array = [[5, 6, 8, 9, 0], [10, 11, 12, 13, 0], [10, 11, 12, 13, 0x800], [5, 6, 8, 9, 0x800]] # `WindowFunc_DrawDialogueFrame`'s sides.
const STRIDE: int = 32

var printer: Gen3Printer
var visible: bool = true
var _frame: Image
var _at := Vector2i.ZERO
var _scene_ref: WeakRef
var _scene: Gen3Scene:
	get: return _scene_ref.get_ref()


static func dialogue(scene: Gen3Scene, options: Dictionary = {}) -> Gen3SceneBox: # The field's own message box. Options: `window` in cells, `tiles` and `palette` for another frame, `colors` for the text, shadow and paper, and `font`.
	var box := Gen3SceneBox.new()
	var config: Dictionary = scene.data.world_text_box()
	var look: Dictionary = Gen3FieldMessage.ENGINES[scene.engine]
	var window: Rect2i = options.get("window", look["window"])
	var colors: PackedInt32Array = Gen3Canvas.colors(options.get("palette", config.get("frame_palette", PackedByteArray())))
	colors.resize(16)
	box._frame = frame_picture(scene.engine, options.get("tiles", config.get("frame", PackedByteArray())), window, colors)
	var ink: Array = options.get("colors", [look["colors"][0], look["colors"][2], look["colors"][1]])
	box._setup(scene, window, colors, ink, {"line": look["line"], "top": Vector2i(0, look["top"]), "font": options.get("font", scene.font), "arrow": Gen3Printer.arrow_frames(scene.data, scene.engine, colors)})
	return box


static func frame_picture(engine: StringName, tiles: PackedByteArray, window: Rect2i, colors: PackedInt32Array) -> Image: # A screen with the dialogue frame around [param window].
	var words := PackedByteArray()
	words.resize(STRIDE * 20 * 2)
	match engine:
		&"ruby": _ruby_frame(words, window)
		&"firered": _firered_frame(words, window)
		_: _emerald_frame(words, window)
	return Gen3Canvas.tilemap(tiles, words, colors, Vector2i(30, 20), {"stride": STRIDE})


static func plain(scene: Gen3Scene, window: Rect2i, colors: PackedInt32Array, ink: Array, options: Dictionary = {}) -> Gen3SceneBox: # A printer with no frame of its own, or `frame`, a whole picture under it.
	var box := Gen3SceneBox.new()
	box._setup(scene, window, colors, ink, options)
	box._frame = options.get("frame")
	return box


func _setup(scene: Gen3Scene, window: Rect2i, colors: PackedInt32Array, ink: Array, options: Dictionary) -> void:
	_scene_ref = weakref(scene)
	_at = window.position * 8
	printer = Gen3Printer.new(options.get("font", scene.font), window.size * 8, colors, ink, options)


func start(text: Variant, speed: int) -> void:
	visible = true
	printer.start(text, speed)


func done() -> bool:
	return printer.done()


func frame(held: bool, pressed: bool) -> void:
	if printer.frame(held, pressed):
		_scene.sound("select")


func draw(canvas: Gen3Canvas) -> void:
	if not visible:
		return
	if _frame != null:
		canvas.draw(_frame, Vector2i.ZERO)
	canvas.draw(printer.image, _at)


static func _put(words: PackedByteArray, x: int, y: int, entry: int) -> void:
	if x >= 0 and x < STRIDE and y >= 0 and y < 20:
		words.encode_u16((y * STRIDE + x) * 2, entry)


static func _emerald_frame(words: PackedByteArray, window: Rect2i) -> void: # `DrawDialogueFrame`.
	var end: int = window.end.x
	for flip: int in [0, 0x800]:
		var y: int = window.position.y - 1 if flip == 0 else window.end.y
		for x: int in range(window.position.x, end - 1):
			_put(words, x, y, 4 | flip)
		for side: Array in [[window.position.x - 2, 1], [window.position.x - 1, 3], [end - 1, 5], [end, 6]]:
			_put(words, side[0], y, int(side[1]) | flip)
	for y: int in range(window.position.y, window.end.y):
		_put(words, window.position.x - 2, y, 7)
		_put(words, end, y, 10)
		for x: int in range(window.position.x - 1, end):
			_put(words, x, y, 9)


static func _firered_frame(words: PackedByteArray, window: Rect2i) -> void:
	var left: int = window.position.x
	var end: int = window.end.x
	for flip: int in [0, 0x800]:
		var y: int = window.position.y - 1 if flip == 0 else window.end.y
		for x: int in range(left, end):
			_put(words, x, y, 2 | flip)
		for side: Array in [[left - 2, 0], [left - 1, 1], [end, 3], [end + 1, 4]]:
			_put(words, side[0], y, int(side[1]) | flip)
	for row: int in window.size.y:
		var sides: Array = FRLG_ROWS[mini(row, 3)]
		for x: int in 4:
			_put(words, [left - 2, left - 1, end, end + 1][x], window.position.y + row, int(sides[x]) | int(sides[4]))


static func _ruby_frame(words: PackedByteArray, window: Rect2i) -> void: # `Menu_DisplayDialogueFrame`, which always takes the bottom six rows.
	var width: int = window.size.x
	for y: int in window.size.y + 2:
		for x: int in width + 4:
			var row: int = y - 1 if y >= 4 else mini(y, 2)
			var column: int = x - width + 2 if x >= width + 2 else mini(x, 3)
			_put(words, x, window.position.y - 1 + y, Gen3FieldMessage.RUBY_FRAME[row][column])
