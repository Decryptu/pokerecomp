class_name Gen5Rig
extends RefCounted

## A Generation 5 sprite made of parts (`MultiCellSprite`): one sheet of indices, the rectangles its
## cells cut from it, and the motions of its parts and of the whole. Every [Gen5Puppet] of it shares one.

const FX: float = 4096.0
const UNIT: float = 256.0 ## What a place in the file counts a pixel for.
const CELL: int = 48 ## Bytes of a cell: two rectangles of six numbers, the second being its eyes.
const NONE: int = 0xFF ## No animation to rest in.

var sheet: Image ## R8.
var colours := PackedByteArray() ## Sixteen, as [method Nds2d.palette] gives them.
var cells: Array[Array] = [] ## Rows of `[place, source, whether they are eyes]`, the one in front first.
var motions: Array[Dictionary] = [] ## The parts'.
var bodies: Array[Dictionary] = []
var acts: Array[Dictionary] = [] ## The whole's.
var size := Vector2i.ZERO
var middle := Vector2i.ZERO ## Of the picture, from where it stands.
var stops: int = 0 ## `stopCellFlags`: the parts some moves keep still.
var resting: PackedInt32Array = [] ## The nodes that go on while the rest of it waits between two rounds.
var rests: bool = false
var _texture: ImageTexture


static func from_bytes(characters: PackedByteArray, motion: PackedByteArray, body: PackedByteArray, act: PackedByteArray, info: PackedByteArray, palette: PackedByteArray) -> Gen5Rig:
	var out := Gen5Rig.new()
	var drawn: Dictionary = Nds2d.characters(characters)
	var wide: int = maxi(int(drawn["width"]), 1) * Nds2d.TILE
	var pixels: PackedByteArray = drawn["pixels"]
	out.sheet = Image.create_from_data(wide, maxi(pixels.size() / wide, 1), false, Image.FORMAT_R8, pixels if pixels.size() >= wide else _blank(wide))
	out.motions = Nds2d.frames(motion)
	out.bodies = Nds2d.bodies(body)
	out.acts = Nds2d.frames(act)
	out.colours = Nds2d.palette(palette)
	out._read(info)
	return out


static func _blank(count: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(count)
	return out


func _read(info: PackedByteArray) -> void:
	if info.size() < 12:
		return
	var count: int = info.decode_u32(0)
	size = Vector2i(info.decode_u16(4), info.decode_u16(6))
	middle = Vector2i(info.decode_s16(8), info.decode_s16(10))
	for index: int in count:
		var at: int = 12 + index * CELL
		var list: Array = []
		for part: int in [at + CELL / 2, at]:
			if info.decode_s32(part + 8) != 0:
				list.append(_part(info, part, part != at))
		cells.append(list)
	_make_room()
	var tail: int = 12 + count * CELL
	if tail + 1 < info.size():
		rests = info[tail] != NONE
		stops = info[tail + 1]
		for at: int in range(tail + 2, mini(tail + 2 + info[tail], info.size()) if rests else 0):
			resting.append(info[at])


func _make_room() -> void: ## Black's Hydreigon has a part that ends below its picture.
	var tall: int = sheet.get_height()
	for part: Array in cells.reduce(func(all: Array, list: Array) -> Array: return all + list, []):
		tall = maxi(tall, ceili((part[1] as Rect2).end.y))
	if tall > sheet.get_height():
		sheet.crop(sheet.get_width(), tall)


static func _part(info: PackedByteArray, at: int, eyes: bool) -> Array:
	var extent := Vector2(info.decode_s32(at + 8), info.decode_s32(at + 12)) / FX
	return [
		Rect2(Vector2(info.decode_s32(at), -info.decode_s32(at + 4)) / UNIT, extent),
		Rect2(Vector2(info.decode_s32(at + 16), info.decode_s32(at + 20)) / FX, extent), eyes,
	]


func texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(sheet)
	return _texture
