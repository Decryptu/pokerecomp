class_name Gen4HeartGoldPokedexForms
extends Gen4HeartGoldPokedexView

## The genders and forms a species was met in (`ov18_021F0940`), from the front and from behind above and
## listed below; with more than one, two can be compared.

enum Member { SUB_TILES = 93, MAIN_TILES = 94, BUTTON = 95, SUB_MAP = 96, MAIN_MAP = 97, NO_BUTTON = 100 }
enum Line { MALE = 114, FEMALE = 115, GENDERLESS = 159, COMPARE = 168, FORMS = 170 }
const FIRST_LINES: Dictionary[int, int] = {201: 121, 386: 145, 412: 118, 413: 118, 422: 116, 423: 116, 479: 153, 487: 151, 492: 149, 351: 160, 421: 164}
const CHANGING: Dictionary[int, int] = {351: 4, 421: 2} ## Castform and Cherrim change in battle: all their looks are known at once.
const ONE_LINE: int = 201 ## All letters of Unown are named alike.
const SPIKY_LINE: int = 166
const TITLE: Array[int] = [1, 2, 0, 9, 2, 2]
const NAME: Array[int] = [1, 4, 5, 9, 2, 1]
const NAME_RIGHT: int = 72
const LOOK: Array[int] = [1, 13, 5, 15, 2, 1]
const COMPARE: Array[int] = [1, 21, 17, 10, 2, 1]
const COMPARE_TOUCHED := Rect2i(134, 134, 122, 21)
const COMPARE_BUTTON := Rect2i(17, 16, 15, 4)
const COMPARE_ROWS := Vector2i(11, 10)
const NO_BUTTON_AT := Vector2i(16, 16)
const ROW: Array[int] = [2, 8, 7, 18, 2, 1]
const ROW_PICKS := Vector2i(34, 213)
const ICON := Vector2i(48, 62)
const HIGHER: int = 32 ## Than the list of areas.
const FRONT := Vector2i(64, 120)
const BACK := Vector2i(192, 120)
const LIGHT := Vector2i(15, 12)

var looks: Array[Dictionary] = [] ## `{gender, form, personality, line}`
var _rows: Gen4HeartGoldPokedexRows
var _look: Gen4Window
var _pictures: Array = []


func open() -> void:
	looks = known(data, state, species)
	top.background(3, Member.MAIN_TILES, Member.MAIN_MAP, 3)
	top.surface.set_priority(1, 1)
	top.window(TITLE).write(top.font(), top.say(Line.FORMS))
	top.window(NAME).write_right(Gen4Font.of(data), Gen4PokedexText.name(data, species), NAME_RIGHT)
	_look = top.window(LOOK)
	bottom.background(3, Member.SUB_TILES, Member.SUB_MAP, 3)
	bottom.background(0, Member.SUB_TILES, Member.BUTTON, 1)
	if looks.size() > 1:
		bottom.print_in(COMPARE, bottom.say(Line.COMPARE), bottom.font().text_width(bottom.say(Line.COMPARE)) / 2, LIGHT, true)
	else:
		bottom.put_map(0, Member.NO_BUTTON, NO_BUTTON_AT)
	var parts: Array = []
	for look: Dictionary in looks:
		var said: String = named(data, species, look)
		var icon: Gen4Sprite = bottom.icon(species, look["form"], ICON, 10, 3)
		icon.playing = false
		parts.append([bottom.print_in(ROW, said, bottom.font().text_width(said) / 2, LIGHT, true), icon])
	_rows = Gen4HeartGoldPokedexRows.new(bottom, parts, ROW_PICKS, HIGHER)
	_show()


static func known(data: GameData, state: Gen4State, species: int) -> Array[Dictionary]: ## `ov18_021E8074`
	if CHANGING.has(species):
		var out: Array[Dictionary] = []
		for form: int in CHANGING[species]:
			out.append({"gender": maxi(Gen4PokedexRecords.gender(data, state, species), 0), "form": form, "personality": 0, "line": FIRST_LINES[species] + form})
		return out
	var out: Array[Dictionary] = Gen4PokedexForms.looks(data, state, species)
	for look: Dictionary in out:
		look["line"] = _line(data, species, look)
	return out


static func _line(data: GameData, species: int, look: Dictionary) -> int:
	if FIRST_LINES.has(species):
		return FIRST_LINES[species] + (0 if species == ONE_LINE else int(look["form"]))
	if species == Gen4PokedexRecords.PICHU and int(look["form"]) > 0:
		return SPIKY_LINE
	return {Gen4Mon.GENDER_MALE: Line.MALE, Gen4Mon.GENDER_FEMALE: Line.FEMALE}.get(int(look["gender"]), Line.GENDERLESS)


static func named(data: GameData, species: int, look: Dictionary) -> String: ## One without a gender goes by its species' name.
	if int(look["line"]) == Line.GENDERLESS:
		return Gen4PokedexText.name(data, species)
	return Gen4PokedexText.texts(data)[look["line"]]


## The picture of a look, its feet where they are in battle when it is seen from behind.
static func picture(art: Gen4HeartGoldPokedexArt, species: int, look: Dictionary, face: int, at: Vector2i) -> Gen4Sprite:
	var shown: Dictionary = look.merged({"face": face, "species": species}, true)
	shown["gender"] = maxi(int(look["gender"]), 0)
	if face == Gen4Pics.Face.BACK:
		at.y += Gen4Pics.height(art.data, shown, face)
	return art.picture(species, at, shown, 10, 2)


func at() -> int:
	return _rows.at


func _show() -> void:
	var look: Dictionary = looks[_rows.at]
	var font: Gen4Font = Gen4Font.of(data)
	var said: String = named(data, species, look)
	_look.fill(0)
	_look.write(font, said, 60 - font.text_width(said) / 2)
	top.remove(_pictures)
	_pictures = [picture(top, species, look, Gen4Pics.Face.FRONT, FRONT), picture(top, species, look, Gen4Pics.Face.BACK, BACK)]


func step(pad: Gen4Pad) -> void:
	_rows.step(pad)
	if _rows.began:
		chosen(_rows.by_pen)
	if _rows.moved:
		_show()
	if not _rows.turning() and looks.size() > 1 and (pad.hit(PokeButton.A) or pad.touched_in(COMPARE_TOUCHED)):
		chosen(pad.touched)
		light(3, COMPARE_BUTTON, COMPARE_ROWS, func() -> void: asked = &"compare")
