class_name NdsModelAnimation
extends RefCounted

## The Nintendo DS model animations that change materials: NSBTA moves textures, NSBTP swaps them, NSBMA changes colours; and NSBVA, which hides
## nodes. A frame is a whole number of 30 Hz steps. Joints are [NdsModelJoints]' work. The rows a target needs come from [NdsModelAtlas].

enum { SHIFTS, PICTURES, COLOURS, SHOWN }

const MAGICS: Dictionary = {"SRT0": SHIFTS, "PAT0": PICTURES, "MAT0": COLOURS, "VIS0": SHOWN}
const CONSTANT: int = 0x20000000
const SMALL: int = 0x10000000 ## NSBTA: values of two bytes. On a constant turn: none at all.
const HALVES: int = 0x40000000 ## One value every other frame, the ones between worked out.
const QUARTERS: int = 0x80000000
const FULL: int = 4 ## The weight of a value on its own, see [method between].

var kind: int = SHIFTS
var frames: int = 0
var materials := PackedStringArray() ## What each track set is for; a node's number for [constant SHOWN].
var _file := PackedByteArray()
var _at: int = 0
var _records := PackedInt32Array()


static func parse(bytes: PackedByteArray, number: int = 0) -> NdsModelAnimation: ## Null when it is another kind of file.
	for magic: String in MAGICS:
		var block: int = NdsModelDict.block(bytes, magic)
		if block >= 0:
			var list: NdsModelDict = NdsModelDict.read(bytes, block + 8)
			if number < list.names.size():
				return _read(bytes, MAGICS[magic], block + bytes.decode_u32(list.offsets[number]))
	return null


static func length(bytes: PackedByteArray, number: int = 0) -> int: ## In pictures, of a file of this kind or of joints.
	var joints: NdsModelJoints = NdsModelJoints.parse(bytes, number)
	var out: NdsModelAnimation = parse(bytes, number) if joints == null else null
	return joints.frames if joints != null else (out.frames if out != null else 0)


static func _read(bytes: PackedByteArray, which: int, at: int) -> NdsModelAnimation:
	var out := NdsModelAnimation.new()
	out._file = bytes
	out._at = at
	out.kind = which
	out.frames = bytes.decode_u16(at + 4)
	if which == SHOWN:
		for node: int in bytes.decode_u16(at + 6):
			out.materials.append(str(node))
		return out
	var tracks: NdsModelDict = NdsModelDict.read(bytes, at + (12 if which == PICTURES else 8))
	out.materials = tracks.names
	out._records = tracks.offsets
	return out


## Which two values make a frame's, and the first one's weight out of four (`getTexSRTAnmVal_`, `getTransData_`): [param step] is one of the two step
## bits, [param last] the last frame stored every step, after which each frame has its own value.
static func between(frame: int, step: int, last: int) -> Vector3i:
	if step & (HALVES | QUARTERS) == 0:
		return Vector3i(frame, frame, FULL)
	var bits: int = 1 if step & HALVES != 0 else 2
	var rest: int = frame & (1 << bits) - 1
	if rest == 0:
		return Vector3i(frame >> bits, frame >> bits, FULL)
	if frame > last:
		return Vector3i.ONE * ((last >> bits) + rest) + Vector3i(0, 0, FULL - (last >> bits) - rest)
	var from: int = frame >> bits
	if bits == 1 or rest == 2:
		return Vector3i(from, from + 1, 2)
	return Vector3i(from, from + 1, 3) if rest == 1 else Vector3i(from + 1, from, 3)


func shift(track: int, frame: int, area: Vector2) -> Transform2D: ## [constant SHIFTS]: the texture matrix of a material this size.
	var at: int = _records[track]
	var stretch := Vector2(_number(at, frame), _number(at + 8, frame))
	var move := Vector2(_number(at + 24, frame), _number(at + 32, frame))
	return NdsModel.texture_matrix(area, stretch, _turn(at + 16, frame), move)


func _number(at: int, frame: int) -> float:
	var info: int = _file.decode_u32(at)
	var value: int = _file.decode_s32(at + 4)
	if info & CONSTANT != 0:
		return value * NdsModel.FX
	var pick: Vector3i = between(frame, info, info & 0xFFFF)
	return (_value(value, pick.x, info) * pick.z + _value(value, pick.y, info) * (FULL - pick.z)) / FULL * NdsModel.FX


func _value(from: int, index: int, info: int) -> int:
	return _file.decode_s16(_at + from + index * 2) if info & SMALL != 0 else _file.decode_s32(_at + from + index * 4)


func _turn(at: int, frame: int) -> Vector2: ## Sine and cosine.
	var info: int = _file.decode_u32(at)
	var value: int = _file.decode_u32(at + 4)
	if info & CONSTANT != 0:
		return Vector2(_file.decode_s16(at + 4), _file.decode_s16(at + 6)) * NdsModel.FX
	var pick: Vector3i = between(frame, info, info & 0xFFFF)
	return (_pair(value, pick.x) * pick.z + _pair(value, pick.y) * (FULL - pick.z)) / FULL


func _pair(from: int, index: int) -> Vector2:
	var at: int = _at + from + index * 4
	return Vector2(_file.decode_s16(at), _file.decode_s16(at + 2)) * NdsModel.FX


func picture(track: int, frame: int) -> PackedStringArray: ## [constant PICTURES]: the texture's name and the palette's, empty when the last one stays.
	var at: int = _records[track]
	var count: int = _file.decode_u16(at)
	var from: int = _at + _file.decode_u16(at + 6)
	var found: int = from
	for index: int in count:
		if _file.decode_u16(from + index * 4) > frame:
			break
		found = from + index * 4
	var palette: int = _file[found + 3]
	return [_name(8, _file[found + 2]), "" if palette == 0xFF else _name(10, palette)]


func _name(table: int, index: int) -> String:
	var at: int = _at + _file.decode_u16(_at + table) + index * NdsModelDict.NAME
	return _file.slice(at, at + NdsModelDict.NAME).get_string_from_ascii()


## [constant COLOURS]: diffuse, ambient, specular, emission as 15-bit colours, then the alpha 0..31.
func colours(track: int, frame: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for index: int in 5:
		var info: int = _file.decode_u32(_records[track] + index * 4)
		var from: int = info & 0xFFFF
		if info & CONSTANT != 0:
			out.append(from)
			continue
		var pick: Vector3i = between(frame, info, info >> 16 & 0x1FFF)
		if index == 4:
			out.append((_file[_at + from + pick.x] * pick.z + _file[_at + from + pick.y] * (FULL - pick.z)) / FULL)
		else:
			out.append(_mixed(_file.decode_u16(_at + from + pick.x * 2), _file.decode_u16(_at + from + pick.y * 2), pick.z))
	return out


static func _mixed(first: int, second: int, weight: int) -> int:
	var out: int = 0
	for place: int in [0, 5, 10]:
		out |= ((first >> place & 31) * weight + (second >> place & 31) * (FULL - weight)) / FULL << place
	return out


func shown(node: int, frame: int) -> bool: ## [constant SHOWN].
	var bit: int = frame * materials.size() + node
	return _file[_at + 12 + (bit >> 3)] >> (bit & 7) & 1 != 0
