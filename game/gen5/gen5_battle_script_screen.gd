class_name Gen5BattleScriptScreen
extends Gen4BattleSubScreen

## The film that is being shot, on the lower screen: what it is about, its scenes and its cast (`select_scenario_main.c`).

enum Leaf { SUMMARY, SCRIPT, CAST }
enum Place { LEFT_TAB, RIGHT_TAB, BEFORE, AFTER, BACK }
enum Row { BUTTONS, TYPES = 5, ICONS = 8, CURSOR = 11 } ## Of the sprites' colours.
enum Word { SCRIPT = 127, COSTARS, CAST, HELD, ABILITY, NAME, MALE, LEVEL = 135, SLASH = 142 } ## In the films' texts,
const TITLE: int = 42 ## after the plots, and
const MISSION: int = 83

const ARCHIVE: StringName = &"pkwd"
const FIRST_FILMS: Array[int] = [0, 7, 18, 28, 39] ## Of each series; those after the last are dressed as the first.
const SERIES: int = 4
const BACK_COLOURS := Vector2i(11, 8) ## Member and rows, a member a series,
const BOX_COLOURS := Vector2i(16, 3) ## and those of the texts in its boxes.
const SCRIPT_COLOURS: int = 15
const BACK_ART := Vector2i(23, 36)
const WORDS_ROW: int = 8
const SCRIPT_ROW: int = 9
const BOX_ROW: int = 10
const BUTTONS := Vector4i(26, 28, 40, 10) ## Characters, cells, motion and colours,
const BUTTON_ROWS: int = 5
const UNDER: int = 3 ## The priority of what lies below the words.
const INKS := Vector3i(1, 2, 0)
const LIGHT := Vector3i(15, 2, 0)
const SEXES: Array[Vector3i] = [Vector3i(6, 5, 0), Vector3i(4, 3, 0)]

const LEAVES: Array[Vector2i] = [Vector2i.ZERO, Vector2i(256, 0), Vector2i(0, 192)] ## Where each lies on the background.
const PLACES: Array = [[Place.LEFT_TAB, Place.RIGHT_TAB, Place.BACK], [Place.LEFT_TAB, Place.BEFORE, Place.AFTER, Place.BACK]]
const TOUCHED: Dictionary = {
	Place.LEFT_TAB: Rect2i(8, 166, 80, 16), Place.RIGHT_TAB: Rect2i(112, 166, 80, 16), Place.BEFORE: Rect2i(120, 160, 32, 24),
	Place.AFTER: Rect2i(160, 160, 32, 24), Place.BACK: Rect2i(216, 160, 32, 24),
}
const FRAMED: Dictionary = {
	Place.LEFT_TAB: Rect2i(0, 160, 100, 32), Place.RIGHT_TAB: Rect2i(104, 160, 100, 32), Place.BEFORE: Rect2i(120, 160, 32, 32),
	Place.AFTER: Rect2i(160, 160, 32, 32), Place.BACK: Rect2i(216, 152, 40, 40),
}
const TABS: Dictionary = { ## `[where, in tiles; its words; what it opens; its row of colours while pressed]`
	Leaf.SUMMARY: [[Rect2i(0, 20, 12, 4), Word.SCRIPT, Leaf.SCRIPT, 7], [Rect2i(13, 20, 12, 4), Word.COSTARS, Leaf.CAST, 7]],
	Leaf.SCRIPT: [[Rect2i(0, 20, 12, 4), Word.COSTARS, Leaf.CAST, 7]],
	Leaf.CAST: [[Rect2i(0, 20, 12, 4), Word.SCRIPT, Leaf.SCRIPT, 7]],
}
const TAB_ROW: int = 1
const LIT: int = 4 ## Ticks a tab is, and as long again before the next leaf.
const BUTTONS_AT: Dictionary = {Place.BACK: Vector2i(216, 160), Place.BEFORE: Vector2i(120, 160), Place.AFTER: Vector2i(160, 160)}
const SEQUENCES: Dictionary = {Place.BACK: 0, Place.BEFORE: 3, Place.AFTER: 6} ## As it is; then pressed, and leading nowhere.
const PLATE: int = 9
const PLATE_AT := Vector2i(128, 96)
const PLATE_PARTS := Vector2i(8, 3)
const MARKER: int = 10
const MARKERS: Array[Vector2i] = [Vector2i(8, 32), Vector2i(8, 88)]

const HEAD := Rect2i(2, 1, 28, 2)
const SUMMARY: Array = [ ## `[text, whether one a film, where, its row, side]`
	[124, false, Rect2i(2, 1, 28, 2), 10, 0], [125, false, Rect2i(2, 5, 28, 2), 11, -1], [126, false, Rect2i(2, 12, 28, 2), 11, -1],
	[TITLE, true, Rect2i(2, 3, 28, 2), 12, 0], [0, true, Rect2i(3, 7, 28, 4), 12, -1], [MISSION, true, Rect2i(3, 14, 28, 4), 12, -1],
]
const FIRST_SCRIPT: int = 314 ## Text bank.
const SCENES: int = 1 ## Lines of a script,
const ORDERS: int = 21
const NO_ORDER: int = 41
const PAIR: int = 2 ## as many to a page.
const SCENE_AREAS: Array[Rect2i] = [Rect2i(2, 3, 28, 2), Rect2i(2, 10, 28, 2)]
const ORDER_AREAS: Array[Rect2i] = [Rect2i(3, 5, 28, 4), Rect2i(3, 12, 28, 4)]
const PAGE_AREAS: Array[Rect2i] = [Rect2i(12, 17, 2, 2), Rect2i(14, 17, 1, 2), Rect2i(15, 17, 2, 2)]
const NAME_AREA := Rect2i(1, 6, 10, 2)
const SEX_X: int = 62
const LEVEL_AREA := Rect2i(2, 11, 10, 2)
const HELD_AREAS: Array[Rect2i] = [Rect2i(4, 15, 9, 2), Rect2i(13, 15, 12, 2)]
const ABILITY_AREAS: Array[Rect2i] = [Rect2i(4, 17, 9, 2), Rect2i(13, 17, 12, 2)]
const MOVES_AREA := Rect2i(16, 4, 12, 2)
const MOVES_APART: int = 3
const ICON_AT := Vector2i(44, 32)
const TYPES_AT: Array[Vector2i] = [Vector2i(24, 76), Vector2i(60, 76)]
const MOVE_TYPES_AT := Vector2i(228, 40)

var _film: int
var _scene: int ## The one being shot, from 1.
var _cast: Array
var _texts: PackedStringArray
var _script: PackedStringArray
var _scenes: int
var _leaf: int
var _number: Array[int] = [0, 0, 0] ## What each leaf shows: a pair of scenes, one of the cast.
var _cells: Gen4Cells
var _pressed: Dictionary[int, Gen4Sprite] = {}


func _dressed() -> Gen4BattleSkin:
	return Gen5BattleSkin.new(page, state)


func _cursor_row() -> int:
	return Row.CURSOR


func read(shoot: Gen5Shoot, cast: Array) -> void: ## Until it is left.
	_film = shoot.number
	_scene = shoot.turn
	_cast = cast
	_texts = data.gen4_names(&"film_titles")
	_script = data.gen4_text(FIRST_SCRIPT + _film)
	_scenes = _script.slice(ORDERS, NO_ORDER).find(_script[NO_ORDER])
	if _scenes < 0:
		_scenes = NO_ORDER - ORDERS
	if _scene > 0 and _scene <= _scenes:
		_number[Leaf.SCRIPT] = (_scene - 1) / PAIR
	_dress()
	_open_leaf(Leaf.SUMMARY)
	await fade(true)
	var place: int = Place.LEFT_TAB
	while _leaf != Leaf.SUMMARY or place != Place.BACK:
		if place == Place.BACK:
			_open_leaf(Leaf.SUMMARY)
		place = await _pick()
		await _press(place)
	await shut()


func _dress() -> void:
	var series: int = (FIRST_FILMS.filter(func(first: int) -> bool: return first <= _film).size() - 1) % SERIES
	surface.colours.load(files, ARCHIVE, BACK_COLOURS.x + series, 0, BACK_COLOURS.y)
	surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), WORDS_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	surface.colours.load(files, ARCHIVE, SCRIPT_COLOURS, SCRIPT_ROW, 1)
	surface.colours.load(files, ARCHIVE, BOX_COLOURS.x + series, BOX_ROW, BOX_COLOURS.y)
	var back: Gen4Layer = surface.layer(Layer.BACK)
	back.resize(64, 64)
	back.load_tiles(files, ARCHIVE, BACK_ART.x)
	back.load_map(files, ARCHIVE, BACK_ART.y)
	surface.set_priority(Layer.BACK, UNDER)
	surface.sprite_colours.load(files, ARCHIVE, BUTTONS.w, Row.BUTTONS, BUTTON_ROWS)
	Gen5Common.load_colours(data, surface.sprite_colours, Gen5Common.Icons.TYPE, Row.TYPES)
	surface.sprite_colours.put(Gen5Pics.icon_colours(data), Row.ICONS * Gen4Palette.ROW)
	_cells = Gen4Cells.open(files, ARCHIVE, BUTTONS.x, BUTTONS.y, BUTTONS.z)


# --- The leaves ------------------------------------------------------------------------------------------------------

func _open_leaf(leaf: int) -> void:
	_leaf = leaf
	surface.layer(Layer.BACK).scroll = LEAVES[leaf]
	_draw_leaf(0)


func _draw_leaf(at: int) -> void:
	var places: Array = PLACES[mini(_leaf, Leaf.SCRIPT)]
	var last: int = places.size() - 1
	show_buttons(places.map(func(place: int) -> Array: return [TOUCHED[place], Vector2i.ZERO, &"", FRAMED[place]]),
		range(places.size()).map(func(place: int) -> Array: return [place, place, maxi(place - 1, 0), mini(place + 1, last)]), at)
	_pressed.clear()
	for place: int in places:
		if BUTTONS_AT.has(place):
			_pressed[place] = sprite(loose(), _cells, SEQUENCES[place] + (2 if _is_end(place) else 0), BUTTONS_AT[place], Row.BUTTONS, 0)
	for index: int in TABS[_leaf].size():
		_write(_texts[TABS[_leaf][index][1]], Rect2i(1 + index * 13, 21, 10, 2), WORDS_ROW, LIGHT)
	if _leaf == Leaf.SUMMARY:
		for text: Array in SUMMARY:
			_write(_texts[text[0] + (_film if text[1] else 0)], text[2], text[3], INKS, text[4])
		return
	_lay_under(PLATE, PLATE_AT).parts = PLATE_PARTS
	if _leaf == Leaf.SCRIPT:
		_draw_scenes(_number[Leaf.SCRIPT])
	else:
		_draw_actor(_cast[_number[Leaf.CAST]])


func _draw_scenes(pair: int) -> void:
	_write(_script[0], HEAD, WORDS_ROW, LIGHT)
	for index: int in mini(PAIR, _scenes - pair * PAIR):
		var scene: int = pair * PAIR + index
		_write(_script[SCENES + scene], SCENE_AREAS[index], SCRIPT_ROW)
		_write(_script[ORDERS + scene], ORDER_AREAS[index], SCRIPT_ROW)
		if scene == _scene - 1:
			_lay_under(MARKER, MARKERS[index])
	var counted: Array[String] = ["%02d" % (pair + 1), _texts[Word.SLASH], "%02d" % _pages()]
	for index: int in counted.size():
		_write(counted[index], PAGE_AREAS[index], WORDS_ROW, INKS, -1, Gen5Font.of(data, Gen5Font.NUMBERS))


func _draw_actor(mon: Dictionary) -> void:
	var sex: int = Gen5Mon.gender(data, mon)
	_write(_texts[Word.CAST], HEAD, WORDS_ROW, LIGHT)
	var name: Gen4Window = _write(data.gen4_names(&"species_names")[mon["species"]], NAME_AREA, SCRIPT_ROW)
	if sex < SEXES.size():
		print_in(name, _texts[Word.MALE + sex], SEXES[sex], -1, Vector2i(SEX_X, 0))
	_write(Gen4Text.filled(_texts[Word.LEVEL], {0: str(mon["level"])}), LEVEL_AREA, SCRIPT_ROW)
	_write(_texts[Word.HELD], HELD_AREAS[0], SCRIPT_ROW)
	_write(data.gen4_names(&"item_names")[mon["item"]], HELD_AREAS[1], SCRIPT_ROW)
	_write(_texts[Word.ABILITY], ABILITY_AREAS[0], SCRIPT_ROW)
	_write(data.gen4_names(&"ability_names")[mon["ability"]], ABILITY_AREAS[1], SCRIPT_ROW)
	var row: int = Row.ICONS + Gen5Pics.icon_row(data, mon["species"], sex, mon["form"])
	bounce(sprite(loose(), Gen5Pics.icon(data, mon["species"], sex, mon["form"]), 1, ICON_AT, row, 1))
	var types: Array = Gen5Mon.types(data, mon)
	for index: int in 1 if types[0] == types[1] else 2:
		_put_type(types[index], TYPES_AT[index])
	for index: int in (mon["moves"] as Array).size():
		var move: int = mon["moves"][index]
		if move != 0:
			_write(data.gen4_names(&"move_names")[move], Rect2i(MOVES_AREA.position + Vector2i(0, index * MOVES_APART), MOVES_AREA.size), SCRIPT_ROW)
			_put_type(int(data.move(move)["type"]), MOVE_TYPES_AT + Vector2i(0, index * MOVES_APART * Nds2d.TILE))


func _write(text: String, area: Rect2i, row: int, inks: Vector3i = INKS, side: int = -1, font: Gen4Font = Gen5Font.of(data)) -> Gen4Window:
	var out: Gen4Window = box(loose(), area, row)
	out.colours(inks.x, inks.y, inks.z)
	out.write(font, text, 0 if side < 0 else (area.size.x * Nds2d.TILE - font.text_width(text)) / 2)
	return out


func _lay_under(sequence: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(_cells, sequence, at, UNDER)
	keep(loose(), out)
	bounce(out)
	return out


func _put_type(type: int, at: Vector2i) -> void:
	sprite(loose(), Gen5Common.cells(data, Gen5Common.Icons.TYPE, type), 0, at, Row.TYPES + Gen5Common.TYPE_ROWS[type], 1)


func paint(_button: int, _look: Look) -> void:
	pass


# --- The buttons -----------------------------------------------------------------------------------------------------

func _pages() -> int:
	return ceili(_scenes / float(PAIR))


func _is_end(place: int) -> bool:
	if _leaf == Leaf.CAST:
		return place != Place.BACK and _cast.size() <= 1
	return place == Place.BEFORE and _number[_leaf] == 0 or place == Place.AFTER and _number[_leaf] == _pages() - 1


func _pick() -> int:
	var places: Array = PLACES[mini(_leaf, Leaf.SCRIPT)]
	var button: int = NOTHING
	while button == NOTHING or _is_end(places[button]):
		await stepped
		button = _picked()
	page.sound(&"SEQ_SE_CANCEL2" if places[button] == Place.BACK else &"SEQ_SE_DECIDE2")
	return places[button]


func _press(place: int) -> void:
	if not BUTTONS_AT.has(place):
		await _press_tab(TABS[_leaf][place])
		return
	if place != Place.BACK:
		_number[_leaf] = posmod(_number[_leaf] + (1 if place == Place.AFTER else -1), _cast.size() if _leaf == Leaf.CAST else _pages())
		_draw_leaf(cursor.at)
	var button: Gen4Sprite = _pressed[place]
	button.play(SEQUENCES[place] + 1)
	while not button.finished():
		await stepped
		button.advance(1.0)
	button.play(SEQUENCES[place] + (2 if _is_end(place) else 0))


func _press_tab(tab: Array) -> void:
	var area := Rect2i(tab[0].position + LEAVES[_leaf] / Nds2d.TILE, tab[0].size)
	var back: Gen4Layer = surface.layer(Layer.BACK)
	await stepped
	back.repaint(area, tab[3])
	for tick: int in LIT * 2:
		if tick == LIT:
			back.repaint(area, TAB_ROW)
		await stepped
	_open_leaf(tab[2])
