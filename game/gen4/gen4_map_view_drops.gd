class_name Gen4MapViewDrops
extends Node2D

## The sprites of a weather, flat on the screen: up to 48 or 64 of them, each with a few numbers
## of its own as in the cartridge's `UnkStruct_ov5_021D6FA8`. One picture holds all their frames,
## so that they are drawn in one go.

enum Kind { RAIN, POUR, FLAKES, SNOW, BLIZZARD, ASH, SAND, HAIL, ROCKS }

const FIELDS: int = 10
const SPAN := Vector2(319.0, 256.0) ## They come back on the other side: the screen and 64 more.
const EDGE: float = 64.0
const ARCHIVE: StringName = &"weather_sys"
const LISTS: Vector4i = Vector4i(2, 1, 4, 3) ## The archive ends with its lists of characters, palettes, cells and animations, counted from the end.
const LIST_ROW: int = 24
const SPLASH: int = 5 ## Steps.
const DOWNPOUR: Array[int] = [1, 1, 2, 1, 3]
const SNOW_BENDS: Array[int] = [16, 32, 16, 10]
const GUSTS: Array[int] = [-4, -6, -8, -10] ## `Unk_ov5_021F8CDC`, then `Unk_ov5_021F8CEC`.
const GUST_FALLS: Array[int] = [2, 4, 2, 4]
const SAND_GUSTS: Array[int] = [-3, -5, -5, -4, -5, -6, -10, -6]
const SAND_FALLS: Array[int] = [2, 2, 2, 4, 4, 2, 2, 2]

var ending: bool = false ## Flakes and ash then go where they are, one after another.
var clock: int = 0 ## Of the gusts; who counts it depends on the weather.
var _kind: Kind
var _sinnoh: bool = true
var _still: bool = false
var _again: bool = false ## The first flakes have reached the ground: a second row starts higher up.
var _places := PackedVector2Array()
var _frames := PackedInt32Array()
var _living := PackedByteArray()
var _data := PackedInt32Array()
var _texture: ImageTexture
var _parts: Array[Rect2] = []
var _corners: Array[Vector2] = []
var _make: Callable
var _move: Callable


## [param from] is the line of the archive's lists to take pictures from.
func _init(files: Gen4Files, family: StringName, kind: Kind, from: int) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_kind = kind
	_sinnoh = family == &"platinum"
	_still = family == &"heartgold"
	var most: int = 48 if _sinnoh else 64
	_places.resize(most)
	_frames.resize(most)
	_living.resize(most)
	_data.resize(most * FIELDS)
	_make = [_make_rain, _make_pour, _make_flake, _make_snow, _make_gust, _make_ash, _make_sand, _make_hail, _make_rock][kind]
	_move = [_move_rain, _move_rain, _move_flake, _move_snow, _move_gust, _move_ash, _move_sand, _move_hail, _move_rock][kind]
	_load(files, from)


func _load(files: Gen4Files, from: int) -> void:
	var members := PackedInt32Array()
	for back: int in [LISTS.x, LISTS.y, LISTS.z, LISTS.w]:
		members.append(files.member(ARCHIVE, files.count(ARCHIVE) - back).decode_s32(4 + from * LIST_ROW + 4))
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, members[0], members[2], members[3])
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, members[1]))
	var pictures: Array[Image] = []
	var size := Vector2i.ZERO
	for frame: Dictionary in cells.sequences[0]["frames"]:
		var picture: Image = _coloured(cells.image(frame["cell"]), colours)
		pictures.append(picture)
		_parts.append(Rect2(Vector2(size.x, 0), picture.get_size()))
		_corners.append(Vector2(cells.offset(frame["cell"])))
		size = Vector2i(size.x + picture.get_width(), maxi(size.y, picture.get_height()))
	var sheet: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for index: int in pictures.size():
		sheet.blit_rect(pictures[index], Rect2i(Vector2i.ZERO, pictures[index].get_size()), Vector2i(_parts[index].position))
	_texture = ImageTexture.create_from_image(sheet)


static func _coloured(source: Image, colours: PackedByteArray) -> Image:
	var from: PackedByteArray = source.get_data()
	var out := PackedByteArray()
	out.resize(from.size() * 4)
	for index: int in from.size():
		if from[index] != 0:
			out.encode_u32(index * 4, colours.decode_u32(from[index] * 4))
	return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, out)


func _draw() -> void:
	for slot: int in _living.size():
		if _living[slot] != 0:
			var frame: int = _frames[slot]
			draw_texture_rect_region(_texture, Rect2((_places[slot] + _corners[frame]).floor(), _parts[frame].size), _parts[frame])


func is_empty() -> bool:
	return _living.count(1) == 0


func spawn(count: int) -> void:
	var all: int = _prepare(count)
	for number: int in all:
		var slot: int = _living.find(0)
		if slot < 0:
			return
		_living[slot] = 1
		for field: int in FIELDS:
			_data[slot * FIELDS + field] = 0
		_make.call(slot, slot * FIELDS, number * 2 >= all and _again)


func _prepare(count: int) -> int: ## How many [param count] makes, and the clocks that run once a call.
	match _kind:
		Kind.FLAKES, Kind.ASH:
			return count * 2 if _again else count
		Kind.BLIZZARD:
			clock = (clock + 1) % 2048
			return count * 4
		Kind.SAND:
			clock = (clock + 1) % 320
	return count


func step() -> void:
	for slot: int in _living.size():
		if _living[slot] != 0:
			_move.call(slot, slot * FIELDS)
	queue_redraw()


func scatter(count: int, every: int, more: int) -> void: ## `ov5_021D7568`: as if it had been falling for a while.
	spawn(count)
	var steps: int = 0
	for slot: int in mini(count, _living.size()):
		for number: int in steps:
			if _living[slot] != 0:
				_move.call(slot, slot * FIELDS)
		if slot >= every and slot % every == 0:
			steps += more


func scroll(by: Vector2) -> void: ## The camera moved this many pixels.
	for slot: int in _living.size():
		if _living[slot] != 0:
			_put(slot, _places[slot] - by)


func _put(slot: int, at: Vector2) -> void: ## `ov5_021D630C`.
	_places[slot] = Vector2(_wrapped(at.x, SPAN.x), _wrapped(at.y, SPAN.y))


static func _wrapped(value: float, span: float) -> float:
	if value > span:
		return fmod(value, span)
	return value + span if value < -EDGE else value


static func _any(count: int) -> int:
	return randi() % count


func _make_rain(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(3)
	var more: int = _any(20)
	_frames[slot] = size
	_data[at + 1] = 1 + _any(3)
	_data[at + 2] = 10 * (size + 1) + more + (10 if size == 2 else 0)
	_data[at + 4] = -5 * (size + 1) - more / 5 - (5 if size == 2 else 0)
	_put(slot, Vector2(size * 15 + _any(270), -96))


func _make_pour(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(3)
	var force: int = DOWNPOUR[clock / 60]
	_frames[slot] = size
	_data[at + 1] = _any(4) / force
	_data[at + 2] = 24 * (size + 1) * force
	_data[at + 4] = -_data[at + 2]
	_put(slot, Vector2(_any(512), -80 + _any(48)))


func _move_rain(slot: int, at: int) -> void: ## Down, then for most a splash of a few steps.
	if _data[at + 3] == 1:
		if _data[at] <= 0:
			_living[slot] = 0
		_data[at] -= 1
		return
	var parts: int = 1 if _sinnoh or _kind == Kind.POUR else 2
	for part: int in parts:
		_places[slot] += Vector2(_data[at + 4], _data[at + 2]) * (2 / parts)
		var over: bool = _data[at] + (2 if parts == 1 else 0) > _data[at + 1]
		_data[at] += 2 / parts
		if over:
			var splash: bool = _any(10) >= (5 if _kind == Kind.POUR else 7)
			_data[at + 3] = 1
			_data[at] = SPLASH if splash else 0
			if splash:
				_frames[slot] = 3
	_put(slot, _places[slot])


func _make_flake(slot: int, at: int, second: bool) -> void:
	_make_ash(slot, at, second)
	_data[at + 2] = 4 + _any(2)
	_data[at + 3] = 1 + _any(2)
	_data[at + 9] = 4 + _any(60)


func _move_flake(slot: int, at: int) -> void: ## `ov5_021D7D54`: slower and slower to one side, then to the other.
	if _data[at + 8] == 1:
		_data[at + 9] -= 1
		if _data[at + 9] < 0:
			_living[slot] = 0
			return
	elif ending:
		_data[at + 8] = 1
	var to: Vector2 = _places[slot]
	if _data[at + 5] >= _data[at + 2]:
		to.x += _data[at + 1]
		_data[at + 5] = 0
		_data[at + 4] += 1
		_data[at + 2] += -1 if _data[at + 4] < 10 else 1
		if _data[at + 4] >= 20:
			_data[at + 4] = 0
			_data[at + 1] = -_data[at + 1]
	if _data[at + 6] >= _data[at + 3]:
		to.y += 1.0
		_data[at + 6] = 0
	_put(slot, to)
	_data[at + 5] += 1
	_data[at + 6] += 1
	_land(slot, to.y)


func _land(slot: int, height: float) -> void:
	if height >= 213.0 and height < 232.0:
		_again = true
		_living[slot] = 0


func _make_ash(slot: int, at: int, second: bool) -> void:
	_frames[slot] = _any(4)
	_data[at + 1] = 1 if _any(2) == 0 else -1
	_data[at + 4] = 10
	_data[at + 7] = 10 + _any(20)
	_put(slot, Vector2(-32 + _any(414), (-40 if second else -8) - _any(20)))


func _move_ash(slot: int, at: int) -> void:
	_data[at + 5] += 1
	if _data[at + 5] > 1:
		_data[at + 5] = 1
		_put(slot, _places[slot] + Vector2.DOWN)
	if ending:
		_data[at + 7] -= 1
		if _data[at + 7] <= 0:
			_living[slot] = 0
	_land(slot, _places[slot].y)


func _make_snow(slot: int, at: int, _second: bool) -> void:
	clock = (clock + 1) % 800
	_data[at + 1] = 4 + _any(42)
	var size: int = (_data[at + 1] - 4) / 15
	_frames[slot] = size
	_data[at + 2] = 2 * (size + 1)
	_data[at + 4] = -(size + 1)
	_data[at + 5] = SNOW_BENDS[clock / 200]
	_put(slot, Vector2(-20 + size * 20 + _any(420), -8))


func _move_snow(slot: int, at: int) -> void:
	_blow(slot, at, _data[at + 5], -1)


func _make_gust(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(4)
	var reach: int = size + (2 if size == 3 else 1)
	_frames[slot] = size
	_data[at + 1] = 18 + _any(6)
	_data[at + 2] = GUST_FALLS[clock / 512] * reach
	_data[at + 4] = GUSTS[clock / 512] * reach
	_data[at + 5] = GUSTS[clock / 512]
	_put(slot, Vector2(256 + _any(24), -32 + _any(168)))


func _move_gust(slot: int, at: int) -> void:
	_blow(slot, at, 4, _data[at + 5])


## Along its way for as long as it lives, which bends every [param bend] steps: [param more] to the
## side and a pixel less down.
func _blow(slot: int, at: int, bend: int, more: int) -> void:
	if _data[at + 3] == 1:
		_living[slot] = 0
		return
	_put(slot, _places[slot] + Vector2(_data[at + 4], _data[at + 2]))
	if _data[at] > _data[at + 1]:
		_data[at + 3] = 1
	_data[at] += 1
	if _data[at] % bend == 0:
		_data[at + 4] += more
		_data[at + 2] = maxi(_data[at + 2] - 1, 1)


func _make_sand(slot: int, at: int, _second: bool) -> void:
	_data[at + 1] = 15 + _any(20)
	var size: int = 3 - (_data[at + 1] - 15) / 6
	_data[at + 2] = SAND_FALLS[clock / 40] * (size + 1)
	_data[at + 4] = SAND_GUSTS[clock / 40] * (size + 1)
	_data[at + 5] = SAND_GUSTS[clock / 40]
	if _any(1000) == 777:
		size = 4
		_data[at + 2] += _data[at + 2] / 2
	_frames[slot] = size
	_put(slot, Vector2(262 + _any(24), -64 + _any(192)))


func _move_sand(slot: int, at: int) -> void:
	if _data[at + 3] == 1:
		_living[slot] = 0
		return
	_put(slot, _places[slot] + Vector2(_data[at + 4], _data[at + 2]))
	if _data[at] % 5 == 0:
		_data[at + 4] += _data[at + 5]
	if _data[at] > _data[at + 1]:
		_data[at + 3] = 1
	_data[at] += 1


func _make_hail(slot: int, at: int, _second: bool) -> void:
	_data[at + 1] = 7 + _any(5)
	_data[at + 2] = 1 if _any(2) == 0 else -1
	_data[at + 4] = 3 + _any(6)
	_data[at + 5] = 4 + _any(5)
	var to := Vector2i(-64 + _any(384), -8 + _any(256))
	var top: int = 50 - to.x / 3
	if top <= to.y and top + _any(206 - to.x / 3) >= to.y:
		_data[at + 1] *= 2
		_frames[slot] = _any(20)
	else:
		_frames[slot] = _any(4)
	_put(slot, Vector2(to))


func _move_hail(slot: int, at: int) -> void: ## HeartGold's glitter stays where it is.
	_data[at] += 1
	if not _still:
		var to: Vector2 = _places[slot]
		to.x += _data[at + 2] if _data[at] % _data[at + 4] == 0 else 0
		to.y += 1.0 if _data[at] % _data[at + 5] == 0 else 0.0
		_put(slot, to)
	if _data[at] >= _data[at + 1]:
		_living[slot] = 0


func _make_rock(slot: int, at: int, _second: bool) -> void:
	_frames[slot] = _any(14)
	var size: int = _frames[slot] / 4 + 1
	_data[at] = (8 + _any(25)) * size
	_data[at + 1] = 16 / size
	_data[at + 3] = _any(2)
	var height: int = [8 + _any(192), 8 + _any(192), 64 + _any(128), 160 + _any(32)][size - 1]
	_put(slot, Vector2(-128 + _any(512), height))


func _move_rock(slot: int, at: int) -> void: ## Shakes, and rises faster and faster.
	_data[at + 2] += _data[at + 1]
	var to: Vector2 = _places[slot]
	to.y -= _data[at + 2] / (100 if _data[at] > 0 else 50)
	_data[at] = maxi(_data[at] - 1, 0)
	to.x += 2.0 if _data[at + 3] == 0 else -2.0
	_data[at + 3] ^= 1
	_put(slot, to)
	if to.y <= -16.0:
		_living[slot] = 0
