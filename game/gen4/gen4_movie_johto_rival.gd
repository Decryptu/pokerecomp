class_name Gen4MovieJohtoRival
extends Gen4MovieJohtoScene

## The second half of the third scene of HeartGold's and SoulSilver's movie (`intro_movie_scene_3.c`), on the bottom
## screen alone: the rival, the three beasts with Eusine and three Unown before them, and Team Rocket.

const COLOURS: int = 39
const TILES: int = 40
const PANELS: Array[int] = [42, 43, 44, 45] ## Maps of background 0, one after another, and then
const WHOLE: int = 47
const BEASTS: Array[int] = [48, 49, 46] ## Maps of the other three,
const ROCKETS: Array[int] = [50, 51, 52] ## and what they show in the end,
const ROCKET_TILES: int = 41 ## As many as fit in the place of the first ones of the others.
const ROCKET_TILES_COUNT: int = 512
const SHADE := Vector4i(66, 65, 68, 67)
const SHADE_SINCE: int = 213 ## Steps it has been moving when it is seen.
const MIDDLE_AT := Vector2i(128, 96)
const PASSERS := Vector4i(70, 69, 72, 71)
const PASSER_ROWS: int = 2
const EUSINE_AT := Vector2i(32, 96)
const UNOWN_AT: Array[Vector2i] = [Vector2i(128, 32), Vector2i(128, 160), Vector2i(128, 96)]
const LEAVES := Vector2i(116, 0)
const FULL := Vector4i(0, 0, 255, 192) ## The rest are windows too.
const BAND := Vector4i(0, 64, 255, 128)
const UPPER := Vector4i(0, 0, 255, 128)
const TALL := Vector4i(70, 0, 185, 192)
const LOWER := Vector4i(70, 64, 185, 192)
const SQUARE := Vector4i(70, 64, 185, 128)
const NARROW: int = 0x10 ## Outside a window: nothing, or background 0, or 0 and 1 as well.
const WITH_FIRST: int = 0x11
const WITH_SECOND: int = 0x13
const BUT_SECOND: int = 0x1D ## In the second window: all but background 1, but 1 and 2, but 0.
const BUT_THIRD: int = 0x19
const BUT_FIRST: int = 0x1E
const COMES: int = 7 ## Frames.
const GOES: int = 10
const SPREADS: int = 253

var _windows: Gen4Windows
var _shade: Gen4Sprite
var _eusine: Gen4Sprite
var _unown: Array[Gen4Sprite] = []


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_windows = Gen4Windows.new(bottom)
	_acts = [[0, _load], [64, _panel.bind(1)], [17, _panel.bind(2)], [19, _last_panel], [10, _whole], [5, _narrow], [39, _first_beast], [4, _second_beast], [4, _third_beast],
		[1, _all_beasts], [42, _cut], [57, _pass_eusine], [89, _first_leaves], [5, _first_left], [1, _pass_unown.bind(1)], [9, _second_leaves], [5, _second_left],
		[1, _pass_unown.bind(2)], [29, _third_leaves], [5, _spread], [128, _nothing]]


func _load() -> void:
	_open(false, Gen4Page.DARK)
	_colour(bottom, COLOURS)
	_lay(bottom, 0, ARCHIVE, TILES, PANELS[0], 0)
	for number: int in [1, 2, 3]:
		_lay(bottom, number, ARCHIVE, TILES, BEASTS[number - 1], number)
	bottom.layer(1).visible = false
	bottom.layer(2).visible = false
	_shade = _still(bottom, SHADE, 0, MIDDLE_AT, 0)
	_shade.visible = true
	_shade.speed = Gen4Sprite.SPEED
	for step: int in SHADE_SINCE: # One by one: a loop drops what is left of a step.
		_shade.step()
	_eusine = _still(bottom, PASSERS, 1, EUSINE_AT, 0, 0, PASSER_ROWS)
	for index: int in UNOWN_AT.size():
		_unown.append(_still(bottom, PASSERS, 1, UNOWN_AT[index], 0, index + 1, PASSER_ROWS))
	_sweep(bottom, Sweep.FROM_BLACK)


func _panel(number: int) -> void:
	_sent.append(bottom.layer(0).load_map.bind(page.files, ARCHIVE, PANELS[number]))


func _last_panel() -> void:
	_panel(3)
	_appear(_shade, false)


func _whole() -> void:
	bottom.layer(0).visible = false
	_sent.append(bottom.layer(0).load_map.bind(page.files, ARCHIVE, WHOLE))


func _look_through(from: Vector4i, to: Vector4i, frames: int, outside: int, on: int = 2) -> void:
	_windows.let(Gen4Windows.ALL, outside)
	_windows.on = on
	_pan(_windows, from, to, frames)


func _narrow() -> void:
	_look_through(FULL, BAND, 5, NARROW)


func _first_beast() -> void:
	_look_through(Vector4i(0, 64, 1, 128), BAND, COMES, NARROW, 1)
	_come(0, -Gen4Surface.SIZE.x, COMES)


func _come(number: int, by: int, frames: int) -> void:
	bottom.layer(number).visible = true
	_scroll(bottom.layer(number), Vector2i(by, 0), frames)


func _second_beast() -> void:
	_look_through(Vector4i(254, 0, 255, 128), UPPER, COMES, WITH_FIRST)
	_come(1, Gen4Surface.SIZE.x, COMES)


func _third_beast() -> void:
	_look_through(Vector4i(0, 0, 1, 192), FULL, 1, WITH_SECOND)
	_come(2, -Gen4Surface.SIZE.x, 1)


func _all_beasts() -> void:
	_windows.on = 0
	_windows.cut()
	var tiles: PackedByteArray = Nds2d.characters(page.files.unpacked(ARCHIVE, ROCKET_TILES))["pixels"]
	for number: int in [1, 2, 3]:
		bottom.layer(number).put_tiles(tiles.slice(0, ROCKET_TILES_COUNT * Nds2d.TILE_PIXELS))


func _cut() -> void:
	_look_through(FULL, TALL, 3, NARROW, 1)


func _pass_eusine() -> void:
	_appear(_eusine)


func _pass_unown(index: int) -> void:
	_appear(_unown[index])


func _leave(number: int, from: Vector4i, to: Vector4i, rest: Vector4i, inside: int, by: Vector2i) -> void: ## The second window keeps the others where they are.
	_look_through(from, to, GOES, NARROW)
	_windows.place(1, rest)
	_windows.inside[1] = inside
	_windows.cut()
	_scroll(bottom.layer(number), by, GOES)


func _left(number: int, now: Vector4i) -> void:
	bottom.layer(number).visible = false
	_windows.let(Gen4Windows.ALL, NARROW)
	_put_windows(now, _windows)


func _first_leaves() -> void:
	_pass_unown(0)
	_leave(1, TALL, Vector4i(TALL.z, TALL.y, TALL.z, TALL.w), LOWER, BUT_SECOND, -LEAVES)


func _first_left() -> void:
	_left(1, LOWER)


func _second_leaves() -> void:
	_leave(2, LOWER, Vector4i(LOWER.z, LOWER.y, LOWER.z, LOWER.w), SQUARE, BUT_THIRD, -LEAVES)


func _second_left() -> void:
	_left(2, SQUARE)
	for number: int in [1, 2, 3]:
		bottom.layer(number).scroll = Vector2i.ZERO
		bottom.layer(number).visible = true
		_sent.append(bottom.layer(number).load_map.bind(page.files, ARCHIVE, ROCKETS[number - 1]))


func _third_leaves() -> void:
	_leave(0, SQUARE, Vector4i(SQUARE.x, SQUARE.y, SQUARE.x, SQUARE.w), SQUARE, BUT_FIRST, LEAVES)


func _spread() -> void:
	bottom.layer(0).visible = false
	_look_through(SQUARE, FULL, SPREADS, NARROW)
	for row: Vector2i in [Vector2i(1, -48), Vector2i(2, -32), Vector2i(3, -8)]:
		_scroll(bottom.layer(row.x), Vector2i(0, row.y), SPREADS + 1)
