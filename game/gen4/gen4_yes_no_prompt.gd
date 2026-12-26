class_name Gen4YesNoPrompt
extends RefCounted

## HeartGold's YES and NO buttons (`yes_no_prompt.c`), for the pen and the pad alike.

enum { NO, YES }
const ARCHIVE: StringName = &"touch_subwindow"
const SIZES: Array[Vector2i] = [Vector2i(6, 4), Vector2i(16, 6)] ## In tiles, the small ones and the wide.
const MAPS: Array[int] = [2, 6] ## The first of four: each button plain and lit.
const ANSWERED: int = 8 ## Steps for which the chosen one blinks.
const BLINK: int = 2
const CHOSEN: StringName = &"SEQ_SE_DP_BUTTON9"
const MOVED: StringName = &"SEQ_SE_DP_SELECT"

var heard: StringName = &"" ## What the last [method step] sounded like.
var _files: Gen4Files
var _layer: Gen4Layer
var _corner: Vector2i
var _first_tile: int
var _row: int
var _wide: int
var _at: int = 0 ## 0 is YES.
var _chosen: int = -1
var _step: int = 0


func _init(surface: Gen4Surface, data: GameData, number: int, corner: Vector2i, first_tile: int, row: int, wide: bool = false, on_no: bool = false) -> void: ## [param corner] in tiles; two palettes from [param row] on.
	_files = data.gen4_files()
	_layer = surface.layer(number)
	_corner = corner
	_first_tile = first_tile
	_row = row
	_wide = int(wide)
	_at = int(on_no)
	_layer.load_tiles(_files, ARCHIVE, 1, first_tile)
	surface.colours.load(_files, ARCHIVE, 0, row, 2)
	_light()


func step(pad: Gen4Pad) -> int: ## [constant YES] or [constant NO] once the choice has blinked, or [constant Gen4List.NOTHING].
	heard = &""
	if _chosen < 0:
		_listen(pad)
		return Gen4List.NOTHING
	if _step == ANSWERED:
		return YES if _chosen == 0 else NO
	_draw(_chosen, _step / BLINK % 2 == 0)
	_step += 1
	return Gen4List.NOTHING


func _listen(pad: Gen4Pad) -> void:
	for button: int in 2:
		if pad.touched_in(Rect2i(_place(button) * Nds2d.TILE, SIZES[_wide] * Nds2d.TILE)):
			_choose(button)
			return
	if pad.hit(PokeButton.A):
		_choose(_at)
	elif pad.hit(PokeButton.B):
		_choose(1)
	elif pad.hit(PokeButton.UP) or pad.hit(PokeButton.DOWN):
		_at = 1 - _at
		heard = MOVED
		_light()


func _choose(button: int) -> void:
	_chosen = button
	heard = CHOSEN
	_draw(button, true)
	_draw(1 - button, false)


func close() -> void:
	for button: int in 2:
		_layer.fill(Rect2i(_place(button), SIZES[_wide]), 0)


func _light() -> void:
	_draw(_at, true)
	_draw(1 - _at, false)


func _place(button: int) -> Vector2i:
	return _corner + Vector2i(0, button * SIZES[_wide].y)


func _draw(button: int, lit: bool) -> void:
	var map: PackedInt32Array = Nds2d.screen(_files.unpacked(ARCHIVE, MAPS[_wide] + button * 2 + int(lit)))["entries"]
	var at: Vector2i = _place(button)
	for index: int in map.size():
		_layer.put_entry(at.x + index % SIZES[_wide].x, at.y + index / SIZES[_wide].x, (map[index] & 0xFFF) + _first_tile | _row + button << 12)
