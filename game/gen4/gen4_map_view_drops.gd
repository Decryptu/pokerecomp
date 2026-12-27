class_name Gen4MapViewDrops
extends Gen4MapViewFalling

## What falls from the sky of Generation 4: up to 48 or 64 of them, with the numbers of the cartridge's `UnkStruct_ov5_021D6FA8`.

enum Kind { RAIN, POUR, FLAKES, SNOW, BLIZZARD, ASH, SAND, HAIL, ROCKS }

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
const POUR_STEPS: int = 300
const STEADY_SAND: Array[int] = [3, 5, 5, 3, 5, 6, 10, 6] ## Sideways, by the clock; from 6 on twice as much falls.

var gusty: bool = false ## Blows harder at times.
var _clock: int = 0 ## Of the gusts; who counts it depends on the weather.
var _kind: Kind
var _sinnoh: bool = true
var _still: bool = false
var _maker: Callable
var _mover: Callable


## [param from] is the line of the archive's lists to take pictures from.
func _init(files: Gen4Files, family: StringName, kind: Kind, from: int) -> void:
	_sinnoh = family == &"platinum"
	super(48 if _sinnoh else 64)
	_kind = kind
	follows = kind != Kind.BLIZZARD
	_still = family == &"heartgold"
	_maker = [_make_rain, _make_pour, _make_flake, _make_snow, _make_gust, _make_ash, _make_sand, _make_hail, _make_rock][kind]
	_mover = [_move_rain, _move_rain, _move_flake, _move_snow, _move_gust, _move_ash, _move_sand, _move_hail, _move_rock][kind]
	_read(files, from)


func _read(files: Gen4Files, from: int) -> void:
	var members := PackedInt32Array()
	for back: int in [LISTS.x, LISTS.y, LISTS.z, LISTS.w]:
		members.append(files.member(ARCHIVE, files.count(ARCHIVE) - back).decode_s32(4 + from * LIST_ROW + 4))
	_load(Gen4Cells.open(files, ARCHIVE, members[0], members[2], members[3]), Nds2d.palette(files.unpacked(ARCHIVE, members[1])))


func _start(slot: int, at: int, second: bool) -> void:
	_maker.call(slot, at, second)


func _move(slot: int, at: int) -> void:
	_mover.call(slot, at)


func hold() -> void:
	if _kind == Kind.POUR:
		_clock = (_clock + 1) % POUR_STEPS


func blown(count: int) -> int:
	if not gusty:
		return count
	return count * 2 if (STEADY_SAND[_clock / 40] >= 6 if _kind == Kind.SAND else GUSTS[_clock / 512] <= -8) else count


func leave() -> void:
	ending = _kind == Kind.ASH


func _prepare(count: int) -> int:
	match _kind:
		Kind.FLAKES, Kind.ASH:
			return count * 2 if _again else count
		Kind.BLIZZARD:
			_clock = (_clock + 1) % 2048
			return count * 4
		Kind.SAND:
			_clock = (_clock + 1) % 320
	return count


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
	var force: int = DOWNPOUR[_clock / 60]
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
	_clock = (_clock + 1) % 800
	_data[at + 1] = 4 + _any(42)
	var size: int = (_data[at + 1] - 4) / 15
	_frames[slot] = size
	_data[at + 2] = 2 * (size + 1)
	_data[at + 4] = -(size + 1)
	_data[at + 5] = SNOW_BENDS[_clock / 200]
	_put(slot, Vector2(-20 + size * 20 + _any(420), -8))


func _move_snow(slot: int, at: int) -> void:
	_blow(slot, at, _data[at + 5], -1)


func _make_gust(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(4)
	var reach: int = size + (2 if size == 3 else 1)
	_frames[slot] = size
	_data[at + 1] = 18 + _any(6)
	_data[at + 2] = GUST_FALLS[_clock / 512] * reach
	_data[at + 4] = GUSTS[_clock / 512] * reach
	_data[at + 5] = GUSTS[_clock / 512]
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
	_data[at + 2] = SAND_FALLS[_clock / 40] * (size + 1)
	_data[at + 4] = SAND_GUSTS[_clock / 40] * (size + 1)
	_data[at + 5] = SAND_GUSTS[_clock / 40]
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
