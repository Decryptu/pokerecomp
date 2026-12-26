class_name Gen4MapViewHaze
extends Gen4MapViewWeatherPart

## A weather's fog (`ov5_021D7308` to `ov5_021D7534`). From nothing its densities grow one step of
## the table after another; from another weather's fog everything slides over to the new values.

const FULL: int = 127
const ENTRIES: int = 32
const PER_ENTRY: int = 4

var _view: Gen4MapView
var _to := PackedInt32Array() ## Slope, offset, red, green, blue.
var _from := PackedInt32Array()
var _timing: PackedInt32Array ## Steps a level on the way up, steps to wait before, then the same on the way down.
var _table := PackedByteArray()
var _left: int = 0
var _count: int = 0
var _every: int = 0
var _wait: int = 0
var _grows: bool = true
var _slid: int = 0
var _kept: bool = false
var _fixed: bool = false


## [param fog] is slope, offset and colour, five bits a channel. A [param table] of its own is
## there at once and stays.
func _init(view: Gen4MapView, fog: PackedInt32Array, timing: PackedInt32Array, table := PackedByteArray()) -> void:
	_view = view
	_to = fog
	_timing = timing
	_table = table
	_fixed = not table.is_empty()
	_table.resize(ENTRIES)


func begin(fogged: bool) -> void:
	_wait = _timing[1]
	_from.clear()
	if fogged:
		var now: Dictionary = _view.fog()
		var colour: Color = now["colour"]
		_table = (now["table"] as PackedByteArray).duplicate()
		_from = [now["slope"], now["offset"], roundi(colour.r * 31.0), roundi(colour.g * 31.0), roundi(colour.b * 31.0)]
		_slid = 0
	else:
		_count_down(_timing[0], true)
		_show(_to)


func full() -> void:
	if not _fixed:
		_grows = true
		_left = 1
		_spread()
	_show(_to)


func rise() -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	return _fixed or (_fade() if _from.is_empty() else _slide())


func leave(keep_fog: bool) -> void:
	_kept = keep_fog
	_wait = _timing[3]
	if not keep_fog:
		_count_down(_timing[2], false)


func sink() -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	return _kept or _fixed or _fade()


func drop() -> void:
	_view.set_fog({})


func _count_down(every: int, grows: bool) -> void: ## `ov5_021D749C`.
	_left = FULL
	_count = 0
	_every = every
	_grows = grows


func _fade() -> bool: ## `ov5_021D74B8`.
	if _left <= 0:
		return true
	_count += 1
	if _count >= _every:
		_count = 0
		_spread()
		_left -= 1
		_show(_to)
	return _left <= 0


func _spread() -> void: ## `ov5_021D7534`: on the way down, what is behind keeps its last trace.
	var first: int = (_left if _grows else FULL - _left) / PER_ENTRY
	for entry: int in range(ENTRIES - 1, first, -1):
		_table[entry] = mini((entry - first) * PER_ENTRY, FULL)


func _slide() -> bool: ## `ov5_021D7434`.
	var steps: int = _timing[0] * FULL
	var now := PackedInt32Array()
	for index: int in _to.size():
		now.append(_from[index] + (_to[index] - _from[index]) * _slid / steps)
	_show(now)
	if _slid >= steps:
		return true
	_slid += 1
	return false


func _show(fog: PackedInt32Array) -> void:
	_view.set_fog({"slope": fog[0], "offset": fog[1], "colour": Color(fog[2] / 31.0, fog[3] / 31.0, fog[4] / 31.0), "table": _table})
