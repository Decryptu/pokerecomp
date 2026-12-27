class_name NdsModelJoints
extends RefCounted

## An NSBCA: how the nodes of a model move, frame by frame at 30 Hz (`NNSi_G3dAnmCalcNsBca`). [method pose] gives what [method NdsModel.pose] takes.

const MAGIC: String = "JNT0"
const STILL: int = 1 ## In a node's tag: nothing moves, nothing in its record.
const NO_SHIFT: int = 2
const OWN_SHIFT: int = 4 ## The model's own shift, and so on.
const FIXED_SHIFT: int = 8 ## For X, the next two bits for Y and Z: one value, no track.
const NO_TURN: int = 0x40
const OWN_TURN: int = 0x80
const FIXED_TURN: int = 0x100
const NO_SCALE: int = 0x200
const OWN_SCALE: int = 0x400
const FIXED_SCALE: int = 0x800
const SMALL: int = 0x20000000 ## In a track: values of two bytes.
const PIVOT: int = 0x8000 ## In a turn's number: it is one of the three values kind.
const PIVOT_BYTES: int = 6
const TURN_BYTES: int = 10

const NOTHING_OWN: Dictionary = {"shift": Vector3.ZERO, "turn": Basis.IDENTITY, "scale": Vector3.ONE}

var frames: int = 0
var _file := PackedByteArray()
var _at: int = 0
var _nodes := PackedInt32Array()


static func parse(bytes: PackedByteArray, number: int = 0) -> NdsModelJoints: ## Null when it is another kind of file.
	var block: int = NdsModelDict.block(bytes, MAGIC)
	if block < 0:
		return null
	var list: NdsModelDict = NdsModelDict.read(bytes, block + 8)
	if number >= list.names.size():
		return null
	var out := NdsModelJoints.new()
	out._file = bytes
	out._at = block + bytes.decode_u32(list.offsets[number])
	out.frames = bytes.decode_u16(out._at + 4)
	for node: int in bytes.decode_u16(out._at + 6):
		out._nodes.append(out._at + bytes.decode_u16(out._at + 0x14 + node * 2))
	return out


func pose(model: NdsModel, frame: int) -> Dictionary: ## Node number to `{shift, turn, scale}`.
	var out: Dictionary = {}
	for index: int in mini(_nodes.size(), model.nodes.size()):
		out[index] = _node(_nodes[index], model.nodes[index], frame)
	return out


func shift(node: int, frame: int) -> Vector3: ## Where one node goes, in the model's units.
	return _node(_nodes[node], NOTHING_OWN, frame).shift


func _node(at: int, own: Dictionary, frame: int) -> Dictionary:
	var tag: int = _file.decode_u32(at)
	var shift: Vector3 = own["shift"] if tag & OWN_SHIFT != 0 else Vector3.ZERO
	var turn: Basis = own["turn"] if tag & OWN_TURN != 0 else Basis.IDENTITY
	var stretch: Vector3 = own["scale"] if tag & OWN_SCALE != 0 else Vector3.ONE
	if tag & STILL != 0:
		return NOTHING_OWN
	at += 4
	if tag & (NO_SHIFT | OWN_SHIFT) == 0:
		for axis: int in 3:
			var fixed: bool = tag & FIXED_SHIFT << axis != 0
			shift[axis] = (_file.decode_s32(at) * NdsModel.FX) if fixed else _number(at, frame, 1)
			at += 4 if fixed else 8
	if tag & (NO_TURN | OWN_TURN) == 0:
		turn = _turn(_file.decode_u32(at)) if tag & FIXED_TURN != 0 else _turning(at, frame)
		at += 4 if tag & FIXED_TURN != 0 else 8
	if tag & (NO_SCALE | OWN_SCALE) == 0:
		for axis: int in 3:
			stretch[axis] = (_file.decode_s32(at) * NdsModel.FX) if tag & FIXED_SCALE << axis != 0 else _number(at, frame, 2)
			at += 8
	return {"shift": shift, "turn": turn, "scale": stretch}


## A track's value; scales are stored in twos, [param stride], each with its inverse.
func _number(at: int, frame: int, stride: int) -> float:
	var info: int = _file.decode_u32(at)
	var from: int = _at + _file.decode_u32(at + 4)
	var pick: Vector3i = NdsModelAnimation.between(frame, info, info >> 16 & 0x1FFF)
	var size: int = stride * (2 if info & SMALL != 0 else 4)
	var first: int = _file.decode_s16(from + pick.x * size) if info & SMALL != 0 else _file.decode_s32(from + pick.x * size)
	var second: int = _file.decode_s16(from + pick.y * size) if info & SMALL != 0 else _file.decode_s32(from + pick.y * size)
	return (first * pick.z + second * (NdsModelAnimation.FULL - pick.z)) / float(NdsModelAnimation.FULL) * NdsModel.FX


func _turning(at: int, frame: int) -> Basis:
	var info: int = _file.decode_u32(at)
	var from: int = _at + _file.decode_u32(at + 4)
	var pick: Vector3i = NdsModelAnimation.between(frame, info, info >> 16 & 0x1FFF)
	var first: Basis = _turn(_file.decode_u16(from + pick.x * 2))
	if pick.z == NdsModelAnimation.FULL:
		return first
	var second: Basis = _turn(_file.decode_u16(from + pick.y * 2))
	var share: float = pick.z / float(NdsModelAnimation.FULL)
	var across: Vector3 = second.x.lerp(first.x, share).normalized()
	var up: Vector3 = second.y.lerp(first.y, share).normalized()
	return Basis(across, up, across.cross(up))


## `getRotDataByIdx_`: a pivot record, or five numbers whose low bits make a sixth; the third row is what the first two leave.
func _turn(number: int) -> Basis:
	if number & PIVOT != 0:
		var record: int = _at + _file.decode_u32(_at + 12) + (number & PIVOT - 1) * PIVOT_BYTES
		var flags: int = _file.decode_u16(record)
		return NdsModel.pivot(flags & 15, _file.decode_s16(record + 2) * NdsModel.FX, _file.decode_s16(record + 4) * NdsModel.FX, flags >> 4)
	var at: int = _at + _file.decode_u32(_at + 16) + (number & PIVOT - 1) * TURN_BYTES
	var cells: Array[int] = []
	for index: int in 5:
		cells.append(_file.decode_s16(at + index * 2))
	var sixth: int = (cells[4] & 7) << 12 | (cells[0] & 7) << 9 | (cells[1] & 7) << 6 | (cells[2] & 7) << 3 | cells[3] & 7
	sixth = (sixth & 0x1FFF ^ 0x1000) - 0x1000
	var across: Vector3 = Vector3(cells[0] >> 3, cells[1] >> 3, cells[2] >> 3) * NdsModel.FX
	var up: Vector3 = Vector3(cells[3] >> 3, cells[4] >> 3, sixth) * NdsModel.FX
	return Basis(across, up, across.cross(up))
