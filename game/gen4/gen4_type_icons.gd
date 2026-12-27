class_name Gen4TypeIcons
extends RefCounted

## The 32 by 16 plates of the types and of the three classes of move (`type_icon.c`), out of the
## battle's sprites.

const ARCHIVE: StringName = &"batt_obj"
const COLOURS: Dictionary = {&"diamond": 38}
const COLOURS_ELSEWHERE: int = 74
const DIAMOND_SHIFT: int = -64 ## Diamond's members lie that much before the others'.
const CELLS: int = 242
const MOTION: int = 243
const TYPES: Array[int] = [234, 225, 227, 235, 229, 237, 231, 228, 238, 236, 226, 241, 233, 222, 223, 230, 221, 224, 240, 219, 220, 232, 239] ## By type, then the five conditions of contests.
const TYPE_ROWS: Array[int] = [0, 0, 1, 1, 0, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 1, 2, 0, 0, 1, 1, 2, 0]
const CLASSES: Array[int] = [244, 246, 245] ## Physical, special, status.
const CLASS_ROWS: Array[int] = [0, 1, 0]
const INKS := Vector2i(15, 14) ## A plate's letters and their shadow.


static func load_colours(palette: Gen4Palette, data: GameData, row: int) -> void: ## The three rows the plates share.
	palette.load(data.gen4_files(), ARCHIVE, COLOURS.get(Gen4Layout.family(data.id), COLOURS_ELSEWHERE), row, 3)


static func type(data: GameData, number: int) -> Gen4Cells:
	var plate: Gen4Cells = _cells(data, TYPES[data.type_like(number)])
	return plate if number < TYPES.size() else named(data, plate, 0, number, INKS)


static func row_of(data: GameData, number: int) -> int:
	return TYPE_ROWS[data.type_like(number)]


static func named(data: GameData, plate: Gen4Cells, cell: int, number: int, inks: Vector2i) -> Gen4Cells: ## A mod's type has the plate of the one it is like, with its own name on it.
	var image: Image = plate.image(cell).duplicate()
	var wide: int = image.get_width()
	var pixels: PackedByteArray = image.get_data()
	var row: int = 0
	for y: int in image.get_height():
		var line: Array = Array(pixels.slice(y * wide, (y + 1) * wide)).filter(func(ink: int) -> bool: return ink != 0 and ink & 15 != inks.x and ink & 15 != inks.y)
		line.sort()
		for x: int in wide:
			var ink: int = pixels[y * wide + x]
			row = maxi(row, ink & 0xF0)
			if ink != 0 and (ink & 15 == inks.x or ink & 15 == inks.y) and not line.is_empty():
				pixels[y * wide + x] = line[line.size() / 2]
	var font: Gen4Font = Gen4Font.of(data)
	var name: String = data.type_name(number).to_upper()
	while font.text_width(name) > wide - 4:
		name = name.left(-1)
	var at: int = (wide - font.text_width(name)) / 2
	for character: String in name:
		var glyph: Image = font.glyph(character)[0]
		for y: int in mini(glyph.get_height(), image.get_height()):
			for x: int in glyph.get_width():
				var ink: int = glyph.get_data()[y * glyph.get_width() + x]
				if ink == Gen4Font.INK or ink == Gen4Font.SHADOW:
					pixels[y * wide + at + x] = row | (inks.x if ink == Gen4Font.INK else inks.y)
		at += font.width(character)
	return plate.with_picture(cell, Image.create_from_data(wide, image.get_height(), false, Image.FORMAT_R8, pixels))


static func class_of_move(data: GameData, number: int) -> Gen4Cells:
	return _cells(data, CLASSES[number])


static func _cells(data: GameData, member: int) -> Gen4Cells:
	var shift: int = DIAMOND_SHIFT if Gen4Layout.family(data.id) == &"diamond" else 0
	return Gen4Cells.open(data.gen4_files(), ARCHIVE, member + shift, CELLS + shift, MOTION + shift)
