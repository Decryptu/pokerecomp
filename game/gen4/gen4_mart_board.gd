class_name Gen4MartBoard
extends RefCounted

## The top screen of every clerk (`shop_menu.c`): what the thing under the cursor is, over the field.

const ARCHIVE: StringName = &"shop_gra"
const TILES: int = 0
const COLOURS: int = 1
const MAP: int = 2
const DESCRIPTION := Rect2i(5, 18, 27, 6)
const ICON_ROW: int = 2 ## Of the sprites' colours.
const BEHIND: Array[int] = [3, 2, 1, 0] ## The backgrounds' priorities: the field's furthest.

var page: Gen4Page
var goods: Gen4MartGoods
var texts: PackedStringArray
var _surface: Gen4Surface
var _font: Gen4Font
var _files: Gen4Files
var _description: Gen4Window
var _icon: Gen4Sprite
var _depths := PackedInt32Array()


func _init(over: Gen4Page, stock: Gen4MartGoods, shop_texts: PackedStringArray, colours: int = COLOURS, map: int = MAP, described: Rect2i = DESCRIPTION) -> void:
	page = over
	goods = stock
	texts = shop_texts
	_surface = page.top
	_font = Gen4Font.of(page.data)
	_files = page.data.gen4_files()
	for number: int in Gen4Surface.LAYERS:
		_depths.append(_surface.layer(number).z_index)
		_surface.set_priority(number, BEHIND[number])
	_surface.colours.load(_files, ARCHIVE, colours, 0, 1)
	_surface.layer(1).load_tiles(_files, ARCHIVE, TILES)
	_surface.layer(1).load_map(_files, ARCHIVE, map)
	_description = page.text_window(_surface, 2, described)


func describe(place: int) -> void: ## [constant Gen4List.CANCEL] is the way out, and a place past the last thing is empty.
	_description.fill(0)
	_description.colours(15, 14, 0)
	Gen4MartFlow.drop(_icon)
	_icon = null
	if place >= goods.items.size():
		return
	var item: int = goods.items[place] if place != Gen4List.CANCEL else 0
	if item != 0:
		_description.write(_font, goods.description(item))
	if goods.pictured():
		_icon = Gen4BagView.picture_of(_surface, page.data, item, ICON_ROW, Gen4BagView.ICON_AT)


func close() -> void: ## The field is as it was.
	Gen4MartFlow.drop(_description)
	Gen4MartFlow.drop(_icon)
	_surface.layer(1).clear()
	for number: int in Gen4Surface.LAYERS:
		_surface.layer(number).z_index = _depths[number]
