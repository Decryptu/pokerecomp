class_name NdsModelList
extends RefCounted

## One shape's display list as triangles. Positions stay in the file's 1/4096 units and texture coordinates in sixteenths of a texel, so whole runs
## can be moved by one matrix afterwards. A vertex's shade is four half floats in one integer: a normal or a colour from 0 to 31, then the material's
## row doubled, plus one when the first three are a normal to light.

const RESTORE: int = 0x14
const SCALE: int = 0x1B
const COLOUR: int = 0x20
const NORMAL: int = 0x21
const TEXEL: int = 0x22
const WIDE: int = 0x23
const NARROW: int = 0x24
const FLAT_Z: int = 0x25
const FLAT_Y: int = 0x26
const FLAT_X: int = 0x27
const MOVED: int = 0x28
const BEGIN: int = 0x40
const END: int = 0x41
const TRIANGLES: int = 0
const QUADS: int = 1
const TRIANGLE_STRIP: int = 2
const SHADE_ROW: int = 48 ## Where the row sits in a shade.
const FROM_ROW: int = -1 ## In place of a material's colour: whatever its row has when it is drawn.

static var _normals := PackedInt64Array() ## The half float of each 10-bit normal component.
static var _shades := PackedInt64Array() ## And of 0 to 31.

var places := PackedVector3Array()
var texels := PackedVector2Array()
var shades := PackedInt64Array()
var corners := PackedInt32Array()
var runs: Array[Dictionary] = [] ## `{from, slot, scale}`: the vertices from there on use that stack slot, -1 for the current matrix.
var _file: PackedByteArray
var _turns: Array[Basis] = []
var _half_scratch := PackedByteArray([0, 0, 0, 0, 0, 0])


static func half(value: float) -> int:
	var out := PackedByteArray([0, 0])
	out.encode_half(0, value)
	return out.decode_u16(0)


static func shade(colour: int) -> int: ## A 15-bit colour as the first three parts of a shade.
	return _shades[colour & 31] | _shades[colour >> 5 & 31] << 16 | _shades[colour >> 10 & 31] << 32


static func prepare() -> void: ## Fills the shared tables; call it before threads decode.
	if not _shades.is_empty():
		return
	var normals := PackedInt64Array()
	for value: int in 1024:
		normals.append(half(((value ^ 512) - 512) / 512.0))
	_normals = normals
	var shades_made := PackedInt64Array()
	for value: int in 32:
		shades_made.append(half(value))
	_shades = shades_made


## [param turns] is one rotation a stack slot for the normals, the current matrix' last; empty when none turns.
func decode(file: PackedByteArray, at: int, size: int, row: int, colour: int, turns: Array[Basis] = []) -> void:
	_file = file
	_turns = turns
	runs.append({"from": 0, "slot": -1, "scale": Vector3.ONE})
	_walk(at, mini(at + size, file.size()), half(row * 2) << SHADE_ROW, half(row * 2 + 1) << SHADE_ROW, colour)


func _walk(at: int, last: int, plain: int, lit: int, colour: int) -> void:
	var file: PackedByteArray = _file
	var texel := Vector2.ZERO
	var now: int = (half(FROM_ROW) if colour == FROM_ROW else shade(colour)) | plain
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var kind: int = 0
	var first: int = 0
	while at < last:
		var packed: int = file.decode_u32(at)
		at += 4
		while packed != 0:
			var command: int = packed & 0xFF
			packed >>= 8
			match command:
				TEXEL:
					texel = Vector2(file.decode_s16(at), file.decode_s16(at + 2))
				FLAT_Z:
					x = file.decode_s16(at)
					y = file.decode_s16(at + 2)
				FLAT_Y:
					x = file.decode_s16(at)
					z = file.decode_s16(at + 2)
				FLAT_X:
					y = file.decode_s16(at)
					z = file.decode_s16(at + 2)
				NORMAL:
					var word: int = file.decode_u32(at)
					if _turns.is_empty():
						now = _normals[word & 1023] | _normals[word >> 10 & 1023] << 16 | _normals[word >> 20 & 1023] << 32 | lit
					else:
						now = _turned(word) | lit
				COLOUR:
					now = shade(file.decode_u32(at)) | plain
				NARROW, MOVED:
					var word: int = file.decode_u32(at)
					var keep: float = 0.0 if command == NARROW else 1.0
					var unit: float = 64.0 - 63.0 * keep
					x = x * keep + (((word & 1023) ^ 512) - 512) * unit
					y = y * keep + (((word >> 10 & 1023) ^ 512) - 512) * unit
					z = z * keep + (((word >> 20 & 1023) ^ 512) - 512) * unit
				WIDE:
					x = file.decode_s16(at)
					y = file.decode_s16(at + 2)
					z = file.decode_s16(at + 4)
					at += 4
				BEGIN:
					kind = file.decode_u32(at) & 3
					first = places.size()
				END:
					_join(kind, first)
					continue
				RESTORE, SCALE:
					at += _place(command, at)
				_:
					continue
			at += 4
			if command >= WIDE and command <= MOVED:
				places.append(Vector3(x, y, z))
				texels.append(texel)
				shades.append(now)


func _place(command: int, at: int) -> int: ## How much longer than one word it is.
	if command == RESTORE:
		_switch(_file.decode_u32(at) & 31, Vector3.ONE)
		return 0
	_switch(int(runs[-1]["slot"]), runs[-1]["scale"] * Vector3(_file.decode_s32(at), _file.decode_s32(at + 4), _file.decode_s32(at + 8)) * NdsModel.FX)
	return 8


func _switch(slot: int, scale: Vector3) -> void:
	if runs[-1]["from"] == places.size():
		runs.pop_back()
	runs.append({"from": places.size(), "slot": slot, "scale": scale})


func _turned(word: int) -> int:
	var normal := Vector3((word & 1023 ^ 512) - 512, (word >> 10 & 1023 ^ 512) - 512, (word >> 20 & 1023 ^ 512) - 512) / 512.0
	var out: Vector3 = _turns[int(runs[-1]["slot"])] * normal
	_half_scratch.encode_half(0, out.x)
	_half_scratch.encode_half(2, out.y)
	_half_scratch.encode_half(4, out.z)
	return _half_scratch.decode_u16(0) | _half_scratch.decode_u16(2) << 16 | _half_scratch.decode_u16(4) << 32


func _join(kind: int, first: int) -> void: ## The vertices since the last `BEGIN` as triangles.
	var count: int = places.size() - first
	var write: int = corners.size()
	match kind:
		TRIANGLES:
			if count < 3:
				return
			@warning_ignore("integer_division")
			corners.resize(write + (count / 3) * 3)
			for at: int in range(first, first + count - 2, 3):
				corners[write] = at
				corners[write + 1] = at + 1
				corners[write + 2] = at + 2
				write += 3
		QUADS:
			if count < 4:
				return
			@warning_ignore("integer_division")
			corners.resize(write + (count / 4) * 6)
			for at: int in range(first, first + count - 3, 4):
				corners[write] = at
				corners[write + 1] = at + 1
				corners[write + 2] = at + 2
				corners[write + 3] = at
				corners[write + 4] = at + 2
				corners[write + 5] = at + 3
				write += 6
		TRIANGLE_STRIP:
			if count < 3:
				return
			corners.resize(write + (count - 2) * 3)
			for step: int in count - 2:
				var at: int = first + step
				if step & 1 == 0:
					corners[write] = at
					corners[write + 1] = at + 1
				else:
					corners[write] = at + 1
					corners[write + 1] = at
				corners[write + 2] = at + 2
				write += 3
		_:
			if count < 4:
				return
			@warning_ignore("integer_division")
			corners.resize(write + ((count - 2) / 2) * 6)
			for at: int in range(first, first + count - 3, 2):
				corners[write] = at
				corners[write + 1] = at + 1
				corners[write + 2] = at + 3
				corners[write + 3] = at
				corners[write + 4] = at + 3
				corners[write + 5] = at + 2
				write += 6
