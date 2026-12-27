class_name Gen4Cells
extends RefCounted

## A sprite's characters, cells and animations, each cell drawn once to an indexed picture that
## every sprite showing it shares.

var pixels := PackedByteArray()
var deep: bool = false
var across: int = 0 ## Tiles to a row when the characters are laid out as a picture.
var shift: int = 0 ## Tile numbers count 1, 2, 4 or 8 tiles.
var cells: Array = []
var sources := PackedInt32Array() ## Where each cell's characters begin, in bytes, if they do not share them.
var sequences: Array[Dictionary] = []
var _drawn: Dictionary = {}


static func open(files: Gen4Files, archive: StringName, characters: int, cell: int, animation: int = -1) -> Gen4Cells:
	return from_bytes(files.unpacked(archive, characters), files.unpacked(archive, cell), files.unpacked(archive, animation) if animation >= 0 else PackedByteArray())


static func from_bytes(characters: PackedByteArray, cell: PackedByteArray, animation: PackedByteArray) -> Gen4Cells:
	var out := Gen4Cells.new()
	out.use_characters(characters)
	var bank: Dictionary = Nds2d.cells(cell)
	out.cells = bank["cells"]
	out.sources = bank["sources"]
	var mapping: int = bank["mapping"]
	out.shift = mapping if mapping < 4 else 0
	if mapping == 4 or out.across > 0 and not _one_dimensional(characters):
		out.shift = 0
	else:
		out.across = 0
	out.sequences = Nds2d.frames(animation)
	return out


static func _one_dimensional(characters: PackedByteArray) -> bool:
	return characters.size() >= 0x24 and characters.decode_u32(0x20) & 0x10 != 0


static func picture(source: PackedByteArray, wide: int, tall: int) -> Gen4Cells: ## One cell of [param source] pixels, row by row, about its own middle.
	return pictures([source], wide, tall)


static func pictures(sources: Array[PackedByteArray], wide: int, tall: int) -> Gen4Cells:
	var out := Gen4Cells.new()
	for index: int in sources.size():
		out.cells.append([])
		out._drawn[index] = [Image.create_from_data(wide, tall, false, Image.FORMAT_R8, sources[index]), Vector2i(-wide / 2, -tall / 2)]
	return out


func with_picture(cell: int, picture: Image) -> Gen4Cells: ## One cell, standing where [param cell] does.
	var out := Gen4Cells.new()
	out.cells.append([])
	out._drawn[0] = [picture, offset(cell)]
	return out


func one_row() -> Gen4Cells: ## For sprites whose own palette number takes the place of their cells' (`Sprite_SetPaletteOverride`), not added to them.
	for objects: Array in cells:
		for object: Dictionary in objects:
			object["palette"] = 0
	_drawn.clear()
	return self


func use_characters(file: PackedByteArray) -> void:
	var source: Dictionary = Nds2d.characters(file)
	pixels = source["pixels"]
	deep = source["deep"]
	across = source["width"]
	_drawn.clear()


func paint(cell: int, picture: Image) -> void: ## Puts [param picture], of indices, in the place of its characters.
	var spots: Dictionary = places(cell)
	for tile: int in spots:
		var from: PackedByteArray = picture.get_region(Rect2i(spots[tile], Vector2i(Nds2d.TILE, Nds2d.TILE))).get_data()
		pixels.resize(maxi(pixels.size(), (tile + 1) * Nds2d.TILE_PIXELS))
		for index: int in from.size():
			pixels[tile * Nds2d.TILE_PIXELS + index] = from[index]
	_drawn.clear()


func image(cell: int) -> Image: ## Null for a cell with nothing in it.
	return _cell(cell)[0]


func offset(cell: int) -> Vector2i: ## Of that picture's corner from the sprite's position.
	return _cell(cell)[1]


func places(cell: int) -> Dictionary: ## Each tile number's corner in [method image], for pictures drawn over tile by tile.
	var out: Dictionary = {}
	for row: Dictionary in cells[cell]:
		var extent: Vector2i = row["size"]
		var corner: Vector2i = _corner(row) - offset(cell)
		for index: int in extent.x * extent.y / Nds2d.TILE_PIXELS:
			out[(int(row["tile"]) << shift) + index] = corner + Vector2i(index % (extent.x / Nds2d.TILE), index / (extent.x / Nds2d.TILE)) * Nds2d.TILE
	return out


func _cell(cell: int) -> Array:
	if not _drawn.has(cell):
		_drawn[cell] = _draw(cells[cell] if cell < cells.size() else [], sources[cell] * (1 if deep else 2) if cell < sources.size() else 0)
	return _drawn[cell]


func _draw(objects: Array, start: int) -> Array:
	var bounds := Rect2i()
	var shown: Array = objects.filter(func(row: Dictionary) -> bool: return not row["hidden"])
	for row: Dictionary in shown:
		var part := Rect2i(_corner(row), row["size"])
		bounds = part if bounds.size == Vector2i.ZERO else bounds.merge(part)
	if bounds.size == Vector2i.ZERO:
		return [null, Vector2i.ZERO]
	var out := PackedByteArray()
	out.resize(bounds.size.x * bounds.size.y)
	for index: int in range(shown.size() - 1, -1, -1):
		_draw_object(shown[index], out, bounds, start)
	return [Image.create_from_data(bounds.size.x, bounds.size.y, false, Image.FORMAT_R8, out), bounds.position]


func objects(cell: int) -> Array: ## Where each is about the sprite's position, the one behind first; a mirrored one has a negative size.
	var all: Array = cells[cell].filter(func(row: Dictionary) -> bool: return not row["hidden"]).map(func(row: Dictionary) -> Rect2i:
		return Rect2i(_corner(row), row["size"] * Vector2i(-1 if row["flip_x"] else 1, -1 if row["flip_y"] else 1)))
	all.reverse()
	return all


static func _corner(row: Dictionary) -> Vector2i: ## A double size sprite is drawn in the middle of its doubled box.
	return Vector2i(row["x"], row["y"]) + ((row["size"] as Vector2i) / 2 if row["double"] else Vector2i.ZERO)


func _draw_object(row: Dictionary, out: PackedByteArray, bounds: Rect2i, start: int) -> void:
	var extent: Vector2i = row["size"]
	var corner: Vector2i = _corner(row) - bounds.position
	var first: int = int(row["tile"]) << shift
	var stride: int = across if across > 0 else extent.x / 8
	if row["deep"]:
		first >>= 1
	var base: int = 0 if row["deep"] else int(row["palette"]) * Gen4Palette.ROW
	for y: int in extent.y:
		var from_y: int = extent.y - 1 - y if row["flip_y"] else y
		var to: int = (corner.y + y) * bounds.size.x + corner.x
		for x: int in extent.x:
			var from_x: int = extent.x - 1 - x if row["flip_x"] else x
			var at: int = start + (first + (from_y >> 3) * stride + (from_x >> 3)) * 64 + (from_y & 7) * 8 + (from_x & 7)
			var value: int = pixels[at] if at < pixels.size() else 0
			if value != 0:
				out[to + x] = value + base
