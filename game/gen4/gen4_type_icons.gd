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


static func load_colours(palette: Gen4Palette, data: GameData, row: int) -> void: ## The three rows the plates share.
	palette.load(data.gen4_files(), ARCHIVE, COLOURS.get(Gen4Layout.family(data.id), COLOURS_ELSEWHERE), row, 3)


static func type(data: GameData, number: int) -> Gen4Cells:
	return _cells(data, TYPES[number])


static func class_of_move(data: GameData, number: int) -> Gen4Cells:
	return _cells(data, CLASSES[number])


static func _cells(data: GameData, member: int) -> Gen4Cells:
	var shift: int = DIAMOND_SHIFT if Gen4Layout.family(data.id) == &"diamond" else 0
	return Gen4Cells.open(data.gen4_files(), ARCHIVE, member + shift, CELLS + shift, MOTION + shift)
