class_name Gen5InfoBar
extends RefCounted

## The strip along the top of the lower screen (`infowin.c`): the clock, the marks of the three
## connections, dark as nobody is there, and the battery.

const ARCHIVE: StringName = &"infowin"
const FIRST: int = 512 ## Where its tiles go in the background, after a page's own.
const SHEET: int = 16 ## Tiles across.
const HIGH: int = 2
const BLANK: int = 0xF
const COLON: int = 0xB
const ZERO: int = 1
const MARKS: Array[Vector3i] = [Vector3i(0x48, 9, 3), Vector3i(0x28, 13, 6), Vector3i(0x20, 19, 7)] ## The tile, its column and how many: infrared, online, wireless.
const DARK: Array[int] = [0x18C6, 0x2529]
const DARKENED: int = 6 ## The first of the marks' colours, two each.
const BATTERY := Vector2i(0x45, 28)
const BATTERY_COLOUR := Vector2i(13, 0x7FFF)
const MIRRORED: int = 0x400

var now: Callable = Time.get_datetime_dict_from_system
var visible: bool = false:
	set(value):
		visible = value
		_layer.fill(Rect2i(0, 0, Gen4Surface.SIZE.x / Nds2d.TILE, HIGH), 0)
		_shown = -1
		if visible:
			_draw()
var _layer: Gen4Layer
var _row: int
var _shown: int = -1


func _init(surface: Gen4Surface, files: Gen4Files, number: int, row: int) -> void: ## On background [param number], in row [param row] of its colours.
	_layer = surface.layer(number)
	_row = row
	_layer.load_tiles(files, ARCHIVE, 1, FIRST)
	surface.colours.load(files, ARCHIVE, 0, row, 1)
	for index: int in MARKS.size() * DARK.size():
		surface.colours.set_colour(row * Gen4Palette.ROW + DARKENED + index, Gen4Palette.colour_of(DARK[index % DARK.size()]))
	surface.colours.set_colour(row * Gen4Palette.ROW + BATTERY_COLOUR.x, Gen4Palette.colour_of(BATTERY_COLOUR.y))


func _draw() -> void:
	for column: int in Gen4Surface.SIZE.x / Nds2d.TILE:
		_put(column, BLANK)
	for mark: Vector3i in MARKS:
		for column: int in mark.z:
			_put(mark.y + column, mark.x + column)
	_put(BATTERY.y, BATTERY.x)
	_put(BATTERY.y + 1, BATTERY.x, MIRRORED)
	step()


func _put(column: int, tile: int, more: int = 0) -> void:
	for line: int in HIGH:
		_layer.put_entry(column, line, FIRST + tile + line * SHEET | _row << 12 | more)


func step() -> void: ## The colon is lit every other second.
	if not visible:
		return
	var time: Dictionary = now.call()
	var hour: int = time["hour"]
	var minute: int = time["minute"]
	var lit: bool = int(time["second"]) % 2 == 1
	var shown: int = (hour * 60 + minute) * 2 + int(lit)
	if shown == _shown:
		return
	_shown = shown
	var tiles: Array[int] = [
		hour / 10 + ZERO if hour >= 10 else BLANK, hour % 10 + ZERO, COLON if lit else BLANK, minute / 10 + ZERO, minute % 10 + ZERO,
	]
	for index: int in tiles.size():
		_put(1 + index, tiles[index])
