class_name Gen4PokedexSearch
extends RefCounted

## Looking for species (`pokedex_search.c`): what the search goes by on the upper screen, over the
## [Gen4PokedexSearchPanel], then a ball that turns while it is under way.

enum Member { DEFAULT_COLOURS = 0, SEARCH_COLOURS = 5, TILES = 28, SUB_TILES = 29, MAP = 43, FIRST_METHOD_MAP = 44, SUB_MAP = 75 }
const METHOD_AT: Array[Vector2i] = [Vector2i(6, 6), Vector2i(6, 9), Vector2i(6, 12), Vector2i(6, 17)]
const ABOUT: Array[int] = [
	Gen4PokedexText.Entry.BY_ORDER, Gen4PokedexText.Entry.BY_NAME, Gen4PokedexText.Entry.BY_TYPE, Gen4PokedexText.Entry.BY_BODY,
]
const ABOUT_AREA := Rect2i(24, 8, 208, 32)
const LINE: int = 16
const VALUE := Vector2i(88, 80) ## Where the chosen are written, and how wide.
const VALUE_Y: Array[int] = [52, 77, 102, 120] ## Order, letters and two types.
const TEXT_ROW: int = 7
const BODY_AT := Vector2i(128, 164)
const FIRST_BODY: int = 2 ## Of the tags' shapes, the one before the first body.
const BALL_AT := Vector2i(128, 96)
const BALL: int = 17
const COLOURS: int = 3
const SEARCHING_Y: int = 128
const SHUTTER: int = 4
const SEARCHES: int = 32
const NOTHING: int = 64 ## Steps it is said that nothing was found.
enum Stage { ASK, SHUT, LOOK, OPEN }

var asked: StringName = &"" ## `&"close"`, or `&"found"` once the order lists what was looked for.
var page: Gen4Page
var _top: Gen4PokedexArt
var _bottom: Gen4PokedexArt
var _order: Gen4PokedexOrder
var _panel: Gen4PokedexSearchPanel
var _shutter: Gen4PokedexShutter
var _text: Gen4Window
var _body: Gen4Sprite
var _ball: Gen4Sprite
var _stage: Stage = Stage.ASK
var _left: int = 0
var _nothing: int = -1
var _by_keys: int = 2 ## As [member Gen4PokedexTabs.by_keys].


func _init(owner: Gen4Page, order: Gen4PokedexOrder, arts: Array[Gen4PokedexArt]) -> void:
	page = owner
	_order = order
	_top = arts[0]
	_bottom = arts[1]
	_panel = Gen4PokedexSearchPanel.new(_bottom, order, page.sound)


func open() -> void:
	asked = &""
	_stage = Stage.ASK
	_nothing = -1
	_order.clear_search()
	_top.clear()
	var colours: Gen4Palette = _top.surface.colours
	colours.load(_top.files, Gen4PokedexArt.ARCHIVE, Member.DEFAULT_COLOURS)
	colours.load(_top.files, Gen4PokedexArt.ARCHIVE, Member.SEARCH_COLOURS, 0, 1)
	_top.background(3, Member.TILES, Member.MAP)
	_top.background(2, Member.TILES, -1, 0)
	_shutter = Gen4PokedexShutter.new(_top, _order.national)
	_top.surface.set_priority(1, 1)
	_text = _top.page_text(1, TEXT_ROW)
	_body = _top.sprite(Gen4PokedexArt.TAGS, COLOURS, FIRST_BODY + 1, BODY_AT, 31, 2)
	_ball = _top.sprite(Gen4PokedexArt.TAGS, COLOURS, BALL, BALL_AT)
	_ball.visible = false
	_show()
	_bottom.clear()
	_bottom.surface.colours.load(_bottom.files, Gen4PokedexArt.ARCHIVE, Member.DEFAULT_COLOURS)
	_bottom.background(2, Member.SUB_TILES, Member.SUB_MAP)
	_panel.open()


func _show() -> void: ## All that was chosen.
	_top.background(3, Member.TILES, Member.MAP)
	_top.put_map(3, Member.FIRST_METHOD_MAP + _panel.method, METHOD_AT[_panel.method])
	_text.fill(0)
	_say(ABOUT[_panel.method] if _nothing < 0 else Gen4PokedexText.Entry.NONE_FOUND)
	var letters: int = Gen4PokedexText.Entry.ABC + _order.letters - 1 if _order.letters != 0 else Gen4PokedexText.Entry.NO_LETTERS
	_write_value(0, Gen4PokedexText.Entry.NUMERICAL + _order.order)
	_write_value(1, letters)
	var none: int = Gen4PokedexText.Entry.NO_TYPE if Gen4Layout.family(page.data.id) == &"diamond" else Gen4PokedexText.Entry.DASH
	for index: int in 2:
		var type: int = _order.types[index]
		_write_value(2 + index, Gen4PokedexSearchPanel.TYPE_WORDS[type] if type != 0 else none)
	_body.visible = _order.body != 0
	_body.play(FIRST_BODY + maxi(_order.body, 1))


func _say(entry: int) -> void:
	var font: Gen4Font = Gen4Font.of(page.data)
	var text: String = Gen4PokedexText.say(page.data, entry)
	_text.fill_rect(ABOUT_AREA, 0)
	_text.colours(2, 1, 0)
	var across: int = (ABOUT_AREA.size.x - font.text_width(text)) / 2
	_text.write(font, text, ABOUT_AREA.position.x + across, ABOUT_AREA.position.y + (ABOUT_AREA.size.y - (text.count("\n") + 1) * LINE) / 2)


func _write_value(index: int, entry: int) -> void:
	var font: Gen4Font = Gen4Font.of(page.data)
	var text: String = Gen4PokedexText.say(page.data, entry)
	_text.colours(4, 3, 0)
	_text.write(font, text, VALUE.x + (VALUE.y - font.text_width(text)) / 2, VALUE_Y[index])


func step(pad: Gen4Pad) -> void:
	match _stage:
		Stage.ASK: _step_asking(pad)
		Stage.SHUT, Stage.OPEN: _step_shutter()
		Stage.LOOK: _step_looking()


func _step_asking(pad: Gen4Pad) -> void:
	_by_keys = Gen4PokedexTabs.keys_after(pad, _by_keys, page.data.id)
	_panel.step(pad, _by_keys)
	if _panel.asked == &"close":
		asked = &"close"
	elif _panel.asked == &"ok":
		_stage = Stage.SHUT
		_shutter.move(Gen4PokedexShutter.GONE, Gen4PokedexShutter.SHUT)
		page.fade(0, Gen4Page.DARK, SHUTTER, 1, Callable(), [page.bottom])
	elif _panel.changed:
		_nothing = -1
		_show()
	elif _nothing >= 0:
		_nothing -= 1
		if _nothing < 0:
			_say(ABOUT[_panel.method])


func _step_shutter() -> void:
	_shutter.step()
	if _shutter.busy():
		return
	if _stage == Stage.OPEN:
		_stage = Stage.ASK
		return
	_stage = Stage.LOOK
	_left = SEARCHES
	page.sound(&"SEQ_SE_DP_Z_SEARCH")
	_top.surface.set_priority(1, 0)
	_top.surface.set_priority(2, 1)
	_text.fill(0)
	_text.colours(2, 1, 0)
	var text: String = Gen4PokedexText.say(page.data, Gen4PokedexText.Entry.SEARCHING)
	var font: Gen4Font = Gen4Font.of(page.data)
	_text.write(font, text, (Gen4Surface.SIZE.x - font.text_width(text)) / 2, SEARCHING_Y)
	_ball.visible = true
	_body.visible = false


func _step_looking() -> void:
	_left -= 1
	_ball.rotation = (SHUTTER - _left) * PI / SHUTTER
	if _left > 0:
		return
	_ball.visible = false
	if _order.sort(true):
		_order.at = 0
		_text.fill(0)
		asked = &"found"
		return
	_stage = Stage.OPEN
	_nothing = NOTHING
	_top.surface.set_priority(1, 1)
	_top.surface.set_priority(2, 0)
	_show()
	_shutter.move(Gen4PokedexShutter.SHUT, Gen4PokedexShutter.GONE)
	page.fade(Gen4Page.DARK, 0, SHUTTER, 1, Callable(), [page.bottom])
