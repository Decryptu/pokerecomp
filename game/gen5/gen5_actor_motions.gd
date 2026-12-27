class_name Gen5ActorMotions
extends RefCounted
## The animations of people's pictures, by the number of a set: steps of a picture and how long it stays, with a few
## commands between them. The table came with the code, and its pointers with it.

enum Command { GO_TO = 0x3FFC, REPEAT, CHANGE, STAY }

const FACE: int = 0x3FFF
const FLIP_ACROSS: int = 0x4000
const FLIP_UPRIGHT: int = 0x8000
const SETS: Dictionary[StringName, Vector2i] = {&"black": Vector2i(0x1A28, 30), &"black2": Vector2i(0x20D8, 34)} ## Where they are and how many.

var _bytes: PackedByteArray
var _start: int = 0
var _sets := Vector2i.ZERO
var _read: Dictionary[int, Array] = {}


func _init(files: Gen4Files, id: StringName) -> void:
	_bytes = Gen5Tables.of(files, &"actor_motions")
	_start = Gen5Tables.ROWS[&"actor_motions"][id][1]
	_sets = SETS[Gen5Layout.family(id)]


func of(number: int) -> Array[PackedInt32Array]: ## Each animation from its first step to where the next one starts.
	var out: Array[PackedInt32Array] = []
	if _read.has(number):
		out.assign(_read[number])
		return out
	var row: int = _sets.x + number * 8
	if number >= 0 and number < _sets.y:
		for index: int in _bytes.decode_u32(row + 4):
			out.append(_steps(_bytes.decode_u32(_bytes.decode_u32(row) - _start + index * 4) - _start))
	_read[number] = out
	return out


func _steps(at: int) -> PackedInt32Array: ## Up to the command that nothing follows.
	var out := PackedInt32Array()
	while at >= 0 and at + 4 <= _bytes.size():
		var step: int = _bytes.decode_u32(at)
		out.append(step)
		at += 4
		if step & FACE in [Command.GO_TO, Command.CHANGE, Command.STAY]:
			break
	return out
