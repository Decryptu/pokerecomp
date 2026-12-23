class_name Gen3SceneMenu
extends RefCounted # A window of choices off the field: `Menu_ProcessInput` and its `NoWrap` form over one drawn list.

const NOTHING: int = -2
const CANCEL: int = -1
const ARROW: int = 0xEF
const OUTLINE: int = 0x2D9F # Ruby's `MenuCursor_Create814A5C0`.
const ENGINES: Dictionary = {
	&"ruby": {"ink": [1, 8, 15], "text": 0, "top": 0, "row": 16},
	&"firered": {"ink": [2, 3, 1], "text": 8, "top": 1, "row": 16},
	&"emerald": {"ink": [2, 3, 1], "text": 8, "top": 1, "row": 16},
}

var cursor: int = 0
var window: Rect2i
var _scene_ref: WeakRef
var _scene: Gen3Scene:
	get: return _scene_ref.get_ref()
var _count: int
var _layout: Dictionary
var _wrap: bool
var _image: Image


func _init(scene: Gen3Scene, area: Rect2i, items: Array, options: Dictionary = {}) -> void: # [param area] is the window's inside, in cells. Options: `wrap`, `cursor`, `frame`, `row`, `top` and Ruby's outline `width` in cells.
	_scene_ref = weakref(scene)
	window = area
	_count = items.size()
	_wrap = bool(options.get("wrap", false))
	_layout = ENGINES[scene.engine].merged({"width": area.size.x}).merged(options, true)
	cursor = clampi(int(options.get("cursor", 0)), 0, _count - 1)
	var colors: PackedInt32Array = scene.colors_of("text_palette", scene.ui)
	var canvas := Gen3Canvas.new(0, (area.size + Vector2i(2, 2)) * 8)
	canvas.frame(scene.window_frame(int(options.get("frame", -1))), Rect2i(Vector2i.ONE, area.size), colors[_layout["ink"][2]])
	for index: int in _count:
		scene.write(canvas.image, _place(index) + Vector2i(_layout["text"], 0), items[index], colors, _layout["ink"])
	_image = canvas.image


static func yes_no(scene: Gen3Scene, at: Vector2i, options: Dictionary = {}) -> Gen3SceneMenu: # `CreateYesNoMenu`; [param at] is the window's first inside cell.
	var frlg: bool = scene.engine == &"firered"
	var area := Rect2i(at, Vector2i(6 if frlg else 5, 4))
	return Gen3SceneMenu.new(scene, area, ["YES", "NO"], {"top": 2, "row": 14}.merged(options, true) if frlg else options)


func _place(index: int) -> Vector2i:
	return Vector2i(8, 8 + int(_layout["top"]) + index * int(_layout["row"]))


func step() -> int:
	if _scene.hit(PokeButton.A):
		_scene.sound("select")
		return cursor
	if _scene.hit(PokeButton.B):
		return CANCEL
	var by: int = -1 if _scene.hit(PokeButton.UP) else 1 if _scene.hit(PokeButton.DOWN) else 0
	if by != 0:
		var to: int = posmod(cursor + by, _count) if _wrap else clampi(cursor + by, 0, _count - 1)
		if to != cursor or _wrap:
			_scene.sound("select")
		cursor = to
	return NOTHING


func draw(canvas: Gen3Canvas) -> void:
	var corner: Vector2i = (window.position - Vector2i.ONE) * 8
	canvas.draw(_image, corner)
	var at: Vector2i = corner + _place(cursor)
	if _scene.engine == &"ruby":
		canvas.draw(outline(_scene, int(_layout["width"]) * 8), at - Vector2i(1, 0))
	else:
		_scene.write(canvas.image, at, PackedByteArray([ARROW]), _scene.colors_of("text_palette", _scene.ui), _layout["ink"])


static func outline(scene: Gen3Scene, width: int) -> Image: # Ruby's cursor, a red box whose corners are missing.
	return scene.cached(["outline", width], func() -> Image:
		var canvas := Gen3Canvas.new(0, Vector2i(width + 2, 16))
		var color: int = Gen3FieldVram.rgba(OUTLINE)
		for edge: Rect2i in [Rect2i(1, 0, width, 1), Rect2i(1, 15, width, 1), Rect2i(0, 1, 1, 14), Rect2i(width + 1, 1, 1, 14)]:
			canvas.fill(edge, color)
		return canvas.image)
