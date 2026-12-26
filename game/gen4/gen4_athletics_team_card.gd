class_name Gen4AthleticsTeamCard
extends RefCounted

## The top screen as a team is chosen for the Pokéathlon (overlay 97): the course, and how whoever is pointed at
## does today.

const GRAPHICS: StringName = &"a/2/4/1"
const MEDALS: Array[int] = [7, 6, 5, 4] ## Characters, cells, sequences and colours.
const STARS_FROM: StringName = &"a/1/6/2"
const STARS: Array[int] = [0x42, 0x43, 0x44, 0x41]
const TEXTS: int = 278
enum Says { COURSE, ADVANCED, MALE, FEMALE, POWER, STAMINA, SKILL, JUMP, SPEED, MEDALS_WON }
enum Mark { SAME, ABOVE, BELOW, EMPTY, HELPED, HARMED } ## Stars as today differs from the usual, and what a drink does to them.
const ROWS: Array[Gen4Performance.Stat] = [Gen4Performance.Stat.SPEED, Gen4Performance.Stat.POWER, Gen4Performance.Stat.SKILL, Gen4Performance.Stat.STAMINA, Gen4Performance.Stat.JUMP]
const LABELS: Array[Says] = [Says.SPEED, Says.POWER, Says.SKILL, Says.STAMINA, Says.JUMP]
const MOST_STARS: int = 5
const STAR_AT := Vector2i(168, 48)
const DRINK_X: int = 96
const STEP: int = 16
const MEDAL_AT := Vector2i(104, 168)
const MEDAL_STEP: int = 32
const PICTURE_AT := Vector2i(48, 72)
const PANEL: int = 2
const TEXT: int = 1

var _data: GameData
var _top: Gen4Surface
var _book: Gen4Athletics
var _texts: PackedStringArray
var _medals: Array[Gen4Sprite] = []
var _stars: Array[Array] = [] ## By row.
var _drinks: Array[Gen4Sprite] = []
var _picture: Gen4Sprite
var _name: Gen4Window
var _sex: Gen4Window
var _won: Gen4Window


func _init(page: Gen4Page, book: Gen4Athletics, course: int, advanced: bool) -> void:
	_data = page.data
	_top = page.top
	_book = book
	_texts = _data.gen4_text(TEXTS)
	var files: Gen4Files = page.files
	_top.colours.load(files, GRAPHICS, 0)
	for row: Array in [[3, 3, 2], [PANEL, 2, 3], [TEXT, 1, -1], [0, 0, -1]]:
		_top.set_priority(row[0], row[1])
		if int(row[2]) >= 0:
			_top.layer(row[0]).load_tiles(files, GRAPHICS, 1)
			_top.layer(row[0]).load_map(files, GRAPHICS, row[2])
	_write(page.text_window(_top, 0, Rect2i(1, 1, 17, 2)), Gen4Text.filled(_texts[Says.COURSE], {0: _data.gen4_text(Gen4AthleticsPage.NAMES_BANK)[course]}))
	_write(page.text_window(_top, 0, Rect2i(22, 1, 9, 2)), _texts[Says.ADVANCED] if advanced else "")
	_name = page.text_window(_top, TEXT, Rect2i(1, 15, 8, 2))
	_sex = page.text_window(_top, TEXT, Rect2i(9, 15, 3, 2))
	_won = page.text_window(_top, TEXT, Rect2i(1, 19, 12, 4))
	var labels: Gen4Window = page.text_window(_top, TEXT, Rect2i(13, 5, 10, 10))
	labels.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	for row: int in LABELS.size():
		labels.write(Gen4Font.of(_data), _texts[LABELS[row]], 0, row * STEP)
	_add_sprites(files)
	show({}, false)


func _add_sprites(files: Gen4Files) -> void:
	for course: int in Gen4Athletics.COURSES:
		_medals.append(_piece(files, GRAPHICS, MEDALS, course, MEDAL_AT + Vector2i(course * MEDAL_STEP, 0)))
	for row: int in ROWS.size():
		_drinks.append(_piece(files, STARS_FROM, STARS, Mark.HELPED, Vector2i(DRINK_X, STAR_AT.y + row * STEP)))
		_stars.append(range(MOST_STARS).map(func(place: int) -> Gen4Sprite: return _piece(files, STARS_FROM, STARS, Mark.EMPTY, STAR_AT + Vector2i(place, row) * STEP)))
	_picture = _top.sprite(null, 0, PICTURE_AT, 1)
	_picture.playing = false


func _piece(files: Gen4Files, archive: StringName, shape: Array[int], sequence: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = _top.sprite(Gen4Cells.open(files, archive, shape[0], shape[1], shape[2]).one_row(), sequence, at, 1)
	out.palette = Gen4Palette.new()
	out.palette.load(files, archive, shape[3])
	out.speed = Gen4Sprite.SPEED
	return out


func _write(window: Gen4Window, text: String, ink: int = Gen4Font.INK, shadow: int = Gen4Font.SHADOW, x: int = 0) -> void:
	window.colours(ink, shadow, 0)
	window.fill(0)
	window.write(Gen4Font.of(_data), text, x)


func show(mon: Dictionary, drinks: bool) -> void: ## `{}` for nobody; only those of the party [param drinks] count for.
	_top.layer(PANEL).visible = not mon.is_empty()
	_top.layer(TEXT).visible = not mon.is_empty()
	_picture.visible = not mon.is_empty()
	for sprite: Gen4Sprite in _medals + _drinks:
		sprite.visible = false
	for row: Array in _stars:
		for star: Gen4Sprite in row:
			star.visible = false
	if mon.is_empty():
		return
	var species: int = mon["species"]
	var sex: int = Gen4Mon.gender(_data, mon)
	_write(_name, mon["nickname"])
	_write(_sex, "" if sex > 1 else _texts[Says.MALE + sex], 7 - 4 * (sex & 1), 8 - 4 * (sex & 1), 4)
	_write(_won, Gen4Text.filled(_texts[Says.MEDALS_WON], {0: _data.gen4_names(&"species_names")[species]}))
	var made: Array = Gen4Pics.of(_data, species, sex, Gen4Pics.Face.FRONT, Gen4Mon.is_shiny(mon), int(mon["form"]), int(mon["personality"]))
	_picture.show_cells(made[0])
	_picture.playing = false
	_picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	_picture.palette.put(made[1])
	for course: int in _medals.size():
		_medals[course].visible = _book.medals(species) >> course & 1 != 0
	_show_stars(mon, mon.get("aprijuice", []) if drinks else [])


func _show_stars(mon: Dictionary, juice: Array) -> void:
	var stars: Array[Dictionary] = Gen4Performance.stars(_data, mon, int(Time.get_date_dict_from_system()["day"]), juice)
	for row: int in ROWS.size():
		var stat: int = ROWS[row]
		var drunk: int = int(juice[stat]) if stat < juice.size() else 0
		_drinks[row].visible = drunk != 0
		_drinks[row].play(Mark.HELPED if drunk > 0 else Mark.HARMED)
		for place: int in MOST_STARS:
			_stars[row][place].visible = place <= int(stars[stat]["most"])
			_stars[row][place].play(int(stars[stat]["than"]) if place <= int(stars[stat]["stars"]) else Mark.EMPTY)
