class_name Gen4HeartGoldPokedexDetails
extends RefCounted

## The pages behind an entry of Johto's Pokédex and the bar that leads from one to another (`ov18_021EC1DC`):
## where the species lives, its size, its forms, and the way back.

enum Tab { AREA, SIZE, FORMS, BACK }
enum Colours { LOWER = 2, UPPER = 18 }
const BAR: int = 11
const BAR_TILES: int = 4
const BAR_AT: int = 20
const BUTTON := Vector2i(8, 4)
const DEAD: int = 11 ## Rows of colours: of a button that cannot be used, and of one pressed and at rest.
const PRESSED := Vector2i(6, 0)
const CURSOR: int = 3
const CURSOR_AT := Vector2i(32, 176)
const TAB_STEP: int = 64
const TOUCHED := Rect2i(7, 168, 51, 16)
const FADE: int = 4
const COMPARE_FADE: int = 8

var closed: bool = false
var tab: Tab = Tab.AREA
var _page: Gen4HeartGoldPokedexPage
var _view: Gen4HeartGoldPokedexView
var _caught: bool


func _init(page: Gen4HeartGoldPokedexPage) -> void:
	_page = page
	_caught = page.state.dex_caught.has(page.order.current())
	_open()


func _clear() -> void:
	for index: int in 2:
		var art: Gen4HeartGoldPokedexArt = [_page.lower, _page.upper][index]
		art.clear()
		art.surface.colours.load(_page.files, art.archive, [Colours.LOWER, Colours.UPPER][index])


func _open() -> void:
	_clear()
	match tab:
		Tab.AREA: _view = Gen4HeartGoldPokedexArea.new(_page)
		Tab.SIZE: _view = Gen4HeartGoldPokedexSize.new(_page)
		Tab.FORMS: _view = Gen4HeartGoldPokedexForms.new(_page)
		Tab.BACK: _view = Gen4HeartGoldPokedexReturn.new(_page)
	_page.lower.surface.set_priority(2, 2)
	_page.lower.background(1, BAR_TILES, -1, 0)
	_page.lower.strip(1, BAR, BAR_AT)
	if not _caught:
		_page.lower.surface.layer(1).repaint(_button(Tab.SIZE), DEAD)
	_page.lower.button(CURSOR, CURSOR_AT + Vector2i(TAB_STEP * tab, 0), 10, 0, 0)
	_view.open()


func _button(of: Tab) -> Rect2i:
	return Rect2i(Vector2i(BUTTON.x * of, BAR_AT), BUTTON)


func step(pad: Gen4Pad) -> void:
	if _view.lit():
		return
	if not _view is Gen4HeartGoldPokedexCompare and _press(pad):
		return
	_view.step(pad)
	var asked: StringName = _view.asked
	_view.asked = &""
	match asked:
		&"again": _page.fade(0, Gen4Page.DARK, FADE, 1, _reopen)
		&"grid": _close()
		&"compare", &"forms": _page.fade(0, Gen4Page.DARK, COMPARE_FADE, 1, _change_view.bind(asked))


func _press(pad: Gen4Pad) -> bool:
	var to: int = -1
	for each: int in Tab.size():
		if pad.touched_in(Rect2i(TOUCHED.position + Vector2i(TAB_STEP * each, 0), TOUCHED.size)):
			to = each
	if to < 0:
		return _press_keys(pad)
	if to == Tab.BACK:
		_leave()
	elif to != Tab.SIZE or _caught:
		_view.chosen(true)
		_view.light(1, _button(to), PRESSED, _go.bind(to) if to != tab else Callable())
	return true


func _press_keys(pad: Gen4Pad) -> bool:
	var way: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	if pad.hit(PokeButton.B):
		_leave()
	elif way != 0:
		var to: int = posmod(tab + way, Tab.size())
		if to == Tab.SIZE and not _caught:
			to += way
		_view.chosen(false)
		_go(to)
	else:
		return false
	return true


func _leave() -> void:
	_page.sound(&"SEQ_SE_GS_GEARCANCEL")
	_view.light(1, _button(Tab.BACK), PRESSED, _close)


func _close() -> void:
	_page.fade(0, Gen4Page.DARK, FADE, 1, func() -> void: closed = true)


func _go(to: int) -> void:
	tab = to as Tab
	_page.fade(0, Gen4Page.DARK, FADE, 1, _reopen)


func _reopen() -> void:
	_open()
	_page.fade(Gen4Page.DARK, 0, FADE)


func _change_view(to: StringName) -> void: ## Forms are compared without the bar.
	if to == &"compare":
		var forms: Gen4HeartGoldPokedexForms = _view
		_clear()
		_view = Gen4HeartGoldPokedexCompare.new(_page)
		(_view as Gen4HeartGoldPokedexCompare).show_looks(forms.looks, forms.at())
	else:
		_open()
	_page.fade(Gen4Page.DARK, 0, COMPARE_FADE)
