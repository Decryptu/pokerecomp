class_name Gen4HeartGoldTouchList
extends RefCounted

## `touchscreen_list_menu.c`: buttons under one another, for the pen and the pad.

const ARCHIVE: StringName = &"sbox_gra"
const FONT: int = 4
const FIRST_TILE: int = 1
const APART: int = 3 ## Rows from one button to the next.
enum Frame { TOP, SIDES = 3, BETWEEN = 6, BOTTOM = 9 }
const LIT: int = 12 ## Tiles on to the frame of the button the cursor is on.
const BELOW_LIT: int = 18 ## And to what is between it and the one before it.
const PLAIN_INK := Vector3i(1, 2, 3)
const LIT_INK := Vector3i(4, 5, 6)
const PRESS_STEPS: int = 8
const SOUND: StringName = &"SEQ_SE_DP_SELECT"

var at: int = 0
var heard: StringName = SOUND ## What the last [method step] sounded like; opening does as well.
var _data: GameData
var _layer: Gen4Layer
var _corner: Vector2i
var _row: int
var _texts: PackedStringArray
var _wide: int = 0
var _windows: Array[Gen4Window] = []
var _pressed: int = -1 ## Steps left of a press.


func _init(surface: Gen4Surface, data: GameData, number: int, corner: Vector2i, row: int, texts: PackedStringArray, wide: int = 0) -> void: ## [param wide], in tiles without the frame, or as wide as the texts.
	_data = data
	_layer = surface.layer(number)
	_corner = corner
	_row = row
	_texts = texts
	_layer.load_tiles(data.gen4_files(), ARCHIVE, 1, FIRST_TILE)
	surface.colours.load(data.gen4_files(), ARCHIVE, 0, row, 1)
	_wide = wide if wide > 0 else width_of(data, texts)
	for index: int in texts.size():
		_windows.append(surface.window(number, Rect2i(corner + Vector2i(1, 1 + APART * index), Vector2i(_wide, 2)), row))
		_write(index, false)
	_draw()


static func width_of(data: GameData, texts: PackedStringArray) -> int: ## In tiles, without the frame.
	var out: int = 0
	for text: String in texts:
		out = maxi(out, ceili(Gen4Font.of(data, FONT).text_width(text) / float(Nds2d.TILE)))
	return out


func step(pad: Gen4Pad) -> int: ## The button that was pressed, [constant Gen4List.CANCEL] or [constant Gen4List.NOTHING].
	heard = &""
	if _pressed == 0:
		return at
	if _pressed > 0:
		if _pressed % 2 == 0:
			_write(at, _pressed / 2 % 2 == 0)
		_pressed -= 1
		return Gen4List.NOTHING
	for index: int in _windows.size():
		if pad.touched_in(Rect2i(Vector2i(_windows[index].position), Vector2i(_wide, 2) * Nds2d.TILE)):
			at = index
			_press()
			return Gen4List.NOTHING
	if pad.hit(PokeButton.B):
		heard = SOUND
		return Gen4List.CANCEL
	if pad.hit(PokeButton.A):
		_press()
	elif pad.hit(PokeButton.UP) or pad.hit(PokeButton.DOWN):
		at = posmod(at + (1 if pad.hit(PokeButton.DOWN) else -1), _windows.size())
		heard = SOUND
		_draw()
	return Gen4List.NOTHING


func _press() -> void:
	heard = SOUND
	_pressed = PRESS_STEPS
	_write(at, true)
	_draw()


func close() -> void:
	for window: Gen4Window in _windows:
		window.queue_free()
	_windows.clear()
	_layer.fill(Rect2i(_corner, Vector2i(_wide + 2, _texts.size() * APART + 1)), 0)


func _write(index: int, lit: bool) -> void:
	var ink: Vector3i = LIT_INK if lit else PLAIN_INK
	_windows[index].fill(ink.z)
	_windows[index].colours(ink.x, ink.y, ink.z)
	_windows[index].write_centred(Gen4Font.of(_data, FONT), _texts[index])


func _draw() -> void: ## `TouchscreenListMenu_DrawButtons`
	var last: int = _texts.size() - 1
	_draw_line(0, Frame.TOP + (LIT if at == 0 else 0))
	_draw_line((last + 1) * APART, Frame.BOTTOM + (LIT if at == last else 0))
	for index: int in _texts.size():
		if index < last:
			_draw_line((index + 1) * APART, Frame.BETWEEN + (LIT if at == index else BELOW_LIT if at == index + 1 else 0))
		for row: int in 2:
			_draw_line(index * APART + 1 + row, Frame.SIDES + (LIT if at == index else 0))


func _draw_line(row: int, tile: int) -> void:
	for x: int in _wide + 2:
		_layer.put_entry(_corner.x + x, _corner.y + row, FIRST_TILE + tile + (0 if x == 0 else 2 if x == _wide + 1 else 1) | _row << 12)
