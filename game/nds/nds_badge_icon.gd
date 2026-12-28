class_name NdsBadgeIcon
extends RefCounted
## A badge as small as a Pokémon's icon, for a mod's pages and notices.

const ARCHIVE: StringName = &"trainer_case"
const SIZE: int = 32
const PARTS: Dictionary[StringName, Array] = { ## Characters, cells and their motions, the first colours, and files from a badge's to the next.
	&"diamond": [28, 37, 39, 13, 1],
	&"platinum": [33, 44, 46, 16, 1],
	&"heartgold": [46, 58, 59, 30, 0],
	Gen5Layout.FIRST: [27, 45, 47, 2, 0],
	Gen5Layout.SECOND: [31, 52, 54, 4, 0],
}


static func of(data: GameData, number: int) -> Array: ## `[one picture about its middle, its sixteen colours]`, empty for a badge that the game has none of.
	var parts: Array = PARTS[Gen4Layout.FAMILIES.get(data.id, Gen5Layout.FAMILIES.get(data.id))]
	var files: Gen4Files = data.gen4_files()
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, parts[0], parts[1], parts[2])
	if number < 0 or number >= cells.sequences.size():
		return []
	var whole: Image = cells.image(cells.sequences[number]["frames"][0]["cell"])
	if whole == null:
		return []
	var row: int = 0 if int(parts[4]) > 0 else Array(whole.get_data()).max() / Gen4Palette.ROW
	var from: int = row * Gen4Palette.ROW * 4
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, int(parts[3]) + int(parts[4]) * number)).slice(from, from + Gen4Palette.ROW * 4)
	return [_small(whole, colours), colours]


static func put(surface: Gen4Surface, data: GameData, number: int, at: Vector2i, row: int) -> Gen4Sprite: ## Null without a picture.
	var look: Array = of(data, number)
	if look.is_empty():
		return null
	surface.sprite_colours.put(look[1], row * Gen4Palette.ROW)
	var out: Gen4Sprite = surface.sprite(look[0], 0, at)
	out.row = row
	return out


static func _small(whole: Image, colours: PackedByteArray) -> Gen4Cells: ## In its own colours, each the nearest to what it covers.
	var own: Array = range(Gen4Palette.ROW).map(func(index: int) -> Color:
		return Color8(colours[index * 4], colours[index * 4 + 1], colours[index * 4 + 2], 255 if index > 0 else 0))
	var pixels: PackedByteArray = whole.get_data()
	var painted: Image = Image.create_empty(whole.get_width(), whole.get_height(), false, Image.FORMAT_RGBA8)
	for index: int in pixels.size():
		painted.set_pixel(index % whole.get_width(), index / whole.get_width(), own[pixels[index] % Gen4Palette.ROW])
	painted = painted.get_region(painted.get_used_rect())
	var size: Vector2i = painted.get_size()
	if maxi(size.x, size.y) > SIZE:
		size = size * SIZE / maxi(size.x, size.y)
		painted.fix_alpha_edges()
		painted.resize(size.x, size.y, Image.INTERPOLATE_TRILINEAR)
	var out := PackedByteArray()
	for index: int in size.x * size.y:
		out.append(_nearest(painted.get_pixel(index % size.x, index / size.x), own))
	return Gen4Cells.picture(out, size.x, size.y)


static func _nearest(seen: Color, own: Array) -> int:
	var out: int = 0
	var least: float = INF
	for number: int in range(1, own.size()) if seen.a >= 0.5 else []:
		var apart: float = Vector3(seen.r - own[number].r, seen.g - own[number].g, seen.b - own[number].b).length_squared()
		if apart < least:
			least = apart
			out = number
	return out
