class_name Gen5LandPatches
extends RefCounted
## Pieces of ground with their buildings (`land_patches`) laid over a zone's own (`FIELD_LAND_DATA_PATCH_OverWriteAttr`): Black City,
## White Forest and Join Avenue are not the same for everyone.
## A spot is `{patch, at, size, from, props}`: the patch's number, the tile of the zone it goes to, how much of it, from
## which of its own tiles on, and whether its buildings come along.

const PATCHES: StringName = &"land_patches"
const LANDS: StringName = &"land_data"
const SQUARE: int = 24 ## Bytes of a tile of such ground, after its width and height.
const SIZE_AT: int = 4
const UNIT: int = 16
const CHUNK: int = Gen4FieldGround.SIDE

static var _untouched: Dictionary = {} ## Lands as they were, by the pack and their number.


static func lay(files: Gen4Files, matrix: Gen4Matrix, spots: Array[Dictionary]) -> void: ## As if the cartridge had them so.
	for z: int in matrix.height:
		for x: int in matrix.width:
			var member: int = matrix.land(x, z)
			if member < 0:
				continue
			var key: Array = [files.get_instance_id(), member]
			var bytes: PackedByteArray = _untouched.get_or_add(key, files.member(LANDS, member))
			files.replace(LANDS, member, _built(files, bytes, Rect2i(x * CHUNK, z * CHUNK, CHUNK, CHUNK), spots))


static func _built(files: Gen4Files, land: PackedByteArray, chunk: Rect2i, spots: Array[Dictionary]) -> PackedByteArray:
	var ground: int = land.decode_u32(8)
	var models: int = land.decode_u32(12)
	var out: PackedByteArray = land.duplicate()
	var props := PackedByteArray()
	for spot: Dictionary in spots:
		var part: Rect2i = chunk.intersection(Rect2i(spot.at, spot.size))
		if not part.has_area():
			continue
		var patch: PackedByteArray = files.member(PATCHES, spot.patch)
		out = _paved(out, ground, patch, Rect2i(spot.from + part.position - spot.at, part.size), part.position - chunk.position)
		if spot.props and chunk.has_point(spot.at):
			props.append_array(_moved(patch, spot.at - chunk.position))
	var before: PackedByteArray = land.slice(models, land.decode_u32(16))
	before.encode_u32(0, before.decode_u32(0) + props.size() / Gen5Land.PROP_ROW)
	out = out.slice(0, models) + before + props
	out.encode_u32(16, out.size())
	return out


static func _paved(land: PackedByteArray, ground: int, patch: PackedByteArray, from: Rect2i, to: Vector2i) -> PackedByteArray:
	var source: int = patch.decode_u16(0)
	for row: int in from.size.y:
		var read: int = source + SIZE_AT + (from.position.x + (from.position.y + row) * patch.decode_u16(source)) * SQUARE
		var write: int = ground + SIZE_AT + (to.x + (to.y + row) * land.decode_u16(ground)) * SQUARE
		for at: int in range(0, from.size.x * SQUARE, 8):
			land.encode_s64(write + at, patch.decode_s64(read + at))
	return land


static func _moved(patch: PackedByteArray, by: Vector2i) -> PackedByteArray:
	var from: int = patch.decode_u16(2)
	var out: PackedByteArray = patch.slice(from + 4, from + 4 + patch.decode_u32(from) * Gen5Land.PROP_ROW)
	for at: int in range(0, out.size(), Gen5Land.PROP_ROW):
		out.encode_s32(at, out.decode_s32(at) + by.x * UNIT * Gen4Object.UNIT)
		out.encode_s32(at + 8, out.decode_s32(at + 8) - by.y * UNIT * Gen4Object.UNIT)
	return out
