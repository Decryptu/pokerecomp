class_name Gen5Rig
extends RefCounted

## A Generation 5 sprite made of parts (`MultiCellSprite`): one sheet of indices, the rectangles its
## cells cut from it, and the motions of its parts and of the whole. Every [Gen5Puppet] of it shares one.

const FX: float = 4096.0
const UNIT: float = 256.0 ## What a place in the file counts a pixel for.
const CELL: int = 48 ## Bytes of a cell: two rectangles of six numbers, the second being its eyes.
const MARKED_HEAD: int = 4 ## The file of a Musical's Pokémon: only a count,
const MARKS: int = 8 ## then in each cell the numbers of its marks,
const MARK: int = 20 ## and last a row for each of them.
const MARK_TURN: int = 0x800
const NONE: int = 0xFF ## No animation to rest in.
const STILL_TIME: int = 60 ## Of a round in which nothing moves.
const STANDS_BELOW: int = 4 ## Pixels from its place to its last line, as with most.

var sheet: Image ## R8.
var colours := PackedByteArray() ## Sixteen, as [method Nds2d.palette] gives them.
var cells: Array[Array] = [] ## Rows of `[place, source, whether they are eyes]`, the one in front first.
var motions: Array[Dictionary] = [] ## The parts'.
var bodies: Array[Dictionary] = []
var acts: Array[Dictionary] = [] ## The whole's.
var size := Vector2i.ZERO
var middle := Vector2i.ZERO ## Of the picture, from where it stands.
var marks: Array[Array] = [] ## Of each cell, where a costume hangs on it: rows of `[kind, place, turn]`.
var stops: int = 0 ## `stopCellFlags`: the parts some moves keep still.
var resting: PackedInt32Array = [] ## The nodes that go on while the rest of it waits between two rounds.
var rests: bool = false
var _texture: ImageTexture


static func from_bytes(characters: PackedByteArray, motion: PackedByteArray, body: PackedByteArray, act: PackedByteArray, info: PackedByteArray, palette: PackedByteArray, marked: bool = false) -> Gen5Rig:
	var out := Gen5Rig.new()
	var drawn: Dictionary = Nds2d.characters(characters)
	var wide: int = maxi(int(drawn["width"]), 1) * Nds2d.TILE
	var pixels: PackedByteArray = drawn["pixels"]
	out.sheet = Image.create_from_data(wide, maxi(pixels.size() / wide, 1), false, Image.FORMAT_R8, pixels if pixels.size() >= wide else _blank(wide))
	out.motions = Nds2d.frames(motion)
	out.bodies = Nds2d.bodies(body)
	out.acts = Nds2d.frames(act)
	out.colours = Nds2d.palette(palette)
	if marked:
		out._read_marked(info)
	else:
		out._read(info)
	return out


static func whole(picture: Image, palette: PackedByteArray) -> Gen5Rig: ## One still picture, that stands on its last line.
	var out := Gen5Rig.new()
	var extent: Vector2i = picture.get_size()
	var still: Dictionary = {"mode": 1, "loop": 0, "frames": [{"cell": 0, "time": STILL_TIME, "x": 0, "y": 0, "turn": 0, "scale_x": 1.0, "scale_y": 1.0}]}
	out.sheet = picture
	out.colours = Nds2d.palette(palette)
	out.motions = [still]
	out.bodies = [{"tracks": 1, "nodes": [{"track": 0, "sequence": 0, "x": 0, "y": 0, "goes_on": false}]}]
	out.acts = [still]
	out.size = PokeContentArt.used(picture).size
	out.middle = Vector2i(0, STANDS_BELOW)
	out.cells = [[[Rect2(-extent.x / 2.0, STANDS_BELOW - extent.y, extent.x, extent.y), Rect2(Vector2.ZERO, extent), false]]]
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
		cells.append(_cell(info, 12 + index * CELL))
	_make_room()
	var tail: int = 12 + count * CELL
	if tail + 1 < info.size():
		rests = info[tail] != NONE
		stops = info[tail + 1]
		for at: int in range(tail + 2, mini(tail + 2 + info[tail], info.size()) if rests else 0):
			resting.append(info[at])


func _read_marked(info: PackedByteArray) -> void:
	var count: int = info.decode_u32(0)
	var table: int = MARKED_HEAD + count * (CELL + MARKS)
	for index: int in count:
		var at: int = MARKED_HEAD + index * (CELL + MARKS)
		cells.append(_cell(info, at))
		var numbers: Array = Array(info.slice(at + CELL, at + CELL + MARKS))
		marks.append(numbers.slice(0, numbers.find(NONE) if NONE in numbers else MARKS).map(func(number: int) -> Array:
			var row: int = table + number * MARK
			return [info.decode_u32(row + 4), Vector2(info.decode_s32(row + 8), info.decode_s32(row + 12)), info.decode_u32(row + 16) * MARK_TURN]))
	_make_room()


static func _cell(info: PackedByteArray, at: int) -> Array:
	return [at + CELL / 2, at].filter(func(part: int) -> bool: return info.decode_s32(part + 8) != 0).map(func(part: int) -> Array: return _part(info, part, part != at))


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
