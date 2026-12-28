class_name Gen5Wardrobe
extends RefCounted

## The Musical's props (`mus_item_data.c`): their pictures, and where on a Pokémon each may be worn.

enum Tone { PLAIN, DIM, SHADOW } ## DIM is a prop of the ring that is already in use.
enum Part { EAR, OTHER_EAR, HEAD, FACE, BODY, WAIST, ARM, OTHER_ARM, ANY } ## What the dressing room sorts by.

const ARCHIVE: StringName = &"musical_item"
const PLACE_BITS: Array[int] = [1, 1, 2, 4, 8, 16, 32, 64, 64] ## Of a prop's flags, by place of [Gen5Musical].
const PART_BITS: Array[int] = [1, 1, 2, 12, 16, 32, 64, 64, 0]
const PLACE_PARTS: Array[int] = [Part.EAR, Part.OTHER_EAR, Part.HEAD, Part.FACE, Part.FACE, Part.BODY, Part.WAIST, Part.ARM, Part.OTHER_ARM]
const CATEGORY_PARTS: Array[int] = [Part.EAR, Part.HEAD, Part.FACE, Part.FACE, Part.BODY, Part.WAIST, Part.ARM]
const BEHIND: int = 0x80 ## Worn on the far side of the Pokémon.
const MIRRORED: int = 0x200 ## It turns to the other side with whom wears it.
const DIMMED: int = 3 ## Bits the display's five lose.
const SHADE := Color8(22 << 3 | 22 >> 2, 18 << 3 | 18 >> 2, 22 << 3 | 22 >> 2)

var _files: Gen4Files
var _table: PackedByteArray
var _pictures: Dictionary = {}


func _init(files: Gen4Files) -> void:
	_files = files
	_table = files.unpacked(ARCHIVE, Gen5Musical.TABLE)


func offset(prop: int) -> Vector2: ## Of the place it is worn at, from its middle.
	return Vector2(_table.decode_s8(prop * Gen5Musical.ROW + 4), _table.decode_s8(prop * Gen5Musical.ROW + 5))


func category(prop: int) -> int:
	return _table[prop * Gen5Musical.ROW + 8]


func kind(prop: int) -> int: ## Of [enum Gen5Musical.Kind].
	return _table[prop * Gen5Musical.ROW + Gen5Musical.PROP_KIND]


func effect(prop: int) -> int: ## Of [enum Gen5MusicalPerformer.Effect].
	return _table[prop * Gen5Musical.ROW + 10]


func is_mirrored(prop: int) -> bool:
	return _flags(prop) & MIRRORED != 0


func is_behind(prop: int) -> bool:
	return _flags(prop) & BEHIND != 0


func fits(prop: int, place: int) -> bool:
	return _flags(prop) & PLACE_BITS[place] != 0


func rank(prop: int, part: Part) -> int: ## Of those made for a part, those that also fit it, and the others.
	var made_for: Part = CATEGORY_PARTS[category(prop)] as Part
	if part != Part.ANY and made_for == {Part.OTHER_EAR: Part.EAR, Part.OTHER_ARM: Part.ARM}.get(part, part):
		return 2
	return int(_flags(prop) & PART_BITS[part] != 0)


func _flags(prop: int) -> int:
	return _table.decode_u16(prop * Gen5Musical.ROW + 6)


func picture(prop: int, tone: Tone = Tone.PLAIN) -> ImageTexture:
	var key := Vector2i(prop, tone)
	if not _pictures.has(key):
		var drawn: Image = NdsTexture.open(_files.unpacked(ARCHIVE, prop)).image(0, 0)
		if tone != Tone.PLAIN:
			_recolour(drawn, tone)
		_pictures[key] = ImageTexture.create_from_image(drawn)
	return _pictures[key]


static func _recolour(drawn: Image, tone: Tone) -> void:
	for y: int in drawn.get_height():
		for x: int in drawn.get_width():
			var colour: Color = drawn.get_pixel(x, y)
			if colour.a > 0.0:
				drawn.set_pixel(x, y, SHADE if tone == Tone.SHADOW else Color(_dimmed(colour.r8), _dimmed(colour.g8), _dimmed(colour.b8)))


static func _dimmed(level: int) -> float:
	return (level >> 3 >> DIMMED) / 31.0
