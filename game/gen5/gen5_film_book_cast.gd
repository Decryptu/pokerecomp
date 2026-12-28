class_name Gen5FilmBookCast
extends RefCounted

## What the book of films tells of one (`pokestar_book.c`): a page for who plays in it, and one for each of the costar's Pokémon.

enum Text { CAST = 129, ITEM, ABILITY, MALE = 133, FEMALE, LEVEL, SLASH = 142, ROLE }
const WALLS: Array[Vector2i] = [Vector2i(256, 0), Vector2i.ZERO] ## The cast's, and a Pokémon's.
const ARROWS_AT: Array[Vector2i] = [Vector2i(96, 168), Vector2i(148, 168)]
const HEADING := Rect2i(2, 1, 28, 2)
const HEADING_ROW: int = 10
const LABELS: Array[Rect2i] = [Rect2i(1, 15, 15, 2), Rect2i(1, 17, 15, 2), Rect2i(1, 19, 15, 2)] ## The role, the star's and the costar's.
const NAME := Rect2i(1, 6, 10, 2)
const LEVEL := Rect2i(2, 11, 10, 2)
const ITEM: Array[Rect2i] = [Rect2i(4, 15, 12, 2), Rect2i(13, 15, 12, 2)]
const ABILITY: Array[Rect2i] = [Rect2i(4, 17, 12, 2), Rect2i(13, 17, 12, 2)]
const MOVES: Array[Rect2i] = [Rect2i(16, 4, 12, 2), Rect2i(16, 7, 12, 2), Rect2i(16, 10, 12, 2), Rect2i(16, 13, 12, 2)]
const SIGN_X: int = 62
const SIGN_INKS: Array[Vector2i] = [Vector2i(6, 5), Vector2i(4, 3)]
const INKS := Vector2i(1, 2)
const HEADING_INKS := Vector2i(15, 2)
const ICONS_AT: Array[Vector2i] = [
	Vector2i(160, 40), Vector2i(216, 48), Vector2i(160, 80), Vector2i(216, 88), Vector2i(160, 120), Vector2i(216, 128),
]
const ICON_AT := Vector2i(44, 32)
const TYPES_AT: Array[Vector2i] = [Vector2i(24, 76), Vector2i(60, 76)]
const MOVE_TYPES_AT := Vector2i(228, 40)
const MOVE_STEP: int = 24
const TRAINER_AT := Vector2i(60, 64)
const STRIP_AT := Vector2i(128, 96)
const STRIP_SHARE := Vector2i(8, 3)
const NUMBERS_AT := Vector2i(128, 184)
const NUMBER_STEP: int = 10
const PLACE: int = 1 ## Among the backgrounds.
const ROWS := Gen5FilmBookPage.SpriteRow

var _page: Gen5FilmBookPage
var _data: GameData
var _text: PackedStringArray
var _cast: Array
var _role: String
var _actor: String
var _trainer: int
var _shown: Array[Node] = []


func _init(page: Gen5FilmBookPage, state: Gen5State, film: int) -> void:
	_page = page
	_data = page.data
	_text = page.texts
	var studio := Gen5Studio.new(_data.gen4_files(), state)
	var shoot := Gen5Shoot.new(_data.gen4_files(), film, 0)
	var girl: bool = state.gender == 1
	_cast = studio.cast(_data, film, true)
	_role = _data.gen4_text(shoot.script(girl))[1]
	_actor = studio.actor_name(film, true)
	_trainer = shoot.trainer_class(girl, false)
	Gen5Common.load_colours(_data, page.bottom.sprite_colours, Gen5Common.Icons.TYPE, ROWS.TYPES)
	page.bottom.sprite_colours.put(Gen5Pics.icon_colours(_data), 0, Gen4Palette.ROW * 3)


func tell() -> void: ## Until the way back is taken.
	for index: int in ARROWS_AT.size():
		_page.place_arrow(Gen5FilmBookPage.ARROWS[index], ARROWS_AT[index])
	_page.bar.enable_all(true)
	var at: int = 0
	var pushed: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while pushed != Gen5TouchBar.Round.RETURN:
		_show(at)
		pushed = Gen5TouchBar.Round.NONE
		while pushed == Gen5TouchBar.Round.NONE:
			await _page.stepped
			pushed = _page.heed()
		at = posmod(at + (1 if pushed == Gen5TouchBar.Round.RIGHT else -1), _cast.size() + 1)
	_clear()


func _clear() -> void:
	for node: Node in _shown:
		node.queue_free()
	_shown.clear()


func _show(at: int) -> void:
	_clear()
	_page.bottom.layer(Gen5FilmBookPage.Ground.WALL).scroll = WALLS[mini(at, 1)]
	var strip: Gen4Sprite = _page.mark(Gen5FilmBookPage.Look.STRIP, STRIP_AT)
	strip.parts = STRIP_SHARE
	_shown.append(strip)
	_write(HEADING, _text[Text.CAST], HEADING_INKS, HEADING_ROW)
	var numbers: Array[String] = [str(at + 1), _text[Text.SLASH], str(_cast.size() + 1)]
	for index: int in numbers.size():
		var cells: Gen4Cells = Gen5Common.text_cells(Gen5Font.of(_data, Gen5Font.SMALL), Vector2i(2, 2), [[numbers[index], 0, 0]], HEADING_INKS)
		_sprite(cells, NUMBERS_AT + Vector2i(index * NUMBER_STEP, 0), ROWS.TEXT)
	if at == 0:
		_show_cast()
	else:
		_show_mon(_cast[at - 1])


func _show_cast() -> void:
	for index: int in LABELS.size():
		_write(LABELS[index], [_text[Text.ROLE], _role, _actor][index]).position.x += 1
	for index: int in _cast.size():
		_icon(_cast[index], ICONS_AT[index])
	var still: Array = Gen5Pics.trainer_still(_data, _trainer)
	_page.bottom.sprite_colours.put(still[1], ROWS.TRAINER * Gen4Palette.ROW, Gen4Palette.ROW)
	_sprite(still[0], TRAINER_AT, ROWS.TRAINER)


func _show_mon(mon: Dictionary) -> void:
	var name: Gen4Window = _write(NAME, Gen4Records.species_name(_data, int(mon.species)))
	var sex: int = Gen5Mon.gender_of(_data, int(mon.species), int(mon.personality))
	if sex < SIGN_INKS.size():
		name.colours(SIGN_INKS[sex].x, SIGN_INKS[sex].y, 0)
		name.write(Gen5Font.of(_data), _text[Text.MALE + sex], SIGN_X, 0)
	_write(LEVEL, Gen4Text.filled(_text[Text.LEVEL], {0: str(int(mon.level))}))
	_write(ITEM[0], _text[Text.ITEM])
	_write(ITEM[1], _data.gen4_names(&"item_names")[int(mon.item)])
	_write(ABILITY[0], _text[Text.ABILITY])
	_write(ABILITY[1], _data.gen4_names(&"ability_names")[int(mon.ability)])
	_icon(mon, ICON_AT)
	var types: Array = Gen5Mon.types(_data, mon)
	for index: int in 1 if types[0] == types[1] else 2:
		_type(int(types[index]), TYPES_AT[index])
	for index: int in mini(mon.moves.size(), MOVES.size()):
		var move: int = int(mon.moves[index])
		_write(MOVES[index], Gen4Records.move_name(_data, move))
		_type(int(_data.move(move).type), MOVE_TYPES_AT + Vector2i(0, index * MOVE_STEP))


func _write(area: Rect2i, text: String, inks: Vector2i = INKS, row: int = Gen5FilmBookPage.Row.WORDS) -> Gen4Window:
	var out: Gen4Window = _page.bottom.window(Gen5FilmBookPage.Ground.WORDS, area, row)
	out.colours(inks.x, inks.y, 0)
	out.write(Gen5Font.of(_data), text)
	_shown.append(out)
	return out


func _sprite(cells: Gen4Cells, at: Vector2i, row: int) -> Gen4Sprite:
	var out: Gen4Sprite = _page.bottom.sprite(cells, 0, at, PLACE)
	out.row = row
	_shown.append(out)
	return out


func _icon(mon: Dictionary, at: Vector2i) -> void: ## In its second form, if it has one.
	var sex: int = Gen5Mon.gender_of(_data, int(mon.species), int(mon.personality))
	_sprite(Gen5Pics.icon(_data, int(mon.species), sex, 1), at, Gen5Pics.icon_row(_data, int(mon.species), sex)).play(1)


func _type(type: int, at: Vector2i) -> void:
	_sprite(Gen5Common.cells(_data, Gen5Common.Icons.TYPE, type), at, ROWS.TYPES + Gen5Common.type_row(_data, type))
