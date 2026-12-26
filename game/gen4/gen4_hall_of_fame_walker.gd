class_name Gen4HallOfFameWalker
extends RefCounted

## A Pokémon as it follows on Johto's maps, in the cells that HeartGold's pages for Champions have for one
## (`RegisterHallOfFame_IndivMonsScene_SetMon3dSpriteTex`).

const FIRST: int = 297 ## `mmodel` member of the first Pokémon that follows.
const SMALL: int = 32
const FILES: int = 3 ## Characters, cells and sequences, those for the big ones after those for the small.
const SIDEWAYS: Array[int] = [98, 99] ## Krabby and Kingler walk another way.


static func sideways(mon: Dictionary) -> bool:
	return SIDEWAYS.has(int(mon["species"]))


static func of(data: GameData, mon: Dictionary, archive: StringName, member: int, frames: Array) -> Array: ## `[cells, colours]`, with [param frames] of its picture for characters.
	var files: Gen4Files = data.gen4_files()
	var textures: NdsTexture = NdsTexture.open(files.member(&"mmodel", FIRST + Gen4FieldFollower.picture(data, mon)))
	var first: int = member + (FILES if textures.size(0).x > SMALL else 0)
	var cells: Gen4Cells = Gen4Cells.open(files, archive, first, first + 1, first + 2)
	var pixels := PackedByteArray()
	for frame: int in frames:
		var size: Vector2i = textures.size(frame)
		pixels.append_array(Nds2d.image_to_tiles(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, textures.indices(frame))))
	cells.pixels = pixels
	return [cells, textures.colours(int(Gen4Mon.is_shiny(mon)), textures.format(0), true)]
