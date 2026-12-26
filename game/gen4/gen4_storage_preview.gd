class_name Gen4StoragePreview
extends RefCounted

## What Sinnoh's upper screen tells, at its left, of the Pokémon pointed at or held
## (`preview_display.c`). Under its picture its item, its nature, its ability and its types take turns.

enum Page { ITEM, TYPES, NATURE, ABILITY }
enum Turn { STILL, START, DRAW, HOLD, SCROLL }
const SPECIES := Rect2i(0, 1, 10, 2)
const NUMBER := Rect2i(5, 3, 5, 1)
const NICKNAME := Rect2i(0, 16, 10, 3)
const INFO := Rect2i(1, 21, 12, 2)
const NAME_X: int = 2
const SIGN_X: int = 70
const LEVEL_AT := Vector2i(0, 16)
const DIGITS: int = 3
const PAPER: int = 15
const PICTURE := Vector2i(44, 84)
const PICTURE_ORDER: int = 40
const TYPE_AT := Vector2i(24, 176)
const TYPE_APART: int = 36
const TYPE_ROW: int = 10
const FRAME_AT := Vector2i(56, 176)
const HOLD: int = 80
const LINE: int = 16
const SPEED: int = 4
const MARKS_AT := Vector2i(4, 19)
const MARKS_ROW: int = 2 << 12
const MARK_SET: int = 152
const MARK_UNSET: int = 132

var surface: Gen4Surface
var data: GameData
var state: Gen4State
var _mon: Dictionary = {}
var _species: Gen4Window
var _number: Gen4Window
var _nickname: Gen4Window
var _info: Gen4Window
var _picture: Gen4Sprite
var _types: Array[Gen4Sprite] = []
var _turn: Turn = Turn.STILL
var _page: Page = Page.ITEM
var _waited: int = 0
var _scrolled: int = 0


func _init(screen: Gen4Surface, game_data: GameData, game_state: Gen4State) -> void:
	surface = screen
	data = game_data
	state = game_state
	_species = surface.window(2, SPECIES, 1)
	_species.colours(9, 6, PAPER)
	_number = surface.window(2, NUMBER, 1)
	_number.colours(9, 6, PAPER)
	_nickname = surface.window(2, NICKNAME, 3)
	_info = surface.window(2, INFO, 1)
	_info.colours(9, 6, 0)
	Gen4TypeIcons.load_colours(surface.sprite_colours, data, TYPE_ROW)
	var frame: Gen4Cells = Gen4Cells.from_bytes(data.gen4_files().unpacked(Gen4StorageView.ARCHIVE, 15), data.gen4_files().unpacked(Gen4StorageView.ARCHIVE, 16), PackedByteArray())
	surface.sprite(frame, 0, FRAME_AT, 3, 47)


func show(mon: Dictionary) -> void: ## `{}` for nobody.
	_mon = mon
	for window: Gen4Window in [_species, _number, _nickname]:
		window.fill(PAPER)
	_info.fill(0)
	_drop_types()
	if _picture != null:
		_picture.free()
		_picture = null
	draw_marks()
	_turn = Turn.STILL
	if mon.is_empty():
		return
	var font: Gen4Font = Gen4Font.of(data)
	_species.write(font, mon["nickname"] if mon["egg"] else data.gen4_names(&"species_names")[mon["species"]], NAME_X)
	_draw_picture()
	if mon["egg"]:
		return
	_draw_name(font)
	_turn = Turn.START
	_draw_page(Page.ITEM, 0)


func _draw_name(font: Gen4Font) -> void:
	_nickname.colours(1, 2, PAPER)
	_nickname.write(font, _mon["nickname"], NAME_X)
	Gen4Digits.mark(_nickname, data, Gen4Digits.Mark.LEVEL, LEVEL_AT)
	Gen4Digits.number(_nickname, data, _mon["level"], LEVEL_AT + Vector2i(2 * Nds2d.TILE, 0), DIGITS)
	var gender: int = Gen4Mon.gender(data, _mon)
	if gender != Gen4Mon.GENDERLESS and (int(_mon["species"]) not in Gen4PartyPanels.NIDORAN or Gen4Mon.has_nickname(data, _mon)):
		var female: bool = gender == Gen4Pics.FEMALE
		_nickname.colours(3 if female else 7, 4 if female else 8, PAPER)
		_nickname.write(font, data.gen4_text(Gen4Storage.MESSAGES[Gen4Layout.family(data.id)])[Gen4Storage.Says.FEMALE if female else Gen4Storage.Says.MALE], SIGN_X)
	var number: int = Gen4SummaryRules.dex_number(data, state, _mon["species"])
	if number != 0:
		Gen4Digits.mark(_number, data, Gen4Digits.Mark.NUMBER, Vector2i.ZERO)
		for place: int in DIGITS:
			Gen4Digits.number(_number, data, number / int(pow(10, DIGITS - 1 - place)) % 10, Vector2i((2 + place) * Nds2d.TILE, 0))


func _draw_picture() -> void:
	var drawn: Array = Gen4SummaryRules.picture(data, _mon)
	_picture = surface.sprite(drawn[0], 0, PICTURE, 1, PICTURE_ORDER)
	_picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	_picture.palette.put(drawn[1])


func draw_marks() -> void:
	var marks: int = int(_mon.get("markings", 0))
	for mark: int in Gen4StorageMenu.MARKINGS:
		surface.layer(2).put_entry(MARKS_AT.x + mark, MARKS_AT.y, MARKS_ROW | mark + (MARK_SET if marks >> mark & 1 != 0 else MARK_UNSET))


func step() -> void: ## `PCMonPreviewDisplay_RotationTask`
	match _turn:
		Turn.START:
			_page = Page.ITEM
			_waited = 0
			_turn = Turn.DRAW
		Turn.DRAW:
			_turn = Turn.HOLD
		Turn.HOLD:
			_waited += 1
			if _waited > HOLD:
				_scrolled = 0
				_turn = Turn.SCROLL
				_draw_both()
		Turn.SCROLL:
			_scrolled += SPEED
			_draw_both()
			if _scrolled >= LINE:
				_page = (_page + 1) % Page.size() as Page
				_waited = 0
				_turn = Turn.HOLD


func _draw_both() -> void:
	_info.fill(0)
	_drop_types()
	_draw_page(_page, -_scrolled)
	_draw_page((_page + 1) % Page.size() as Page, LINE - _scrolled)


func _draw_page(page: Page, y: int) -> void:
	if absi(y) >= LINE:
		return
	match page:
		Page.ITEM:
			_write(Gen4StoragePreview.item_name(data, _mon), y)
		Page.NATURE:
			_write(data.gen4_names(&"nature_names")[Gen4Mon.nature(_mon)], y)
		Page.ABILITY:
			_write(data.gen4_names(&"ability_names")[Gen4Mon.ability(data, _mon)], y)
		Page.TYPES:
			var types: Array = Gen4Mon.types(data, _mon)
			for index: int in 1 if types[0] == types[1] else 2:
				var icon: Gen4Sprite = surface.sprite(Gen4TypeIcons.type(data, types[index]), 0, TYPE_AT + Vector2i(index * TYPE_APART, y), 3, 46)
				icon.row = TYPE_ROW + Gen4TypeIcons.TYPE_ROWS[types[index]]
				_types.append(icon)


func _write(text: String, y: int) -> void:
	_info.write(Gen4Font.of(data), text, 0, y)


func _drop_types() -> void:
	for icon: Gen4Sprite in _types:
		icon.free()
	_types = []


static func item_name(game_data: GameData, mon: Dictionary) -> String:
	if int(mon["item"]) != 0:
		return game_data.gen4_names(&"item_names")[mon["item"]]
	return game_data.gen4_text(Gen4Storage.MESSAGES[Gen4Layout.family(game_data.id)])[Gen4Storage.Says.NO_ITEM]
