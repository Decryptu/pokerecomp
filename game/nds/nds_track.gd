class_name NdsTrack
extends RefCounted

## What steps through one of [method Nds2d.frames]' sequences, as `NNSG2dAnimController` does with
## times in 4096ths of a frame.

const ONE: int = 4096
const FORWARD_LOOP: int = 2 ## `NNSG2dAnimationPlayMode`.
const REVERSE: int = 3
const REVERSE_LOOP: int = 4

var sequence: Dictionary = {}
var shown: int = 0 ## The last frame passed that has a time.
var active: bool = true
var ended := Callable() ## Called each time it reaches its end, before it loops or stops.
var _frames: Array = []
var _at: int = 0
var _time: int = 0
var _backwards: bool = false


func bind(to: Dictionary) -> void:
	sequence = to
	_frames = to["frames"]
	_backwards = false
	active = true
	_reset()


func _reset() -> void:
	_at = maxi(_frames.size() - 1, 0) if _backwards else int(sequence["loop"])
	shown = _at
	_time = 0
	tick(0)


func frame() -> Dictionary:
	return _frames[shown]


func length() -> int: ## Of the frame it is on.
	return int(_frames[_at]["time"])


func total() -> int:
	return _frames.reduce(func(sum: int, row: Dictionary) -> int: return sum + int(row["time"]), 0)


func loops() -> bool:
	return int(sequence["mode"]) in [FORWARD_LOOP, REVERSE_LOOP]


func tick(time: int) -> bool: ## Whether it went on to another frame.
	if not active or _frames.is_empty():
		return false
	_time += time
	var passed: int = 0
	while active and _time >= length() * ONE and passed <= _frames.size():
		_time -= length() * ONE
		passed += 1
		_next()
		if length() != 0:
			shown = _at
	return passed > 0


func _next() -> void:
	_at += -1 if _backwards else 1
	if _at < _frames.size() and (not _backwards or _at >= int(sequence["loop"])):
		return
	if int(sequence["mode"]) in [REVERSE, REVERSE_LOOP]:
		_backwards = not _backwards
		if _at >= int(sequence["loop"]):
			_at = _frames.size() - 1
			return
	if ended.is_valid():
		ended.call()
	if loops():
		_reset()
	else:
		active = false
		_at = clampi(_at, 0, _frames.size() - 1)
