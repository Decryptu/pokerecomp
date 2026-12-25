class_name Gen4PlaceName
extends RefCounted

## The banner that drops from the top as the player walks into another place (`map_name_popup.c`,
## `draw_map_name.c`).

const LAYER: int = 3
const TILES := Vector2i(17, 5)
const HIDDEN: int = 38
const PACE: int = 4
const HELD: int = 60 ## Steps in full view.
const LOOKS: Dictionary = { ## The first tile of the picture, the text's row and its colours.
	&"platinum": [0, 16, Vector3i(3, 2, 0)], &"heartgold": [1, 8, Vector3i(1, 2, 0)],
}
const TEXT_ROOM: int = 132
const FRAME: Array = [[0, 2, 3], [7, 9, 8], [4, 5, 6]] ## Diamond's banner is a frame as wide as the name, from these tiles.

var _page: Gen4Page
var _window: Gen4Window
var _next: Dictionary = {}
var _held: int = 0
var _leaving: bool = false


func _init(page: Gen4Page) -> void:
	_page = page


func show(text: String, style: int) -> void: ## [param style] is the map header's `label_window`, 0 for a place that is not announced.
	if style <= 0 and Gen4Layout.family(_page.data.id) != &"diamond":
		return
	if _window != null:
		_leaving = true
		_next = {"text": text, "style": style}
		return
	_window = _page.top.window(LAYER, Rect2i(Vector2i.ZERO, Vector2i(Gen4Surface.SIZE.x / Nds2d.TILE, TILES.y)))
	_window.fill(0)
	_window.position.y = -HIDDEN
	_held = 0
	_leaving = false
	if style <= 0:
		_draw_frame(text)
	else:
		_draw_picture(text, style)


func _draw_picture(text: String, style: int) -> void:
	var look: Array = LOOKS[Gen4Layout.family(_page.data.id)]
	_window.palette.load(_page.files, &"area_win_gra", (style - 1) * 2 + 1)
	var picture: PackedByteArray = Nds2d.characters(_page.files.unpacked(&"area_win_gra", (style - 1) * 2))["pixels"]
	_window.put_image(Nds2d.tiles_to_image(picture.slice(int(look[0]) * Nds2d.TILE * Nds2d.TILE), TILES.x), Vector2i.ZERO)
	var colours: Vector3i = look[2]
	_window.colours(colours.x, colours.y, colours.z)
	var font: Gen4Font = Gen4Font.of(_page.data)
	_window.write(font, text, (TEXT_ROOM - font.text_width(text)) / 2 + 4, int(look[1]))


func _draw_frame(text: String) -> void:
	_window.palette.load(_page.files, &"dp_areawindow.NCLR", 0)
	var tiles: Image = Nds2d.tiles_to_image(Nds2d.characters(_page.files.unpacked(&"dp_areawindow.NCGR", 0))["pixels"], 10)
	var font: Gen4Font = Gen4Font.of(_page.data)
	var wide: int = font.text_width(text)
	var across: int = (wide + 8) / 8
	var left: int = (across * 8 - wide) / 2 + 4
	if left < 8:
		across += ((8 - left) * 2 + 7) / 8
	for row: int in FRAME.size():
		for column: int in across + 2:
			var tile: int = FRAME[row][0 if column == 0 else 2 if column == across + 1 else 1]
			_window.put_image(tiles.get_region(Rect2i(tile * 8, 0, 8, 8)), Vector2i(column, row) * 8)
	_window.colours(1, 2, 0)
	_window.write(font, text, (across * 8 + 8 - wide) / 2 + 4, 3)


func step() -> void:
	if _window == null:
		return
	if _leaving:
		_window.position.y = maxf(_window.position.y - PACE, -HIDDEN)
		if int(_window.position.y) == -HIDDEN:
			hide()
			if not _next.is_empty():
				var next: Dictionary = _next
				_next = {}
				show(next["text"], next["style"])
	elif _window.position.y < 0:
		_window.position.y = minf(_window.position.y + PACE, 0)
	else:
		_held += 1
		_leaving = _held >= HELD


func hide() -> void: ## At once, as when a script starts.
	if _window != null:
		_page.top.remove_child(_window)
		_window.free()
		_window = null
