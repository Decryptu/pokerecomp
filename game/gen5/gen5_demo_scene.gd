class_name Gen5DemoScene
extends RefCounted

## One of the scenes that a camera flies through (`demo3d_data.c`), as the cartridge's code has it: how it is looked at, its models with what moves
## them, and what happens on which frame of the camera's flight.

enum Command {
	NONE, SOUND, STOP_SOUND, SOUND_VOLUME, SOUND_PAN, SOUND_PITCH, MUSIC, STOP_MUSIC, FADE_MUSIC, CHANGE_MUSIC, BRIGHTNESS, FLASH, LIGHT_COLOUR,
	LIGHT_WAY, MESSAGE, PICTURE, BLUR, STOP_BLUR, CAMERA,
}
enum By { NOTHING, GENDER, VALUE, SEASON } ## What picks one of a model's kinds.

const TABLE: StringName = &"films"
const LIST: Dictionary = {Gen5Layout.FIRST: 0x1B64, Gen5Layout.SECOND: 0x2F14} ## In the table, a row of five words for each scene.
const COUNT: Dictionary = {Gen5Layout.FIRST: 19, Gen5Layout.SECOND: 27}
const ENDS: Dictionary = {Gen5Layout.FIRST: 18, Gen5Layout.SECOND: 19} ## The command that closes a list.
const ROW: int = 20
const COMMAND: int = 40
const VALUES: int = 8
const AT_START: int = -1 ## The frame of what is done before the first.
const ONE: float = 4096.0
const EDGES: int = 8

var camera: int ## Its path's file.
var zone: int ## Whose light falls on it.
var slow: bool ## Its frames last two of the screen's.
var both: bool ## It is seen on both screens.
var lined: bool
var half_view: float ## In degrees.
var nearest: float
var farthest: float
var shifts: Vector2 ## How far up each screen looks, on the nearest plane.
var edges: Array[Vector3i] = []
var enters := Vector2i.ZERO ## From white or not, and in how many of its frames.
var leaves := Vector2i.ZERO
var commands: Array[PackedInt32Array] = [] ## Command, frame and values.
var last_commands: Array[PackedInt32Array] = []
var models: Array[Dictionary] = [] ## `by`, and `kinds`: each the lists of files, a model and its movements, by part of the day.
var _bytes: PackedByteArray
var _base: int


static func of(data: GameData, number: int) -> Gen5DemoScene: ## Null for a number without one.
	var family: StringName = Gen5Layout.family(data.id)
	if number <= 0 or number >= int(COUNT[family]):
		return null
	var out := Gen5DemoScene.new()
	out._bytes = Gen5Tables.of(data.gen4_files(), TABLE)
	out._base = int(Gen5Tables.ROWS[TABLE][data.id][1])
	var at: int = int(LIST[family]) + number * ROW
	out._read_look(out._at(at))
	out.commands = out._list(out._at(at + 4), ENDS[family])
	out.last_commands = out._list(out._at(at + 8), ENDS[family])
	for index: int in out._bytes.decode_u32(at + 16):
		out.models.append(out._model(out._at(at + 12) + index * 8))
	return out


func files_for(model: Dictionary, choices: Dictionary, part: int) -> PackedInt32Array: ## [param choices] by [enum By].
	var kinds: Array = model["kinds"]
	var which: int = int(choices.get(model["by"], 0))
	var parts: Array = kinds[which if which < kinds.size() else 0]
	return parts[part if part < parts.size() else 0]


func _at(spot: int) -> int: ## Where the pointer there leads.
	return _bytes.decode_u32(spot) - _base


func _read_look(at: int) -> void:
	camera = _bytes.decode_u16(at)
	zone = _bytes.decode_u16(at + 4)
	var flags: int = _bytes.decode_u16(at + 6)
	slow = flags & 1 != 0
	both = flags & 2 != 0
	lined = flags & 0x20 != 0
	half_view = _bytes.decode_s32(at + 8) / ONE / 2.0
	nearest = _bytes.decode_s32(at + 20) / ONE
	farthest = _bytes.decode_s32(at + 24) / ONE
	shifts = Vector2(_bytes.decode_s16(at + 32), _bytes.decode_s16(at + 34)) / ONE
	for index: int in EDGES:
		var colour: int = _bytes.decode_u16(at + 62 + index * 2)
		edges.append(Vector3i(colour & 31, colour >> 5 & 31, colour >> 10 & 31))
	enters = Vector2i(_bytes[at + 78], _bytes[at + 79])
	leaves = Vector2i(_bytes[at + 80], _bytes[at + 81])


func _list(at: int, end: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	while _bytes.decode_u32(at) != end:
		out.append(_bytes.slice(at, at + COMMAND).to_int32_array())
		at += COMMAND
	return out


func _model(at: int) -> Dictionary:
	var kinds: Array = []
	for kind: int in _bytes.decode_u16(at + 4):
		var from: int = _at(at) + kind * 8
		var parts: Array = []
		for part: int in _bytes.decode_u32(from + 4):
			var row: int = _at(from) + part * 8
			var files := PackedInt32Array()
			for index: int in _bytes.decode_u32(row + 4):
				files.append(_bytes.decode_u16(_at(row) + index * 2))
			parts.append(files)
		kinds.append(parts)
	return {"by": _bytes.decode_u16(at + 6), "kinds": kinds}
