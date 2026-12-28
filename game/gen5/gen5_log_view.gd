class_name Gen5LogView
extends RefCounted
## What the Tag Log and a running Funfest Mission share in the C-Gear's place (`beacon_view_common.c`): backdrops, a bar of buttons and a shade.

enum Layer { MENU, TEXT, TALK, BACK }
enum Look { REST, TOUCHED, OFF }
const BUTTON := Vector2i(24, 24)
const FONT_ROW: int = 13
const SHADED_ROWS: int = 14
const SHADE: int = 6
const BLENDS: Array[Vector2i] = [Vector2i(13, 3), Vector2i(10, 6)] ## Of the message with what it covers, and in the shade.
const WORDS_ROW: int = 3 ## Of the sprites made of text.
const PRESSED: StringName = &"SEQ_SE_SYS_79"

var wish: StringName = &"" ## What was touched, once it has shown it.
var touched: StringName = &"" ## The same as soon as the pen is down.
var _page: Gen4Page
var _field: Gen5Field
var _cells: Gen4Cells
var _own := Gen4Palette.new() ## The colours without any shade.
var _sprites_own := Gen4Palette.new()
var _buttons: Dictionary[StringName, Gen4Sprite] = {}
var _motions: Dictionary[StringName, int] = {} ## The first of each button's three.
var _clock := Gen4StorageClock.new()
var _dark: bool


func _init(on: Gen4Page, from: Gen5Field, dark: bool) -> void:
	_page = on
	_field = from
	_draw()
	_shade(dark)
	_rest()


func _draw() -> void:
	pass


func _can(_name: StringName) -> bool:
	return true


func _go_on(_pad: Gen4Pad) -> void:
	pass


func _load(archive: StringName, colours: int) -> void: ## [param colours] of the backdrops; their tiles and three maps come after.
	var files: Gen4Files = _page.files
	_own.load(files, archive, colours)
	_own.put(Gen5Font.colours_of(_page.data, Gen5Font.Colours.TALK), FONT_ROW * Gen4Palette.ROW)
	_sprites_own.load(files, archive, 0)
	_cells = Gen4Cells.open(files, archive, 1, 2, 3)
	for number: int in Layer.values():
		_page.bottom.set_priority(number, number)
		if number != Layer.MENU:
			_page.bottom.layer(number).load_tiles(files, archive, colours + 1)
			_page.bottom.layer(number).load_map(files, archive, colours + 1 + number)


func _add_button(name: StringName, at: Vector2i, motion: int) -> void:
	_motions[name] = motion
	_buttons[name] = _page.bottom.sprite(_cells, motion, at, 1, 2)
	_buttons[name].speed = Gen4Sprite.SPEED


func _shade(on: bool) -> void: ## While something else goes on.
	_dark = on
	_page.bottom.colours.put(_own.bytes)
	_page.bottom.sprite_colours.put(_sprites_own.bytes)
	if on:
		_page.bottom.colours.blend(0, SHADED_ROWS * Gen4Palette.ROW, Color.BLACK, SHADE, _own.bytes)
		_page.bottom.sprite_colours.blend(0, SHADED_ROWS * Gen4Palette.ROW, Color.BLACK, SHADE, _sprites_own.bytes)
	_page.bottom.layer(Layer.TALK).mix(BLENDS[int(on)].x, BLENDS[int(on)].y)


func _rest() -> void:
	for name: StringName in _buttons:
		_look(name, Look.REST if _can(name) else Look.OFF)


func _look(name: StringName, how: Look) -> void:
	_buttons[name].play(_motions[name] + how, how == Look.TOUCHED)


func step(pad: Gen4Pad, free: bool) -> void: ## [param free] while the player may walk.
	_clock.step()
	if touched != &"":
		return
	if free == _dark:
		_shade(not free)
	if free:
		_go_on(pad)


func _touched_by(pad: Gen4Pad) -> StringName:
	for name: StringName in _buttons:
		if pad.touched_in(Rect2i(Vector2i(_buttons[name].position), BUTTON)) and _can(name):
			return name
	return &""


func _press(name: StringName, noise: StringName = PRESSED) -> void: ## It becomes the wish.
	touched = name
	_page.sound(noise)
	_look(name, Look.TOUCHED)
	await _clock.until(_buttons[name].finished)
	wish = name


func close() -> void:
	_clock.stop()
	_page = null
	_field = null
