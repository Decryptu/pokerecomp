class_name Gen4MoveGlow
extends RefCounted

## Colours of a background that change by themselves, which only HeartGold and SoulSilver have
## (`ov07_0221E9D4` and its task `ov07_0221E914`).

const ARCHIVE: StringName = &"a/0/0/9"
const MEMBERS: Dictionary = {0: 0, 1: 0, 2: 22, 3: 0, 4: 2, 5: 0, 7: 28, 11: 24, 14: 20, 17: 18, 19: 4, 22: 10, 28: 14, 29: 16, 44: 30, 52: 8, 53: 6, 57: 26, 58: 12} ## Of each picture: what comes when; the one after has the colours.
const WAITS: int = 0x80 ## Where the second list starts, of a word for each byte of the first.
const LAST_ROW: int = 0xFF
const ROW: int = Gen4Palette.ROW * 4
const LEAD: int = 2 ## Steps a wait is shorter than it says.

var _rows: PackedByteArray
var _waits := PackedInt32Array()
var _colours: PackedByteArray
var _at: int = 0
var _since: int = LAST_ROW


static func of(files: Gen4Files, picture: int) -> Gen4MoveGlow: ## Null in the games without any.
	if not files.has(ARCHIVE):
		return null
	var member: int = MEMBERS.get(picture, 0)
	return Gen4MoveGlow.new(files.unpacked(ARCHIVE, member), Nds2d.palette(files.unpacked(ARCHIVE, member + 1)))


func _init(order: PackedByteArray, colours: PackedByteArray) -> void:
	_rows = order.slice(0, maxi(order.find(LAST_ROW), 0))
	for index: int in _rows.size():
		_waits.append(order.decode_u16(WAITS + index * 2))
	_colours = colours


func step() -> PackedByteArray: ## The row of colours to show from now on, or nothing new.
	if _rows.is_empty():
		return PackedByteArray()
	if _since < _waits[_at] - LEAD:
		_since += 1
		return PackedByteArray()
	var from: int = _rows[_at] * ROW
	_since = 0
	_at = (_at + 1) % _rows.size()
	return _colours.slice(from, from + ROW)
