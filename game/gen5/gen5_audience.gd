class_name Gen5Audience
extends RefCounted

## The hall of Pokéstar Studios on the lower screen (`btlv_input.c`, `pkwd_briefing.c`): how those who came take a film, in its flickering light.

enum Act { SIT, FAME = 1, SHOCKED = 5, CLAP = 7, CHEER, LEAVE }

const BACK := Vector3i(0x230, 0x231, 0x235) ## Colours, characters and map in `batt_obj`.
const HEADS := Vector4i(0x237, 0x238, 0x239, 0x23A) ## Characters, cells, motion and colours.
const LAYER: int = 1
const BAR := Vector2i(2, 15) ## The background and the row of colours of the console's bar.
const SEATS: int = 22
const LINE: int = 11 ## Seats in two rows, the first of which has five.
const FIRST := Vector2i(0x20, 0x68)
const APART := Vector2i(0x30, 0x20)
const FARTHEST: int = 3 ## Its row of colours; the next is a row nearer.
const BACK_ROWS: int = 5
const HEAD_ROWS: int = 4
const FLICKERS: Array[Array] = [[1, 2, 1, 0], [0, 0, 0, 0], [1, 0]] ## Which colours follow each other,
const REPEATS: Array[int] = [4, 4, 2]
const FLICKER_TICKS: int = 5
const FEW: int = 12
const SOUNDS: Array[Vector2i] = [ ## By [enum Act] and the choices' reactions, of few and of many.
	Vector2i.ZERO, Vector2i(0x8C1, 0x8C1), Vector2i(0x8C5, 0x8C6), Vector2i(0x8C7, 0x8C8), Vector2i(0x8C9, 0x8CA), Vector2i(0x8BF, 0x8C0), Vector2i(0x8C3,
		0x8C4),
	Vector2i(0x8CB, 0x8CC), Vector2i(0x8CD, 0x8CE),
]
const CALM := Vector2i(400, 300) ## Ticks that a reaction lasts at least, and how many more it may.
const LEAVERS: Array[Vector3i] = [Vector3i(9, 1, 3), Vector3i(13, 3, 3), Vector3i(17, 6, 3), Vector3i(21, 11, 4),
	Vector3i(22, 20, 1)] ## Up to so many: at least, and by chance.

var seats: int ## A bit for each that is taken.
var _page: Gen4Page
var _count: int
var _heads: Array[Gen4Sprite] = []
var _waits := PackedInt32Array()
var _back_colours: PackedByteArray
var _head_colours: PackedByteArray
var _colours := Gen4Palette.new()
var _bar: Gen5InfoBar
var _flicker: int = 0
var _repeats: int = 0
var _ticks: int = 0


func _init(page: Gen4Page, count: int, taken: int = 0, soon: int = CALM.y) -> void: ## [param taken] as [member seats], or the first ones.
	_page = page
	_count = count
	seats = taken if taken != 0 else (1 << count) - 1
	var files: Gen4Files = page.data.gen4_files()
	_back_colours = Nds2d.palette(files.unpacked(&"batt_obj", BACK.x))
	_head_colours = Nds2d.palette(files.unpacked(&"batt_obj", HEADS.w))
	var layer: Gen4Layer = page.bottom.layer(LAYER)
	layer.load_tiles(files, &"batt_obj", BACK.y)
	layer.load_map(files, &"batt_obj", BACK.z)
	page.bottom.set_priority(BAR.x, 0)
	_bar = Gen5InfoBar.new(page.bottom, files, BAR.x, BAR.y)
	_bar.visible = true
	var cells: Gen4Cells = Gen4Cells.open(files, &"batt_obj", HEADS.x, HEADS.y, HEADS.z).one_row()
	_waits.resize(SEATS)
	for seat: int in SEATS:
		_heads.append(_sit(cells, seat))
		_waits[seat] = randi_range(0, soon - 1) if _is_taken(seat) else 0
	_light(0)


static func draw(count: int) -> int: ## Seats for so many, as [member seats].
	var all: Array = range(SEATS)
	all.shuffle()
	return all.slice(0, count).reduce(func(taken: int, seat: int) -> int: return taken | 1 << seat, 0)


func _sit(cells: Gen4Cells, seat: int) -> Gen4Sprite:
	var place: int = seat % LINE
	var second: bool = place >= LINE / 2
	var line: int = seat / LINE * 2 + int(second)
	var at := FIRST + Vector2i((place - LINE / 2 * int(second)) * APART.x - APART.x / 2 * int(second), line * APART.y)
	var out: Gen4Sprite = _page.bottom.sprite(cells, Act.SIT, at, LAYER, LINE - seat)
	out.palette = _colours
	out.row = FARTHEST - line
	out.playing = false
	out.visible = _is_taken(seat)
	return out


func _is_taken(seat: int) -> bool:
	return seats >> seat & 1 != 0


func _light(number: int) -> void:
	_page.bottom.colours.put(_back_colours, 0, BACK_ROWS * Gen4Palette.ROW, number * BACK_ROWS * Gen4Palette.ROW)
	_colours.put(_head_colours, 0, HEAD_ROWS * Gen4Palette.ROW, number * HEAD_ROWS * Gen4Palette.ROW)


func react(how: int) -> void:
	for seat: int in SEATS:
		if _is_taken(seat):
			_act(seat, how)
			_waits[seat] = CALM.x + randi_range(0, CALM.y - 1)
	if seats != 0 and how != Act.SIT:
		_page.sound(SOUNDS[how].x if _count < FEW else SOUNDS[how].y)


func _act(seat: int, how: int) -> void:
	_heads[seat].play(how, true)


func lose() -> void: ## Some have had enough.
	var here: Array = range(SEATS).filter(_is_taken)
	var row: Vector3i = LEAVERS.filter(func(some: Vector3i) -> bool: return _count <= some.x)[0]
	here.shuffle()
	for seat: int in here.slice(0, row.y + randi_range(0, row.z - 1)):
		_act(seat, Act.LEAVE)
		_waits[seat] = 0
		seats ^= 1 << seat


func tick() -> void: ## A sixtieth of a second.
	for seat: int in SEATS:
		if _waits[seat] > 0:
			_waits[seat] -= 1
			if _waits[seat] == 0:
				_act(seat, Act.SIT)
		_heads[seat].advance(1.0)
	_bar.step()
	_ticks += 1
	if _ticks % FLICKER_TICKS == 0:
		_step_flicker()


func _step_flicker() -> void:
	var step: int = _ticks / FLICKER_TICKS
	if step == (FLICKERS[_flicker] as Array).size():
		_ticks = 0
		step = 0
		_repeats -= 1
		if _repeats <= 0:
			_flicker = (_flicker + randi_range(1, FLICKERS.size() - 1)) % FLICKERS.size()
			_repeats = randi_range(1, REPEATS[_flicker])
	_light(FLICKERS[_flicker][step])
