class_name Gen5SummaryRibbons
extends RefCounted

## The last page of Unova's summary (`p_sta_ribbon.c`): a list of the Pokémon's ribbons on the touch screen, by
## class and number, and on the upper one the picture, the name and the story of the one that is looked at.

const CLASS_TEXTS: int = 160 ## After every name and every story.
const CLASSES: int = 5
const ROW_BYTES: int = 16 ## In the ribbon table.
const FIRSTS: Dictionary[String, int] = {"contest": 0x78, "hoenn": 0x4D, "sinnoh": 0x19} ## What a Pokémon's first ribbon of each set is called.
const ROW_TILES := Vector2i(17, 3)
const ROW: int = 24
const LEFT: int = 8
const TOP: int = 8
const RIGHT: int = 144
const BOTTOM: int = 152
const SHOWN: int = 6
const ROWS: int = 8 ## Kept drawn, with those that come in.
const TEXT_AT := Vector2i(10, 6)
const NAME_AT := Vector2i(41, 57)
const ABOUT_AT := Vector2i(9, 129)
const ICON_AT := Vector2i(128, 100)
const HUSH: int = 3

var looking: bool = false
var _view: Gen5SummaryView
var _page: Gen4Page
var _ribbons: Array[int] = []
var _names: PackedStringArray = []
var _texts: PackedStringArray
var _at: int = -1
var _scroll: int = 0
var _speed: int = 0
var _pen: int = -1 ## Its row on the screen while it drags the list.
var _by_pen: bool = false
var _hush: int = 0
var _rows: Array[Gen4Sprite] = []
var _drawn: Dictionary[int, bool] = {} ## The rows on show, and whether each is the chosen one.
var _pictures: Array[Image] = [] ## A row, and the chosen one.
var _icon: Gen4Sprite


func _init(view: Gen5SummaryView, page: Gen4Page) -> void:
	_view = view
	_page = page
	_texts = view.data.gen4_names(&"ribbon_names")
	var pixels: PackedByteArray = Nds2d.characters(page.files.unpacked(Gen5SummaryView.ARCHIVE, view.member(Gen5SummaryView.Member.ROW_TILES)))["pixels"]
	for picture: int in 2:
		var size: int = ROW_TILES.x * ROW_TILES.y
		_pictures.append(Nds2d.tiles_to_image(pixels, ROW_TILES.x, picture * size, size))


static func listed(files: Gen4Files, mon: Dictionary) -> Array[int]: ## Rows of the ribbon table, in its order.
	var table: PackedByteArray = files.member(&"table/ribbons")
	var words: Dictionary = mon.get("ribbons", {})
	var out: Array[int] = []
	for number: int in table.size() / ROW_BYTES:
		var own: int = table.decode_u32(number * ROW_BYTES)
		for word: String in FIRSTS:
			if own >= FIRSTS[word]:
				if int(words.get(word, 0)) >> (own - FIRSTS[word]) & 1 != 0:
					out.append(number)
				break
	return out


func open(mon: Dictionary) -> void:
	_view.show_backgrounds(Gen5SummaryView.Member.RIBBON_LOWER, Gen5SummaryView.Member.RIBBON_UPPER, Gen5SummaryView.Member.RIBBON_HEADER)
	_ribbons = listed(_page.files, mon)
	_names.clear()
	var counts := PackedInt32Array()
	counts.resize(CLASSES)
	for number: int in _ribbons:
		var kind: int = _table(number, 12) & 0xFF
		counts[kind] += 1
		_names.append(Gen4Text.filled(_texts[CLASS_TEXTS + kind], {0: "%02d" % counts[kind]}))
	_scroll = 0
	_speed = 0
	_at = -1
	looking = false
	_show_rows()


func close() -> void:
	_drop_rows()
	_drop_icon()
	looking = false


func _drop_rows() -> void:
	for row: Gen4Sprite in _rows:
		Gen4Talk.drop(row)
	_rows.clear()
	_drawn.clear()


func _drop_icon() -> void:
	if _icon != null:
		Gen4Talk.drop(_icon)
		_icon = null


func _table(number: int, at: int) -> int:
	return _page.files.member(&"table/ribbons").decode_u16(number * ROW_BYTES + at)


# --- What is shown --------------------------------------------------------------------------------------------

func _show_rows() -> void:
	var first: int = _scroll / ROW
	var wanted: Dictionary[int, bool] = {}
	for index: int in range(first, mini(first + ROWS, _ribbons.size())):
		wanted[index] = index == _at
	if wanted != _drawn:
		if not _drawn.is_empty() and wanted.keys() != _drawn.keys() and _hush == 0:
			_page.sound(&"SEQ_SE_SYS_06")
			_hush = HUSH
		_drop_rows()
		_drawn = wanted
		for index: int in wanted:
			_rows.append(_row_of(index))
	for place: int in _rows.size():
		_rows[place].position.y = TOP + (first + place) * ROW - _scroll + ROW / 2


func _row_of(index: int) -> Gen4Sprite:
	var cells: Gen4Cells = Gen5Common.text_cells(_view.font, ROW_TILES, [[_names[index], TEXT_AT.x, TEXT_AT.y]], Gen5SummaryView.INK, _pictures[int(index == _at)])
	return Gen5SummaryView.put(_view.bottom, cells, 0, Vector2i(LEFT + ROW_TILES.x * Nds2d.TILE / 2, 0), Gen5SummaryView.Row.PLATE_TEXT, 2)


func _show_ribbon() -> void:
	var number: int = _ribbons[_at]
	_drop_icon()
	_view.show_upper(Gen5SummaryView.Member.RIBBON_DETAIL, Gen5SummaryView.Member.RIBBON_HEADER)
	_icon = Gen5SummaryView.put(_view.top, _view.ribbon_cells(_table(number, 4)), 0, ICON_AT, Gen5SummaryView.UpperRow.RIBBONS + _table(number, 6))
	_view.write(_view.above, _texts[_table(number, 8)], NAME_AT)
	_view.write(_view.above, _texts[_table(number, 10)], ABOUT_AT)
	_show_rows()


# --- What the player does -------------------------------------------------------------------------------------

func step(pad: Gen4Pad, back: bool) -> void: ## `PokemonStatusRibbon_HandleInput`
	_hush = maxi(_hush - 1, 0)
	var under: int = _under(pad)
	if not looking:
		if under >= 0 or pad.hit(PokeButton.A):
			_page.sound(&"SEQ_SE_DECIDE1")
			looking = true
			_take(pad, under)
	elif back or pad.hit(PokeButton.B):
		_page.sound(&"SEQ_SE_CANCEL1")
		looking = false
		_at = -1
		_drop_icon()
		_view.show_upper(Gen5SummaryView.Member.RIBBON_UPPER, Gen5SummaryView.Member.RIBBON_HEADER)
	elif not _step_keys(pad):
		if under >= 0:
			_take(pad, under)
		else:
			_step_pen(pad)
	_show_rows()


func _take(pad: Gen4Pad, under: int) -> void:
	_by_pen = under >= 0
	_pen = pad.touch.y if _by_pen else -1
	_speed = 0
	_at = under if _by_pen else _first_whole()
	_show_ribbon()


func _first_whole() -> int:
	return (_scroll + ROW - 1) / ROW


func _under(pad: Gen4Pad) -> int:
	if not pad.touched_in(Rect2i(LEFT, 0, RIGHT - LEFT, BOTTOM)):
		return -1
	var index: int = floori(float(pad.touch.y - TOP + _scroll) / ROW)
	return index if index >= 0 and index < _ribbons.size() else -1


func _step_keys(pad: Gen4Pad) -> bool:
	var by: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	if by == 0 and not (_by_pen and pad.hit(PokeButton.A)):
		return false
	if _by_pen:
		_by_pen = false
		_speed = 0
		var y: int = TOP + _at * ROW - _scroll
		if y < -4 or y > BOTTOM - ROW:
			_at = _first_whole()
	elif _at + by < 0 or _at + by >= _ribbons.size():
		return true
	else:
		_at += by
		_move(mini(TOP + _at * ROW - _scroll - TOP, 0) + maxi(_at * ROW - _scroll - (SHOWN - 1) * ROW, 0))
	_page.sound(&"SEQ_SE_SELECT1")
	_show_ribbon()
	return true


func _move(by: int) -> void:
	_scroll = clampi(_scroll + clampi(by, -ROW, ROW), 0, maxi(_ribbons.size() - SHOWN, 0) * ROW)


func _step_pen(pad: Gen4Pad) -> void: ## The list follows it, and glides on when it is lifted.
	if _pen >= 0 and pad.touch != Gen4Pad.NO_TOUCH and pad.touch.x > LEFT and pad.touch.x < RIGHT:
		var by: int = _pen - pad.touch.y
		_pen = pad.touch.y
		_move(by)
		var slower: bool = signi(by) in [0, signi(_speed)] and absi(by) < absi(_speed)
		_speed = (_speed + by) / 2 if slower else by
		return
	_pen = -1
	for tick: int in 2:
		if _speed != 0:
			_speed -= signi(_speed)
			_move(_speed / 2)
