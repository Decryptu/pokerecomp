class_name Gen4TouchYesNo
extends RefCounted

## `yes_no_touch_menu.c`: two large buttons on the bottom screen that only the pen presses.

enum { NO, YES }
const ARCHIVE: StringName = &"touch_subwindow"
const BUTTON := Vector2i(6, 4) ## Tiles.
const APART: Dictionary = {&"diamond": 4} ## Rows from the first button to the second.
const APART_ELSEWHERE: int = 5
const FIRST_MAP: int = 2 ## Yes then no for each of the four pictures of a press.
const ANSWERED: int = 7 ## Steps into a press, two to a picture.

var pressed: bool = false ## The pen came down on a button on this step, which is heard.
var _files: Gen4Files
var _apart: int
var _layer: Gen4Layer
var _corner: Vector2i
var _first_tile: int
var _row: int
var _chosen: int = -1
var _step: int = 0


func _init(surface: Gen4Surface, data: GameData, number: int, corner: Vector2i, first_tile: int, row: int) -> void: ## [param corner] in tiles; two palettes from [param row] on.
	_files = data.gen4_files()
	_apart = APART.get(Gen4Layout.family(data.id), APART_ELSEWHERE)
	_layer = surface.layer(number)
	_corner = corner
	_first_tile = first_tile
	_row = row
	_layer.load_tiles(_files, ARCHIVE, 1, first_tile)
	surface.colours.load(_files, ARCHIVE, 0, row, 2)
	for button: int in 2:
		_draw(button, 0)


func step(pad: Gen4Pad) -> int: ## [constant YES] or [constant NO] once the press has been shown, or [constant Gen4List.NOTHING].
	pressed = false
	if _chosen < 0:
		for button: int in 2:
			if pad.touched_in(Rect2i(_at(button) * Nds2d.TILE, BUTTON * Nds2d.TILE)):
				_chosen = button
				pressed = true
	if _chosen < 0:
		return Gen4List.NOTHING
	_draw(_chosen, maxi(ceili(_step / 2.0) - 1, 0))
	_step += 1
	return Gen4List.NOTHING if _step <= ANSWERED else YES if _chosen == 0 else NO


func _at(button: int) -> Vector2i:
	return _corner + Vector2i(0, button * _apart)


func _draw(button: int, picture: int) -> void:
	var map: PackedInt32Array = Nds2d.screen(_files.unpacked(ARCHIVE, FIRST_MAP + picture * 2 + button))["entries"]
	for index: int in map.size():
		_layer.put_entry(_at(button).x + index % BUTTON.x, _at(button).y + index / BUTTON.x, (map[index] & 0xFFF) + _first_tile | _row + button << 12)
