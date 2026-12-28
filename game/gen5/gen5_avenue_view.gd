class_name Gen5AvenueView
extends Gen5CounterView

## A list of Join Avenue's goods or people (`scrcmd_resort_shop.c`).

enum Text { CANCEL = 12, PRICE, SOLD, MONEY = 26, PURSE, HELD = 29, ASSISTANT_ROW = 35, SHOP_ROW, ASSISTANT, KEEPER = 42 }
enum Mark { WITHIN = 1, BELOW, ABOVE }

const PURSE_PANEL := Rect2i(0, 0, 11, 17)
const PERSON_AT := Vector2(18, 168)
const NOWHERE: int = -1

var entries: Array[Dictionary] = [] ## `{name, right, about}` and an `item` or a `look`.
var marked: int = NOWHERE ## The row that is to change places.
var _mark: Gen4Sprite
var _person := Sprite2D.new()


func _init(page: Gen4Page, money: int = -1) -> void: ## People need no purse.
	super(page, Gen5AvenueShop.BANK)
	_mark = _sprite(CURSOR_CELLS, CURSOR_AT, Mark.WITHIN, 1)
	_person.position = PERSON_AT
	_person.z_index = Gen4Surface.depth(1, 0)
	_screen.add_child(_person)
	_about = _window(ABOUT)
	if money < 0:
		_screen.layer(BACK).fill(PURSE_PANEL, 0)
	else:
		_window(TITLE).write(_font, _texts[Text.MONEY])
		_purse = _window(PURSE)
		show_purse(money)


func lay(rows: Array[Dictionary]) -> void: ## From the first on.
	entries = rows
	if list == null:
		_lay_rows()
		return
	list.top = 0
	list.at = 0
	refresh()
	point()


func show_purse(money: int) -> void:
	_purse.fill(0)
	_purse.write(_font, text(Text.PURSE, {0: str(money).lpad(PURSE_DIGITS)}))


func show_held(count: int) -> void:
	_tell_held(text(Text.HELD, {0: str(count)}))


func _rows() -> Array:
	var out: Array = []
	for place: int in entries.size():
		out.append([entries[place].name, place, entries[place].right])
	return out + [[_texts[Text.CANCEL], Gen4List.CANCEL, ""]]


func _description(place: int) -> String:
	return entries[place].about


func _depict(place: int) -> void:
	var entry: Dictionary = entries[place] if place != Gen4List.CANCEL else {}
	_picture(int(entry.get("item", 0)))
	_person.texture = Gen5ActorLooks.portrait(_data, int(entry.look)) if entry.has("look") else null
	show_mark()


func show_mark() -> void:
	var y: int = CURSOR_AT.y + (marked - list.top) * LINE
	_mark.visible = marked != NOWHERE and y > 0
	_mark.position.y = y
	_mark.play(Mark.ABOVE if marked < list.top else Mark.BELOW if marked >= list.top + Goods.SEVEN else Mark.WITHIN)


func close() -> void:
	Gen4MartFlow.drop(_mark)
	Gen4MartFlow.drop(_person)
	super()
