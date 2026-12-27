class_name Gen5Plate
extends RefCounted
## What is drawn over a texture of a model (`G3DTextDraw_CreateResource`): `{pixels, words}`, colour numbers and the colours, empty where its own stay.

const PALETTE: int = 0x28 ## Where a palette file has its colours.
const PALETTE_BYTES: int = 32
const ROWS: int = 2


static func lettered(font: Gen4Font, text: String, tiles: int, inks: Vector2i, at: Vector2i, words: PackedByteArray = []) -> Dictionary:
	var plate := Gen4Window.new(Vector2i(tiles, ROWS))
	plate.colours(inks.x, inks.y, 0)
	plate.write(font, text, at.x, at.y)
	var out: Dictionary = {"pixels": plate.pixels, "words": words}
	plate.free()
	return out


## [param part] and [param across], how many a row has, in tiles; [param members]: the picture and its colours.
static func pictured(files: Gen4Files, archive: StringName, members: Vector2i, across: int, part: Rect2i, row: int = 0) -> Dictionary:
	var whole: Image = Nds2d.tiles_to_image(Nds2d.characters(files.unpacked(archive, members.x))["pixels"], across)
	var words: PackedByteArray = files.unpacked(archive, members.y).slice(PALETTE + row * PALETTE_BYTES, PALETTE + (row + 1) * PALETTE_BYTES)
	return {"pixels": whole.get_region(Rect2i(part.position * Nds2d.TILE, part.size * Nds2d.TILE)), "words": words}
