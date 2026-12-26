class_name Gen4DressUpFigure
extends RefCounted
## A Pokemon with what it wears, moved, turned and stretched as one (`ov22_0225AFD4`). It stands on a [Gen4Stage] by the
## middle of its own picture.

const PICTURES: StringName = &"imageclip" ## The accessories' colours, then a picture for each.
const WHITE: int = 0x7FFF

var at := Vector2i.ZERO
var size: float = 1.0
var turn: int = 0 ## In 65536ths, clockwise.
var bare: bool = false ## Without what it wears.
var shown: bool = true
var lower: int = 0 ## How many pixels lower its picture is drawn.
var colour: int = WHITE ## The light on it, three times five bits.
var mon: Gen4Actor
var worn: Array[Gen4Actor] = []
var _stage: Gen4Stage
var _from: Array[Vector2] = [] ## Of each accessory's middle from the Pokemon's.
var _own: Array[PackedByteArray] = [] ## The Pokemon's colours and the accessories' in white light.


func _init(stage: Gen4Stage, data: GameData, photo: Gen4ContestPhoto) -> void:
	_stage = stage
	lower = Gen4Pics.height(data, photo.mon, Gen4Pics.Face.FRONT, true)
	var picture: Array = Gen4Pics.picture(data, photo.mon, Gen4Pics.Face.FRONT, true)
	_own = [picture[1], Nds2d.palette(data.gen4_files().unpacked(PICTURES, 0))]
	mon = stage.add(Gen4Actor.new(picture[0], Gen4Palette.new(Gen4Palette.ROW)))
	mon.depth = photo.depth
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	for row: Dictionary in photo.worn:
		var cells: Gen4Cells = accessory(data.gen4_files(), row["id"])
		var actor: Gen4Actor = stage.add(Gen4Actor.new(cells, colours))
		actor.depth = row["depth"]
		worn.append(actor)
		_from.append(Vector2(int(row["x"]) - photo.at.x, int(row["y"]) - photo.at.y) - Vector2(cells.offset(0)))
	light(WHITE)
	settle()


static func accessory(files: Gen4Files, id: int) -> Gen4Cells:
	var source: Dictionary = Nds2d.characters(files.unpacked(PICTURES, id + 1))
	return Gen4Cells.picture(source["pixels"], int(source["width"]) * Nds2d.TILE, int(source["height"]) * Nds2d.TILE)


func light(bits: int) -> void: ## `ov22_0225B198`
	colour = bits
	var lit: Array[Gen4Palette] = [mon.palette]
	if not worn.is_empty():
		lit.append(worn[0].palette)
	for index: int in lit.size():
		var bytes: PackedByteArray = _own[index].duplicate()
		for part: int in bytes.size():
			if part & 3 != 3:
				bytes[part] = lit_part(bytes[part] >> 3, bits >> (part & 3) * 5 & 31)
		lit[index].put(bytes)


static func lit_part(own: int, light: int) -> int: ## One of a colour's three parts as the 3D hardware shows it in that light.
	var parts: Array[int] = []
	for part: int in [own, light]:
		parts.append(part * 2 + int(part > 0))
	var out: int = ((parts[0] + 1) * (parts[1] + 1) - 1 >> 6) >> 1
	return out << 3 | out >> 2


func deepen(by: int) -> void: ## `ov22_0225B1AC`: all of it nearer.
	mon.depth += by
	for actor: Gen4Actor in worn:
		actor.depth += by


func settle() -> void: ## Shows how it stands by now.
	var stand := Transform2D(turn * TAU / 65536.0, Vector2.ONE * size, 0.0, at)
	mon.transform = stand
	mon.shown = shown
	for index: int in worn.size():
		worn[index].transform = stand * Transform2D(0.0, _from[index])
		worn[index].shown = shown and not bare


func close() -> void:
	for actor: Gen4Actor in [mon] + worn:
		_stage.remove(actor)
	worn.clear()
