class_name Gen5Amount
extends RefCounted

## How many of an item (`ItemMenu_UpdateQuantity`): a small box with two arrows, for the pen and the pad.

const HOLD := Vector2i(15, 60) ## Steps on an arrow before the amount runs, and before it runs by tens.
const AREAS: Array[Rect2i] = [Rect2i(234, 92, 22, 24), Rect2i(234, 116, 22, 24)]
const ARROWS: Array[Vector2i] = [Vector2i(232, 97), Vector2i(232, 119)]
const ROUNDS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.UP, Gen5TouchBar.Round.DOWN]
const FRAME := Rect2i(16, 12, 17, 6)
const LINES: Array[Rect2i] = [Rect2i(17, 13, 11, 2), Rect2i(17, 15, 11, 2)]
const PAPER: int = 5
const KEYS: Dictionary[int, int] = {PokeButton.UP: 1, PokeButton.DOWN: -1, PokeButton.RIGHT: 10, PokeButton.LEFT: -10}

var amount: int = 1
var _most: int
var _lines_of: Callable ## An amount to the box's one or two lines.
var _font: Gen4Font
var _frame: Gen4Window
var _windows: Array[Gen4Window] = []
var _arrows: Array[Gen4Sprite] = []
var _held: int = 0


## [param rows] has the row of the box's colours and that of the arrows'.
func _init(surface: Gen4Surface, data: GameData, layer: int, rows: Vector2i, most: int, lines_of: Callable) -> void:
	_most = most
	_lines_of = lines_of
	_font = Gen5Font.of(data)
	var files: Gen4Files = data.gen4_files()
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(Gen5BagView.ARCHIVE, 33))["pixels"]
	_frame = surface.window(layer, FRAME, rows.x)
	_frame.show_pixels(Gen5Window.tiled(tiles, Nds2d.screen(files.unpacked(Gen5BagView.ARCHIVE, 35))["entries"], FRAME.size))
	for area: Rect2i in LINES:
		_windows.append(surface.window(layer, area, rows.x))
		_windows[-1].colours(15, 14, PAPER)
	for index: int in ARROWS.size():
		_arrows.append(surface.sprite(Gen5Common.cells(data, Gen5Common.Icons.TOUCH), ROUNDS[index], ARROWS[index], layer, 0))
		_arrows[-1].row = rows.y
		_arrows[-1].speed = Gen4Sprite.SPEED
	_show()


func _show() -> void:
	var lines: Array = _lines_of.call(amount)
	for index: int in _windows.size():
		_windows[index].fill(PAPER)
		if index < lines.size():
			_windows[index].write(_font, lines[index])


func step(pad: Gen4Pad) -> bool: ## Whether it is another now. Past either end it goes on from the other.
	var by: int = _change(pad)
	var next: int = amount + by
	next = 1 if next > _most else _most if next < 1 else next
	if next == amount:
		return false
	amount = next
	_arrows[int(by < 0)].play(ROUNDS[int(by < 0)] + Gen5TouchBar.PRESSED, true)
	_show()
	return true


func _change(pad: Gen4Pad) -> int:
	for index: int in AREAS.size():
		if AREAS[index].has_point(pad.touch):
			_held += 1
			return (10 if _held > HOLD.y else 1) * (1 - 2 * index) if _held == 1 or _held > HOLD.x else 0
	_held = 0
	for key: int in KEYS:
		if pad.again(key):
			return KEYS[key]
	return 0


func close() -> void:
	for node: Variant in [_frame] + _windows + _arrows:
		Gen4Talk.drop(node)
