class_name Gen4Land
extends RefCounted

## A `land_data` member: one 32 by 32 tile block's attributes, props, model and height plates.

const SIDE: int = 32
const HEADER: int = 16
const SOUND_MARK: int = 0x1234 ## HeartGold puts a run of sound plates before the sections.
const PROP_SIZE: int = 48
const COLLISION: int = 0x8000
const FX: float = 4096.0

var attributes := PackedInt32Array() ## `row * 32 + column`: behaviour in the low byte, [constant COLLISION] on top.
var props: Array[Dictionary] = [] ## `{model, position, rotation, scale}` in the block's own units, 16 a tile, from its centre.
var model := PackedByteArray() ## An NSBMD.
var plates := PackedByteArray() ## The `BDHC` run.
var sounds := PackedByteArray()


static func parse(bytes: PackedByteArray) -> Gen4Land:
	var out := Gen4Land.new()
	if bytes.size() < HEADER:
		return out
	var at: int = HEADER
	if bytes.decode_u16(at) == SOUND_MARK:
		var length: int = bytes.decode_u16(at + 2)
		out.sounds = bytes.slice(at + 4, at + 4 + length)
		at += 4 + length
	var runs: Array[PackedByteArray] = []
	for section: int in 4:
		var size: int = bytes.decode_u32(section * 4)
		runs.append(bytes.slice(at, at + size))
		at += size
	for index: int in runs[0].size() / 2:
		out.attributes.append(runs[0].decode_u16(index * 2))
	for index: int in runs[1].size() / PROP_SIZE:
		out.props.append(_prop(runs[1], index * PROP_SIZE))
	out.model = runs[2]
	out.plates = runs[3]
	return out


static func _prop(bytes: PackedByteArray, at: int) -> Dictionary:
	return {
		"model": bytes.decode_u32(at), "position": _vector(bytes, at + 4),
		"rotation": Vector3i(bytes.decode_u16(at + 16), bytes.decode_u16(at + 20), bytes.decode_u16(at + 24)), "scale": _vector(bytes, at + 28),
	}


static func _vector(bytes: PackedByteArray, at: int) -> Vector3:
	return Vector3(bytes.decode_s32(at), bytes.decode_s32(at + 4), bytes.decode_s32(at + 8)) / FX


func behaviour(x: int, z: int) -> int:
	return attributes[z * SIDE + x] & 0xFF if attributes.size() == SIDE * SIDE else 0


func blocked(x: int, z: int) -> bool:
	return attributes.size() != SIDE * SIDE or attributes[z * SIDE + x] & COLLISION != 0
