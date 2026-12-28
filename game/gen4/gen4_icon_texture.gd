class_name Gen4IconTexture
extends NdsTexture

## A party icon as the texture set of an overworld card, for the games whose cartridge has no Pokémon on the map:
## its two pictures as drawn, looking left, then the same two looking right.

const SIDE: int = 32
const ANIMATION: int = 5
const CELLS: int = 6
const BOUNCE: int = 1 ## The sequence of somebody in good health.

var _pictures: Array[PackedByteArray] = []
var _colour_table := PackedByteArray()


static func of(files: Gen4Files, number: int) -> Gen4IconTexture: ## By [method Gen4Pics.icon_number]; null for none.
	var member: int = Gen4Pics.ICON_FIRST + number
	if number <= 0 or not files.holds(&"poke_icon", member):
		return null
	var rows: PackedByteArray = files.member(&"table/icon_palettes")
	return made(Gen4Cells.open(files, &"poke_icon", member, CELLS, ANIMATION), Nds2d.palette(files.unpacked(&"poke_icon", 0)), rows[number] if number < rows.size() else 0)


static func made(cells: Gen4Cells, all_colours: PackedByteArray, row: int) -> Gen4IconTexture: ## In that row of the icons' colours.
	var out := Gen4IconTexture.new()
	out._draw(cells)
	out._colour_table.resize(1024)
	var colours_read: PackedByteArray = all_colours.slice(row * 64, row * 64 + 64)
	for at: int in range(4, colours_read.size()):
		out._colour_table[at] = colours_read[at]
	out.textures = NdsModelDict.new()
	out.textures.names = ["left", "left_up", "right", "right_up"]
	out.palettes = NdsModelDict.new()
	out.palettes.names = ["icon"]
	return out


func _draw(cells: Gen4Cells) -> void:
	for flipped: bool in [false, true]:
		for frame: Dictionary in cells.sequences[BOUNCE]["frames"].slice(0, 2):
			var drawn: Image = cells.image(int(frame["cell"]))
			var full: Image = Image.create_empty(SIDE, SIDE, false, drawn.get_format())
			full.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), cells.offset(int(frame["cell"])) + Vector2i.ONE * SIDE / 2)
			if flipped:
				full.flip_x()
			var inks: PackedByteArray = full.get_data()
			for at: int in inks.size():
				inks[at] &= 15
			_pictures.append(inks)


func by_place() -> PackedInt32Array:
	return PackedInt32Array(range(count()))


func count() -> int:
	return _pictures.size()


func format(_texture: int) -> int:
	return COLOURS_16


func size(_texture: int) -> Vector2i:
	return Vector2i(SIDE, SIDE)


func clear_zero(_texture: int) -> bool:
	return true


func indices(texture: int) -> PackedByteArray:
	return _pictures[texture]


func has_part_alpha(_texture: int) -> bool:
	return false


func colours(_palette: int, _kind: int, _clear: bool) -> PackedByteArray:
	return _colour_table.duplicate()
