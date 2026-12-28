class_name Gen5PokedexEntry
extends RefCounted

## What the Pokédex says of a Pokémon, on one screen (`zukan_info.c`): its picture, footprint, types,
## name, number, kind, height, weight and description, in the game's own language or in one it was met in.

enum { BACK, BAR, MIDDLE, FRONT } ## Backgrounds.
enum Language { JAPANESE, FRENCH, GERMAN, ITALIAN, SPANISH, KOREAN, OWN }
enum About { ENTRY, HEIGHT, NAME, KIND, WEIGHT }
const OWN_BANKS: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [236, 245, -1, 260, 268], Gen5Layout.SECOND: [442, 451, -1, 464, 471]}
const OF_WHITE: int = 235 ## Its own entries, beside Black's.
const BANKS: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [237, 246, 253, 261, 269], Gen5Layout.SECOND: [444, 452, 458, 465, 472]}
const LANGUAGE_BANKS: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [4, 1, 2, 3, 6, 5], Gen5Layout.SECOND: [0, 1, 2, 3, 5, 4]} ## From those, by [enum Language];
const JAPANESE: int = 490 ## in the sequels one bank each, all together.
const WIDE_DIGITS: int = 0xFF10
const NUMBER_LINE: int = 9
const OWN_LABELS := Vector2i(10, 11) ## Height and weight.
const LABELS := Vector2i(196, 203) ## The first of six in the first pair, French; Japanese is the last.
const UNKNOWN_LINE: int = 194
const NAME_AREA := Rect2i(16, 4, 15, 5)
const SIZE_AREA := Rect2i(18, 12, 13, 5)
const TEXT_AREA := Rect2i(2, 17, 28, 7)
const INK := Vector2i(1, 2)
const TEXT_INK := Vector2i(15, 2)
const TEXT_X: Dictionary[StringName, int] = {Gen5Layout.FIRST: 4, Gen5Layout.SECOND: 2}
const SIZE_X := Vector2i(101, 102) ## Where the height and the weight end,
const FOREIGN_X := Vector2i(94, 100) ## and in another language.
const INK_ROW: int = 3
const PICTURE_AT := Vector2i(50, 72)
const TYPES_AT: Array[Vector2i] = [Vector2i(168, 84), Vector2i(208, 84)]
const TYPE_ROW: int = 2
const TYPE_SHEETS: Array[int] = [22, 19, 20, 21, 24, 23]
const TYPE_SPOTS: Array[Vector2i] = [ ## In those, as rows and columns.
	Vector2i(0, 0), Vector2i(2, 1), Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2),
	Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 0), Vector2i(3, 1), Vector2i(1, 3), Vector2i(4, 0), Vector2i(3, 3),
]
const TYPE_TILES := Vector2i(4, 2)
const FOOT: StringName = &"pokefoot"
const FORM_FOOT: StringName = &"footprints"
const FIRST_FOOT: int = 5
const FOOT_AT := Vector2i(120, 88)
const FOOT_ROW: int = 5
const FOOT_FORMS: Array[Vector2i] = [ ## Species and form of the members of [constant FORM_FOOT].
	Vector2i(487, 1), Vector2i(492, 1), Vector2i(646, 1), Vector2i(646, 2), Vector2i(647, 1), Vector2i(641, 1), Vector2i(642, 1), Vector2i(645, 1),
]
const BADGE := Vector2i(12, 4) ## Of the ball that says it was caught:
const CAUGHT: Array[Array] = [[Vector2i(1, 0), Vector2i(0, 0), Vector2i(4, 3)]] ## tiles from, to and how many,
const SEEN: Array[Array] = [ ## and the same place without it.
	[Vector2i(21, 1), Vector2i(0, 0), Vector2i(4, 1)], [Vector2i(31, 1), Vector2i(0, 1), Vector2i(1, 1)], [Vector2i(5, 2), Vector2i(1, 1), Vector2i(3, 1)],
	[Vector2i(16, 0), Vector2i(0, 2), Vector2i(1, 1)], [Vector2i(11, 2), Vector2i(1, 2), Vector2i(3, 1)],
]
const SHEET: int = 32

var figure: Gen4Sprite ## The Pokémon.
var _page: Gen5PokedexScreen
var _screen: Gen4Surface
var _up: int
var _windows: Array[Gen4Window] = []
var _sprites: Array[Gen4Sprite] = []


## [param up] is how much higher than its own place all of it is.
func _init(page: Gen5PokedexScreen, screen: Gen4Surface, up: int) -> void:
	_page = page
	_screen = screen
	_up = up
	screen.colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(9), 0, 3)
	screen.colours.put(Gen5Font.colours_of(page.data, Gen5Font.Colours.TALK), INK_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	Gen5Common.load_colours(page.data, screen.sprite_colours, Gen5Common.Icons.TYPE, TYPE_ROW)
	screen.sprite_colours.load(page.files, FOOT, 0, FOOT_ROW, 1)
	for number: int in [BACK, MIDDLE, FRONT]:
		screen.set_priority(number, {BACK: 3, MIDDLE: 2, FRONT: 1}[number])
		screen.layer(number).scroll.y = up
	page.put(screen, MIDDLE, 26, 41)
	page.put(screen, BACK, 26, 32)
	for area: Rect2i in [NAME_AREA, SIZE_AREA, TEXT_AREA]:
		_windows.append(page.window(screen, FRONT, area, INK, INK_ROW))
		_windows.back().position.y -= up


func close() -> void:
	_clear()
	_windows.clear()


func close_but_figure() -> void: ## [member figure] is the page's own from then on.
	_sprites.erase(figure)
	close()


func _clear() -> void:
	for sprite: Gen4Sprite in _sprites:
		Gen4Talk.drop(sprite)
	_sprites.clear()
	for window: Gen4Window in _windows:
		window.fill(0)


func show(mon: Dictionary, caught: bool, language: Language = Language.OWN) -> void: ## [param mon] as [method Gen5Dex.shown] gives it.
	_clear()
	var species: int = mon["species"]
	var form: int = mon["form"] if int(mon["form"]) < int(_page.data.species(species).get("forms", 1)) else 0
	_badge(caught)
	_picture(mon)
	if species > Gen5Dex.LAST_IN_LANGUAGES:
		language = Language.OWN
	if caught:
		_types(Gen4Mon.record(_page.data, species, form)["types"], language)
		_footprint(species, form)
	_write(species, form, caught, language)


func _picture(mon: Dictionary) -> void:
	figure = stand(_page, mon, PICTURE_AT - Vector2i(0, _up), _screen)
	_sprites.append(figure)


static func stand(page: Gen4Page, mon: Dictionary, at: Vector2i, screen: Gen4Surface = page.top) -> Gen4Sprite: ## Its picture, in the first row of the sprites' colours.
	var still: Array = Gen5Pics.still(page.data, mon)
	screen.sprite_colours.put(still[1], 0, Gen4Palette.ROW)
	var out: Gen4Sprite = screen.sprite(still[0], 0, at)
	out.flip_x = not bool(page.data.species(int(mon["species"])).get("no_flip", false))
	return out


func _put(cells: Gen4Cells, at: Vector2i, order: int, row: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = _screen.sprite(cells, 0, at - Vector2i(0, _up), 0, order)
	out.row = row
	_sprites.append(out)
	return out


func _types(types: Array, language: Language) -> void:
	for index: int in types.size():
		var type: int = types[index]
		if index > 0 and type == int(types[0]):
			return
		var cells: Gen4Cells = Gen5Common.cells(_page.data, Gen5Common.Icons.TYPE, type)
		if language != Language.OWN:
			cells.pixels = _foreign(type, language)
		_put(cells, TYPES_AT[index], 2, TYPE_ROW + Gen5Common.type_row(_page.data, type))


func _foreign(type: int, language: Language) -> PackedByteArray: ## The tiles of a type's icon.
	var sheet: PackedByteArray = Nds2d.characters(_page.files.unpacked(Gen5PokedexScreen.ARCHIVE, TYPE_SHEETS[language]))["pixels"]
	var out := PackedByteArray()
	var spot: Vector2i = TYPE_SPOTS[type]
	for line: int in TYPE_TILES.y:
		var from: int = ((spot.x * TYPE_TILES.y + line) * SHEET + spot.y * TYPE_TILES.x) * Nds2d.TILE_PIXELS
		out.append_array(sheet.slice(from, from + TYPE_TILES.x * Nds2d.TILE_PIXELS))
	return out


func _footprint(species: int, form: int) -> void:
	var files: Gen4Files = _page.files
	var own: int = FOOT_FORMS.find(Vector2i(species, form))
	var tiles: PackedByteArray = files.unpacked(FOOT, FIRST_FOOT + species) if own < 0 else files.unpacked(FORM_FOOT, own)
	var cell: int = 2 if own >= 0 and species <= Gen5Dex.LAST_IN_LANGUAGES else 4
	_put(Gen4Cells.from_bytes(tiles, files.unpacked(FOOT, cell), files.unpacked(FOOT, cell - 1)), FOOT_AT, 1, FOOT_ROW)


func _badge(caught: bool) -> void:
	for piece: Array in CAUGHT if caught else SEEN:
		for y: int in (piece[2] as Vector2i).y:
			for x: int in (piece[2] as Vector2i).x:
				var tile: Vector2i = (piece[0] as Vector2i) + Vector2i(x, y)
				var to: Vector2i = BADGE + (piece[1] as Vector2i) + Vector2i(x, y)
				_screen.layer(MIDDLE).put_entry(to.x, to.y, tile.y * SHEET + tile.x)


# --- What is written ----------------------------------------------------------------------------------------

func _line(about: About, number: int, language: Language) -> String:
	if number >= Gen5Added.FIRST:
		return _of_mod(about, _page.data.species(number))
	var bank: int = BANKS[_page.family][about] + int(LANGUAGE_BANKS[_page.family][language % Language.OWN])
	if language == Language.OWN:
		bank = OWN_BANKS[_page.family][about] if about != About.ENTRY or _page.data.id != &"white" else OF_WHITE
	elif language == Language.JAPANESE and _page.later:
		bank = JAPANESE + about
	return _page.data.gen4_text(bank)[number]


static func _of_mod(about: About, row: Dictionary) -> String:
	var told: Dictionary = row["dex"]
	match about:
		About.NAME: return String(row["name"])
		About.KIND: return String(told["category"])
		About.HEIGHT: return String(told["height"])
		About.WEIGHT: return String(told["weight"])
	return "\n".join((told["pages"] as Array).slice(0, 1))


func _write(species: int, form: int, caught: bool, language: Language) -> void:
	var own: bool = language == Language.OWN
	var texts: PackedStringArray = _page.texts
	var later: int = int(_page.later)
	var font: Gen4Font = _page.font
	var number: int = species if _page.numbers_national() else _page.dex.place(species)
	var name_of: String = String(_page.data.species(species)["name"]) if own else _line(About.NAME, species, language)
	var entry: int = _page.dex.entry_of(species, form)
	if not own and form > 0 and species in [487, 492]:
		entry = Gen5Dex.LAST_IN_LANGUAGES + (1 if species == 487 else 2)
	var known: int = entry if caught else 0
	var digits: String = "%03d" % number
	if language == Language.JAPANESE:
		for digit: int in 10:
			digits = digits.replace(str(digit), String.chr(WIDE_DIGITS + digit))
	_windows[0].write(font, Gen4Text.filled(texts[NUMBER_LINE], {0: digits}) if number >= 0 else texts[UNKNOWN_LINE + later], 8, 5)
	_windows[0].write(font, name_of, 48, 5)
	_windows[0].write_centred(font, _line(About.KIND, species if caught else 0, language), 22)
	var labels: Vector2i = OWN_LABELS if own else LABELS + Vector2i.ONE * (later + posmod(language - 1, Language.OWN))
	var ends: Vector2i = SIZE_X if own else FOREIGN_X
	_windows[1].write(font, texts[labels.x], 0, 4)
	_windows[1].write(font, texts[labels.y], 0, 20)
	_windows[1].write_right(font, _line(About.HEIGHT, known, language), ends.x - int(language == Language.JAPANESE), 4)
	_windows[1].write_right(font, _line(About.WEIGHT, known, language), ends.y, 20)
	_windows[2].colours(TEXT_INK.x, TEXT_INK.y, 0)
	_windows[2].write(font, _line(About.ENTRY, known if own or not caught else species, language), TEXT_X[_page.family] if own or language not in [Language.JAPANESE, Language.KOREAN] else 4, 5)
