class_name Gen4UndergroundList
extends RefCounted
## A list of the Underground over the lower screen (`underground/item_list_menu.c`): a pocket or a merchant's wares,
## with a text about the chosen row in the message box, perhaps its price and a title beside it, and SELECT to move a
## row to another place. Its keys are those of the row `underground_list`, see [Gen4FieldRequests].

const POCKET := Rect2i(19, 3, 12, 12)
const PRICE := Rect2i(1, 12, 12, 4)
const TITLE := Rect2i(1, 1, 7, 4)
const TEXT_X: int = 8
const MARGIN: int = 1
const MOVING := Vector2i(8, 9) ## The colours of the cursor left where a row is taken from.
const ARROWS: StringName = &"fld_comact"
const ARROWS_X: int = 200
const ARROWS_AT := Vector2i(20, 122) ## Their heights beside a pocket.
const HEARD: StringName = &"SEQ_SE_DP_SELECT"

var list: Gen4List
var _page: Gen4FieldPage
var _row: Dictionary
var _windows: Array[Gen4Window] = []
var _price: Gen4Window
var _arrows: Array[Gen4Sprite] = []
var _from: int = -1 ## The row being moved.
var _seen := Vector2i.ZERO ## The list's place when the mark for it was last drawn.


func _init(page: Gen4FieldPage, row: Dictionary) -> void:
	_page = page
	_row = row
	var area: Rect2i = row.get("area", POCKET)
	var rows: Array = row["rows"]
	var shown: int = mini(area.size.y / 2, rows.size())
	var place: Vector2i = row.get("place", Vector2i.ZERO)
	if place.x + shown >= rows.size():
		place.x = rows.size() - shown
	list = Gen4List.new(_window(area), Gen4Font.of(page.data), rows, shown, Vector2i(place.x, mini(place.y, shown - 1)))
	list.pager = Gen4List.Pager.PAD
	list.text_x = TEXT_X
	if row.has("dull"):
		list.drawn = _ink
	if row.has("prices"):
		_price = _window(PRICE)
	if row.has("title"):
		_window(row.get("title_area", TITLE)).write(list.font, row["title"], 0 if row.has("title_area") else MARGIN, 0 if row.has("title_area") else MARGIN)
	if row.has("arrows"):
		_make_arrows(row["arrows"])
	list.draw()
	_tell()


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = _page.text_window(_page.top, Gen4Talk.LAYER, area)
	out.frame(_page.data, Gen4Window.Frame.FIELD)
	out.fill(Gen4Font.PAPER)
	_windows.append(out)
	return out


func _make_arrows(heights: Vector2i) -> void: ## `ScrollPrompts_New`
	var files: Gen4Files = _page.files
	var colours := Gen4Palette.new()
	colours.load(files, ARROWS, 0)
	for way: int in 2:
		var arrow: Gen4Sprite = _page.top.sprite(Gen4Cells.open(files, ARROWS, 1, 2, 3), way, Vector2i(ARROWS_X, heights[way]))
		arrow.palette = colours
		arrow.speed = 1.0
		_arrows.append(arrow)
	_point()


func _point() -> void:
	if not _arrows.is_empty():
		_arrows[0].visible = list.top > 0
		_arrows[1].visible = list.top + list.shown < list.rows.size()


func _ink(value: int, _y: int) -> void: ## `UndergroundMenu_ColorPlacedGoods`
	list.window.colours(Gen4Font.SHADOW if value >= 0 and _row["dull"][value] else Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)


func _tell() -> void:
	if _row.has("helps"):
		_page.talk.say(_row["helps"][list.index()], {"instant": true})
	if _price != null:
		_price.fill(Gen4Font.PAPER)
		_price.write(list.font, _row["price_title"], MARGIN, MARGIN)
		_price.write(list.font, _row["prices"][list.index()], MARGIN, MARGIN + Gen4Font.HEIGHT)


func step(pad: Gen4Pad) -> int: ## As [method Gen4List.step].
	if _row.has("moves") and _moves(pad):
		return Gen4List.NOTHING
	var out: int = list.step(pad)
	if list.moved or out != Gen4List.NOTHING and out not in _row.get("silent", []):
		_page.sound(HEARD)
	if list.moved:
		_tell()
		_point()
	return out


func _moves(pad: Gen4Pad) -> bool: ## Whether the step is spent on it.
	var last: bool = list.index() == list.rows.size() - 1
	if _from < 0:
		if not pad.hit(PokeButton.SELECT):
			return false
		_page.sound(HEARD)
		if not last:
			_from = list.index()
			_seen = Vector2i(list.top, list.at)
		return true
	_mark()
	if not pad.hit(PokeButton.A) and not pad.hit(PokeButton.SELECT):
		return false
	_page.sound(HEARD)
	if last or list.index() == _from:
		return true
	_set_down(list.index())
	return true


func _mark() -> void: ## `UndergroundItemListMenu_DrawCursor`
	var place := Vector2i(list.top, list.at)
	if place == _seen:
		return
	_seen = place
	if _from >= list.top and _from < list.top + list.shown:
		list.window.colours(MOVING.x, MOVING.y, Gen4Font.PAPER)
		list.window.write(list.font, Gen4List.CURSOR, 0, (_from - list.top) * list.line)
		list.window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)


func _set_down(after: int) -> void: ## The text about the row stays as it was, the cartridge's mistake.
	Gen4Underground.move(_row["moves"], _from, after)
	if _row.has("moved"):
		(_row["moved"] as Callable).call(_from, after)
	for also: String in ["rows", "helps", "dull"]:
		if not _row.has(also):
			continue
		var column: Array = Array(_row[also])
		Gen4Underground.move(column, _from, after)
		_row[also] = column
	for index: int in _row["rows"].size() - 1:
		_row["rows"][index] = [_row["rows"][index][0], index]
	list.rows = _row["rows"]
	_from = -1
	list.draw()


func stays(chosen: int) -> bool: ## Until the next one opens.
	return _row.get("stays", false) or chosen in _row.get("stays_for", [])


func close() -> void:
	for window: Gen4Window in _windows:
		window.get_parent().remove_child(window)
		window.free()
	for arrow: Gen4Sprite in _arrows:
		arrow.free()
	_windows.clear()
	_arrows.clear()
