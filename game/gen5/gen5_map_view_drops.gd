class_name Gen5MapViewDrops
extends Gen4MapViewFalling
## What falls from the sky of Unova (`weather_rain.c`, `weather_particles.c`, `weather_sandstorm.c`): at most 32 at
## once, blown to the right.

enum Kind { RAIN, STORM, GUSTS, FLAKES, BLIZZARD, FLUTTER, GLITTER, SAND }

const MOST: int = 32
const FILES: Array[Vector4i] = [ ## Characters, cells, animations and palette.
	Vector4i(13, 12, 11, 14), Vector4i(17, 16, 15, 14), Vector4i(6, 5, 4, 7), Vector4i(23, 22, 21, 24),
	Vector4i(31, 30, 29, 24), Vector4i(2, 1, 0, 3), Vector4i(27, 26, 25, 28), Vector4i(34, 33, 32, 35),
]
const STORM_STEPS: int = 300
const STORM_FORCE: Array[int] = [10, 10, 13, 10, 16]
const BLIZZARD_WAYS: Array[Vector2i] = [Vector2i(7, 3), Vector2i(11, 6), Vector2i(15, 3), Vector2i(19, 6)]
const SAND_WAYS: Array[Vector2i] = [Vector2i(6, 4), Vector2i(10, 4), Vector2i(10, 4), Vector2i(6, 8), Vector2i(10, 8), Vector2i(12, 4), Vector2i(20, 4), Vector2i(12, 4)]
const SLANT: int = 0 ## How a drop goes in gusts, by its frame,
const STREAK: int = 1
const DRIVEN: int = 2
const GUST_PARTS: int = 8 ## in parts of a pixel.

var gusts: Gen5MapViewGusts ## Whose wind they go with.
var _kind: Kind
var _clock: int = 0
var _sway := PackedByteArray()
var _maker: Callable
var _mover: Callable


func _init(files: Gen4Files, kind: Kind) -> void:
	super(MOST)
	_span = Vector2(320.0, 256.0)
	_kind = kind
	_maker = [_make_rain, _make_storm, _make_gust, _make_flake, _make_blizzard, _make_flutter, _make_glitter, _make_sand][kind]
	_mover = [_move_rain, _move_storm, _move_gust, _move_flake, _move_blizzard, _move_flutter, _move_glitter, _move_sand][kind]
	if kind == Kind.FLAKES:
		_sway = Gen5Tables.of(files, &"flake_sway")
	var from: Vector4i = FILES[kind]
	_load(Gen4Cells.open(files, &"weather", from.x, from.y, from.z), Nds2d.palette(files.unpacked(&"weather", from.w)))


func _start(slot: int, at: int, second: bool) -> void:
	_maker.call(slot, at, second)


func _move(slot: int, at: int) -> void:
	_mover.call(slot, at)


func hold() -> void:
	if _kind == Kind.STORM:
		_clock = (_clock + 1) % STORM_STEPS


func scatter(count: int, every: int, more: int) -> void:
	_again = true
	super(count, every, more)


func _prepare(count: int) -> int:
	match _kind:
		Kind.BLIZZARD:
			_clock = (_clock + 1) % 1024
		Kind.SAND:
			_clock = (_clock + 1) % 320
		Kind.GUSTS:
			return count if gusts.lets_fall() else 0
	return count


func _go(slot: int, at: int) -> void:
	_places[slot] += Vector2(_data[at + 1], _data[at + 2])


func _make_rain(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(3)
	var slant: int = _any(20)
	var more: int = 1 if size == 2 else 0
	_frames[slot] = size
	_data[at + 1] = 2 * (slant / 8 + (size + 1 + more) * 8)
	_data[at + 2] = 2 * (slant + (size + 1 + more) * 16)
	_data[at + 4] = 1 + _any(2)
	_data[at + 5] = int(_any(10) >= 7)
	_places[slot] = Vector2(_any(256) + size * 15 - 72, -96.0)


func _move_rain(slot: int, at: int) -> void: ## Down, then for three of ten a splash of a few steps.
	match _data[at + 3]:
		0:
			_go(slot, at)
			_data[at] += 2
			if _data[at] > _data[at + 4]:
				_data[at + 3] = 1 if _data[at + 5] != 0 else 2
				if _data[at + 5] != 0:
					_data[at] = 4
					_frames[slot] = 3
		1:
			_data[at + 3] = 2 if _data[at] <= 0 else 1
			_data[at] -= 1
		2:
			_living[slot] = 0


func _make_storm(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(3)
	_frames[slot] = size
	_data[at + 1] = STORM_FORCE[_clock / 60] * (_any(16) + (size + 1) * 14) / 10
	_data[at + 2] = _data[at + 1]
	_places[slot] = Vector2(_any(384) - 128, _any(40) - 80)


func _move_storm(slot: int, at: int) -> void:
	if _data[at + 3] == 1:
		_living[slot] = 0
		return
	_go(slot, at)
	_data[at + 3] = int(_places[slot].y >= Gen4Surface.SIZE.y)


func _make_gust(slot: int, at: int, _second: bool) -> void:
	var how: int = gusts.way_of(_any(100))
	var force: int = _any(43 if how == STREAK else 24)
	_frames[slot] = how
	_data[at + 1] = force + [16, 86, 80][how]
	_data[at + 2] = force * 2 + 258 if how == STREAK else force + (8 if how == SLANT else 14)
	_data[at + 5] = gusts.wind.x
	_data[at + 6] = gusts.wind.y
	_places[slot] = Vector2(_any(336) - 80, _any(40) - 80) if how == STREAK else Vector2(_any(8) - 8, _any(160) - 16)
	_data[at + 7] = int(_places[slot].x) * GUST_PARTS
	_data[at + 8] = int(_places[slot].y) * GUST_PARTS


func _move_gust(slot: int, at: int) -> void: ## All but the streaks keep the last wind when it falls.
	var streak: bool = _frames[slot] == STREAK
	if gusts.wind.x != 0 or streak:
		_data[at + 5] = gusts.wind.x
		_data[at + 6] = gusts.wind.y
	_data[at + 7] += _data[at + 1] + _data[at + 5]
	_data[at + 8] += _data[at + 2] + _data[at + 6]
	_places[slot] = Vector2(_data[at + 7] / GUST_PARTS, _data[at + 8] / GUST_PARTS)
	if _places[slot].x >= Gen4Surface.SIZE.x or _places[slot].y >= (160.0 if streak else 192.0):
		_living[slot] = 0


func _make_flake(slot: int, at: int, second: bool) -> void:
	_frames[slot] = _any(4)
	_data[at + 1] = _any(8) + 12
	_data[at + 2] = _any(30) + 2
	_put(slot, Vector2(_any(414) - 32, (-40 if second else -8) - _any(20)))


func _move_flake(slot: int, at: int) -> void:
	if _data[at + 3] == 1:
		_data[at + 2] -= 1
		if _data[at + 2] < 0:
			_living[slot] = 0
			return
	elif ending:
		_data[at + 3] = 1
	var to: Vector2 = _places[slot] + Vector2(_sway.decode_s8(_data[at + 5]), 0.0)
	if _data[at + 4] > _data[at + 1]:
		to.y += 1.0
		_data[at + 4] %= _data[at + 1]
	_put(slot, to)
	_data[at + 4] += 8
	_data[at + 5] = (_data[at + 5] + 1) % _sway.size()
	if to.y > 212.0 and to.y < 232.0:
		_again = true
		_living[slot] = 0


func _make_blizzard(slot: int, at: int, _second: bool) -> void:
	var size: int = _any(4)
	var way: Vector2i = BLIZZARD_WAYS[_clock / 256]
	_frames[slot] = size
	_data[at + 1] = way.x * (size + (2 if size == 3 else 1))
	_data[at + 2] = way.y * (size + (2 if size == 3 else 1))
	_data[at + 4] = _any(3) + 9
	_data[at + 5] = way.x
	_places[slot] = Vector2(-_any(24), _any(168) - 32)


func _move_blizzard(slot: int, at: int) -> void:
	if _data[at + 3] == 1:
		_living[slot] = 0
		return
	_go(slot, at)
	_data[at + 3] = int(_data[at] > _data[at + 4])
	_data[at] += 1
	if _data[at] % 4 == 0:
		_data[at + 1] += _data[at + 5]
		_data[at + 2] = maxi(_data[at + 2] - 1, 1)


func _make_flutter(slot: int, at: int, _second: bool) -> void:
	var chance: int = _any(100)
	var speed: int = 0 if chance < 30 else 1 if chance < 95 else 2
	var more: int = _any(23)
	_frames[slot] = 2 - speed
	_data[at + 1] = more / 4 + (speed + 1) * 4 - (2 if speed == 2 else 0)
	_data[at + 2] = more + (speed + 1) * 10 + (3 if speed == 2 else 0)
	_data[at + 4] = _any(4) + 1
	_put(slot, Vector2(_any(270) + speed * 15 - 64, _any(16) - 8))


func _move_flutter(slot: int, at: int) -> void: ## Down, then up and down on the spot until it is still.
	match _data[at + 3]:
		0:
			_data[at] += 1
			if _data[at] <= _data[at + 4]:
				_put(slot, _places[slot] + Vector2(_data[at + 1], _data[at + 2]))
				return
			_data[at + 3] = 1
			_data[at] = _any(4) * 2 + 8
			_data[at + 1] = 2
			_data[at + 2] = 2
			_frames[slot] += 3
		1:
			_places[slot] += Vector2(_data[at + 1], _data[at + 2] if _data[at] % 2 == 0 else -_data[at + 2])
			if _data[at] % 4 == 0:
				_data[at + 1] = maxi(_data[at + 1] - 1, 0)
				_data[at + 2] = maxi(_data[at + 2] - 1, 0)
			_data[at + 3] = 2 if _data[at] <= 0 else 1
			_data[at] -= 1
		2:
			_living[slot] = 0


func _make_glitter(slot: int, at: int, _second: bool) -> void:
	_data[at + 4] = _any(5) + 7
	var to := Vector2i(_any(384) - 64, _any(256) - 8)
	var top: int = 50 - to.x / 3
	var high: bool = top <= to.y and top + _any(maxi(206 - to.x / 3, 1)) >= to.y
	_data[at + 4] *= 2 if high else 1
	_frames[slot] = _any(20 if high else 4)
	_put(slot, Vector2(to))


func _move_glitter(slot: int, at: int) -> void:
	_data[at] += 1
	if _data[at] >= _data[at + 4]:
		_living[slot] = 0


func _make_sand(slot: int, at: int, _second: bool) -> void:
	_data[at + 4] = _any(20) + 15
	var size: int = 3 - (_data[at + 4] - 15) / 6
	var way: Vector2i = SAND_WAYS[_clock / 40]
	_data[at + 1] = way.x * (size + 1)
	_data[at + 2] = way.y * (size + 1)
	_data[at + 5] = way.x
	if _any(1000) == 777:
		size = 4
		_data[at + 2] += _data[at + 2] / 2
	_frames[slot] = size
	_put(slot, Vector2(-6 - _any(24), _any(192) - 64))


func _move_sand(slot: int, at: int) -> void:
	if _data[at + 3] == 1:
		_living[slot] = 0
		return
	var to: Vector2 = _places[slot] + Vector2(_data[at + 1], _data[at + 2])
	if _data[at] % 5 == 0:
		_data[at + 1] += _data[at + 5]
	_data[at + 3] = int(_data[at] > _data[at + 4])
	_data[at] += 1
	_put(slot, to)
