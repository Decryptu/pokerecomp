class_name Gen5CallTopics
extends Gen5Buttons

## What the player can ask on the sequels' Xtransceiver, with the arrow of the touch bar on the goodbye (`local_tvt_util.c`).

const FIRST := Rect2i(4, 2, 23, 4)
const PITCH: int = 5
const SKIN: int = 121 ## In `local_tvt`, its tiles after it.
const WHITE: int = 15
const EDGE: int = 14
const PAPER: int = 3
const ARROW := Vector2i(184, 20)

var _skin: PackedByteArray ## At rest, and as it shines.
var _arrow: Gen4Sprite


func _init(surface: Gen4Surface, data: GameData, number: int, names: Array, cursor: int, with_pen: bool) -> void:
	super(surface, data, number, names.map(func(name: String) -> Array: return [name, names.find(name)]), FIRST.position, FIRST.size.x, true, FIRST.size.y)
	Gen5Common.load_colours(data, surface.sprite_colours, Gen5Common.Icons.TOUCH, Gen5CallPage.TOUCH_ROW)
	var down := Vector2i(0, (names.size() - 1) * PITCH * Nds2d.TILE)
	_arrow = surface.sprite(Gen5Common.cells(data, Gen5Common.Icons.TOUCH), Gen5TouchBar.Round.RETURN, ARROW + down)
	_arrow.row = Gen5CallPage.TOUCH_ROW
	by_pen = with_pen
	point(cursor)


func _place(index: int) -> Rect2i:
	return Rect2i(FIRST.position + Vector2i(0, index * PITCH), FIRST.size)


func _draw(surface: Gen4Surface, data: GameData, number: int) -> void:
	var files: Gen4Files = data.gen4_files()
	_skin = Nds2d.palette(files.unpacked(Gen5CallFace.ARCHIVE, SKIN))
	_colours.put(_skin, Gen4Palette.ROW, Gen4Palette.ROW)
	pulse()
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(Gen5CallFace.ARCHIVE, SKIN + 1))["pixels"]
	for index: int in _rows.size():
		var window: Gen4Window = surface.window(number, _place(index))
		window.palette = _colours
		window.show_pixels(Gen5Window.tiled(tiles, _frame(false), FIRST.size))
		window.colours(WHITE, EDGE, 0)
		window.write_centred(Gen5Font.of(data), _rows[index][0], Nds2d.TILE)
		_windows.append(window)


func pulse() -> void:
	_turn = (_turn + PULSE_PACE * 2) & 0xFFFF
	shine(_colours, 0, _skin, 0 if _blink >= 0 else _turn)


static func shine(colours: Gen4Palette, row: int, skin: PackedByteArray, turn: int) -> void: ## From the first of [param skin]'s rows to the second and back.
	var share: float = (cos(turn * TAU / 0x10000) + 1.0) / 2.0
	var mixed := PackedByteArray()
	for at: int in Gen4Palette.ROW * 4:
		mixed.append(roundi(lerpf(skin[at], skin[at + Gen4Palette.ROW * 4], share)))
	colours.put(mixed, row * Gen4Palette.ROW)


func close() -> void:
	super()
	_arrow.queue_free()
