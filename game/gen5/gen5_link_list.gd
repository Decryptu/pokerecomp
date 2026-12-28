class_name Gen5LinkList
extends RefCounted
## Unova Link's framed rows (`KeySystemList`), moved through with the buttons: the last one leads back, and so does B.

const NOTHING: int = -1
const COLOURS: int = 1 ## Members of the archive.
const FRAME: int = 4
const INKS := Vector3i(14, 15, 1)
const FLASHES: int = 18 ## Vertical blanks.
const FLASH: int = 4
enum Row { PLAIN = 0, LIT, BRIGHT }

var at: int
var chosen: int = NOTHING
var moved: bool = false
var refuses: Callable ## Of a row: whether it only beeps.
var _page: Gen4Page
var _windows: Array[Gen5Window] = []
var _rows: Array[PackedByteArray] = [] ## Colours, by [enum Row].
var _blinks: Array[Gen5Blink] = []
var _flash: int = 0


func _init(page: Gen4Page, archive: StringName, number: int, texts: Array[String], areas: Array[Rect2i], first: int = 0) -> void:
	_page = page
	at = first
	var wide: int = Gen4Palette.ROW * 4
	var colours: PackedByteArray = Nds2d.palette(page.files.unpacked(archive, COLOURS))
	for row: Row in Row.values():
		_rows.append(colours.slice(row * wide, (row + 1) * wide))
	var tiles: PackedByteArray = Nds2d.characters(page.files.unpacked(archive, FRAME))["pixels"]
	for index: int in texts.size():
		var window: Gen5Window = Gen5Window.open(page.top, page.data, number, areas[index])
		window.colours(INKS.x, INKS.y, INKS.z)
		window.surround(tiles, window.palette, Gen5Window.box_tile)
		window.fill(INKS.z)
		window.write(Gen5Font.of(page.data), texts[index])
		_windows.append(window)
		_blinks.append(Gen5Blink.new(window.palette, 0, _rows[Row.BRIGHT], _rows[Row.LIT]))
	_light(at)


func step(pad: Gen4Pad) -> void:
	moved = false
	if _flash > 0:
		_step_flash()
		return
	_blinks[at].step()
	if pad.again(PokeButton.UP) or pad.again(PokeButton.DOWN):
		_go(posmod(at + (-1 if pad.again(PokeButton.UP) else 1), _windows.size()))
		_page.sound(&"SEQ_SE_SELECT1")
	elif pad.hit(PokeButton.A):
		if refuses.is_valid() and refuses.call(at):
			_page.sound(&"SEQ_SE_BEEP")
		else:
			_pick(&"SEQ_SE_DECIDE1")
	elif pad.hit(PokeButton.B):
		_go(_windows.size() - 1)
		_pick(&"SEQ_SE_CANCEL1")


func _go(to: int) -> void:
	at = to
	moved = true
	_blinks[at].turn = 0
	_light(at)


func _pick(noise: StringName) -> void:
	_page.sound(noise)
	_flash = FLASHES


func _step_flash() -> void:
	_flash -= 2
	_light(at if (FLASHES - _flash) / FLASH % 2 == 1 else NOTHING)
	if _flash <= 0:
		chosen = at


func again() -> void: ## To choose once more.
	chosen = NOTHING
	_light(at)


func _light(which: int) -> void:
	for index: int in _windows.size():
		_windows[index].palette.put(_rows[Row.LIT if index == which else Row.PLAIN])


func close() -> void:
	for window: Gen5Window in _windows:
		Gen4Talk.drop(window)
