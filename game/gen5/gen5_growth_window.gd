class_name Gen5GrowthWindow
extends RefCounted

## What a level gained is worth, then the new values (`btlv_scu.c`), over the battlefield.

const AREA := Rect2i(21, 5, 10, 12)
const FRAME: int = 0x1EB ## In the sequels' `batt_obj`.
const COLOURS: Vector2i = Vector2i(0x1E4, 3) ## Member and row.
const INKS := Vector3i(1, 9, 12)
const GAINS: int = 0x10 ## Texts, and how many figures each has room for.
const VALUES: int = 0x11
const DIGITS: Dictionary[int, int] = {GAINS: 2, VALUES: 3}
const LAYER: int = 3
const SOUND: StringName = &"SEQ_SE_MESSAGE"

var _page: Gen4Page
var _window: Gen5Window


func _init(page: Gen4Page) -> void:
	_page = page


func show(entry: int, values: Array) -> void: ## [constant GAINS] or [constant VALUES], and HP, Attack, Defense, the special ones and Speed.
	if _window == null:
		_open()
	var texts: Dictionary = {}
	for index: int in values.size():
		texts[index] = str(values[index]).lpad(DIGITS[entry])
	_window.fill(INKS.z)
	_window.write(Gen5Font.of(_page.data), Gen4Text.filled(_page.data.gen4_names(&"battle_screen")[entry], texts))
	_page.sound(SOUND)


func _open() -> void:
	var sequel: bool = Gen5Layout.family(_page.data.id) == Gen5Layout.SECOND
	var files: Gen4Files = _page.data.gen4_files()
	_window = Gen5Window.open(_page.top, _page.data, LAYER, AREA)
	_window.palette.load(files, &"batt_obj", Gen5Arena.member(sequel, COLOURS.x), 0, 1, COLOURS.y)
	_window.surround(Nds2d.characters(files.unpacked(&"batt_obj", Gen5Arena.member(sequel, FRAME)))["pixels"], _window.palette, Gen5Window.ring_tile)
	_window.colours(INKS.x, INKS.y, INKS.z)


func close() -> void:
	if _window != null:
		_window.queue_free()
		_window = null
		_page.sound(SOUND)
