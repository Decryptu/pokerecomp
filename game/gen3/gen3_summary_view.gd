class_name Gen3SummaryView
extends RefCounted # What the summary screens of every engine draw with: their sheets, palettes, coloured text, and the icons that say how a Pokémon is.

const WIDE: int = 32 # A BG map's cells across.
const VIEW := Vector2i(30, 20)
const BALLS: Array[int] = [0, 4, 3, 1, 0, 2, 5, 6, 7, 8, 9, 10, 11] # `ItemIdToBallId`.
const CACHE_LIMIT: int = 256
const TYPE_BANKS: Array[int] = [0, 0, 1, 1, 0, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 1, 2, 0, 0, 1, 1, 2, 0] # `sMoveTypeToOamPaletteNum` past 13, contest categories last.

var data: GameData
var engine: StringName
var facts: Gen3SummaryFacts
var font: Gen3Font
var _assets: Gen3Assets
var _images: Dictionary = {}
var _palettes: Dictionary = {}
var _written: Dictionary = {}


func _init(game_data: GameData, summary_facts: Gen3SummaryFacts, screen_font: Gen3Font) -> void:
	data = game_data
	facts = summary_facts
	font = screen_font
	engine = facts.engine
	_assets = data.gen3_assets(&"summary_ui")


func draw(_canvas: Gen3Canvas, _screen: Gen3SummaryScreen) -> void:
	pass


func forget_text() -> void: # Prints everything again: a move changed places, or the Pokémon did.
	_written.clear()


func palette(name: String, bank: int = 0) -> PackedInt32Array: # Sixteen colours of a run, the first of them shown too.
	var key: String = "%s %d" % [name, bank]
	if not _palettes.has(key):
		_palettes[key] = Gen3Canvas.colors(_assets.bytes(name).slice(bank * 32, bank * 32 + 32), true)
	return _palettes[key]


static func inks(colors: PackedInt32Array, ink: int, shadow: int) -> PackedInt32Array:
	return PackedInt32Array([colors[ink], colors[shadow]])


func _cached(key: Variant, make: Callable) -> Image:
	if not _images.has(key):
		if _images.size() > CACHE_LIMIT:
			_images.clear()
		_images[key] = make.call()
	return _images[key]


func _sheet(name: String, palette_name: String, columns: int, bank: int = 0) -> Image:
	return _cached([name, palette_name, bank], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes(name), Gen3Canvas.colors(_assets.bytes(palette_name).slice(bank * 32, bank * 32 + 32)), columns))


func _layer(kind: StringName, state: Variant, print: Callable) -> Image: # A screenful of text, printed again when what it says changes.
	if not _written.has(kind) or _written[kind][0] != state:
		var image := Image.create_empty(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, false, Image.FORMAT_RGBA8)
		print.call(image)
		_written[kind] = [state, image]
	return _written[kind][1]


func stressed(target: Image, at: Vector2i, text: String, plain: PackedInt32Array, stress: PackedInt32Array) -> void: # A memo whose stressed runs take another colour.
	var pen: Vector2i = at
	var ink: PackedInt32Array = plain
	for line: String in text.split("\n"):
		for part: String in line.split(Gen3SummaryFacts.STRESS):
			var ends: PackedStringArray = part.split(Gen3SummaryFacts.PLAIN)
			for index: int in ends.size():
				ink = plain if index > 0 else ink
				pen.x = font.draw(target, pen, ends[index], ink)
			ink = stress
		ink = plain
		pen = Vector2i(at.x, pen.y + 16)


func extra(screen: Gen3SummaryScreen, page: int) -> Image: # A mod's page, asked for again when the Pokémon changes.
	return _layer(StringName("extra %d" % page), screen.index, func(image: Image) -> void: image.blit_rect(Gen3SummaryExtra.picture(self, screen, page), Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO))


func ball(item: int) -> Image:
	var number: int = BALLS[item] if item < BALLS.size() else 0
	return _cached([&"ball", number], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("balls"), Gen3Canvas.colors(_assets.bytes("ball_palettes").slice(number * 32, number * 32 + 32)), 2, number * 4, 4))


func markings(marks: int) -> Image: # `CreateMonMarkingAllCombosSprite`: a strip for every set of the four.
	return _cached([&"markings", marks], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("markings"), Gen3Canvas.colors(_assets.bytes("markings_palette")), 4, (marks & 15) * 4, 4))


func status_icon(status: int) -> Image:
	return _sheet("status_icons", "status_palette", 4).get_region(Rect2i(0, (status - 1) * 8, 32, 8))


func type_icon(number: int) -> Image: # `gMoveTypes_Gfx`, whose contest categories follow the types; a mod's own type has no picture and shows as a mystery.
	var type: int = number if number < TYPE_BANKS.size() else Gen3SummaryFacts.TYPE_MYSTERY
	return _cached([&"type", type], func() -> Image:
		return Gen3Canvas.tiles(_assets.bytes("types"), Gen3Canvas.colors(_assets.bytes("types_palette").slice(TYPE_BANKS[type] * 32, TYPE_BANKS[type] * 32 + 32)), 4, type * 8, 8))


func types(mon: Dictionary) -> Array: # Its one or two types; an Egg's is a mystery.
	var own: Array = [Gen3SummaryFacts.TYPE_MYSTERY] if bool(mon["egg"]) else data.species(int(mon["species"]))["types"]
	return [int(own[0])] if own.size() < 2 or int(own[0]) == int(own[1]) else [int(own[0]), int(own[1])]


func portrait(mon: Dictionary) -> Image: # Its picture facing right, where its species may be turned.
	var row: Dictionary = data.species(int(mon["species"]))
	var picture: Image = Gen3Pictures.mon(data, mon)
	return picture if bool(row.get("no_flip", false)) and not bool(mon["egg"]) else _cached([&"mon", picture.get_instance_id()], func() -> Image: return Gen3Canvas.flipped(picture))


static func patched(map: PackedByteArray, area: Rect2i, words: PackedByteArray = PackedByteArray(), add: int = 0) -> PackedByteArray: # A map with [param area]'s cells replaced by [param words], or cleared.
	var out: PackedByteArray = map.duplicate()
	for cell: int in area.size.x * area.size.y:
		var at: int = ((area.position.y + cell / area.size.x) * WIDE + area.position.x + cell % area.size.x) * 2
		out.encode_u16(at, words.decode_u16(cell * 2) + add if cell * 2 + 1 < words.size() else 0)
	return out


static func cells(words: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(words.size() * 2)
	for index: int in words.size():
		out.encode_u16(index * 2, int(words[index]))
	return out
