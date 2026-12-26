class_name Gen4HeartGoldPokedexChoice
extends Gen4HeartGoldPokedexQuery

## The pages of Johto's search on which one thing out of several is chosen (`PokedexApp_MainSeq_29`, `_32`,
## `_35`, `_52` and `_55`): an order, a first letter, two types, an area or a build.
## [member asked] is `&"form"` once it is left.

const Asked := Gen4HeartGoldPokedexOrder.Asked
const Item := Gen4HeartGoldPokedexSearch.Item
const PAGES: Dictionary[int, Dictionary] = { ## The map, the line said above, the title's and the values' corner and width, how many buttons and in how many columns.
	Item.ORDER: {"map": 62, "line": 16, "title": [3, 11], "values": [[18, 11]], "asked": Asked.ORDER, "count": 6, "columns": 2, "shape": 39},
	Item.NAME: {"map": 63, "line": 17, "title": [7, 6], "values": [[15, 9]], "asked": Asked.LETTER, "count": 27, "columns": 7, "shape": 40},
	Item.TYPE: {"map": 64, "line": 18, "title": [3, 7], "values": [[13, 8], [21, 8]], "asked": Asked.TYPE_1, "count": 18, "columns": 4, "shape": 38},
	Item.AREA: {"map": 67, "line": 22, "title": [7, 6], "values": [[16, 7]], "asked": Asked.AREA, "count": 4, "columns": 2, "shape": 38},
	Item.BODY: {"map": 68, "line": 21, "title": [8, 6], "values": [], "asked": Asked.BODY, "count": 15, "columns": 5, "shape": 34},
}
const TYPE_ABOUTS: Array[int] = [29, 35]
const LAST_LETTER: int = 26 ## It is the one after Z, at the end of its row.
const LAST_PLACE: int = 27
const VALUE_BODY := Vector2i(152, 20)
const KANTO: int = 1
const OK_SHAPE: int = 35
const WORDS: Array[int] = [39, 0, 40]

var _item: int
var _how: Dictionary
var _before: Array[int]
var _values: Array[Gen4Window] = []
var _body: Gen4Sprite


func _init(page: Gen4HeartGoldPokedexPage, item: int) -> void:
	super(page)
	_item = item
	_how = PAGES[item]
	_before = order.wanted.duplicate()
	var boxes: Array[Rect2i] = []
	var places: Array[int] = []
	for index: int in int(_how["count"]):
		var tiles: Rect2i = _tiles_of(index)
		boxes.append(Rect2i(tiles.position * Nds2d.TILE, tiles.size * Nds2d.TILE))
		places.append(_place(index))
	cursor = Gen4HeartGoldPokedexCursor.grid(boxes, places, _how["columns"])
	if item == Item.AREA and not Gen4PokedexRecords.is_national(state):
		cursor.off.append(KANTO)


func _place(index: int) -> int:
	return LAST_PLACE if _item == Item.NAME and index == LAST_LETTER else index


func _tiles_of(index: int) -> Rect2i: ## In tiles.
	var place: int = _place(index)
	var spot := Vector2i(place % int(_how["columns"]), place / int(_how["columns"]))
	match _item:
		Item.ORDER: return Rect2i(3 + 15 * spot.x, 6 + 4 * spot.y, 11, 2)
		Item.NAME: return Rect2i(3 + 4 * spot.x, 5 + 4 * spot.y, 2, 2)
		Item.TYPE: return Rect2i(8 * spot.x, 5 + 3 * spot.y, 8, 2)
		Item.AREA: return Rect2i(6 + 13 * spot.x, 8 + 7 * spot.y, 7, 2)
	return Rect2i(2 + 6 * spot.x, 5 + 5 * spot.y, 4, 4)


func open() -> void:
	set_up(_how["line"], Strip.PAGE, WORDS)
	bottom.background(2, Gen4HeartGoldPokedexCriteria.TILES, _how["map"], 2)
	if not cursor.off.is_empty():
		_wipe(_tiles_of(KANTO))
	var title: Array = _how["title"]
	bottom.print_in([2, title[0], 1, title[1], 2, Gen4HeartGoldPokedexCriteria.ROW], bottom.say(Gen4HeartGoldPokedexCriteria.FIRST_CAPTION + _item), int(title[1]) * Nds2d.TILE / 2)
	for at: Array in _how["values"]:
		_values.append(bottom.window([2, at[0], 1, at[1], 2, Gen4HeartGoldPokedexCriteria.ROW]))
	for index: int in int(_how["count"]):
		if index not in cursor.off:
			_label(index)
	_show()
	_point()


func _wipe(area: Rect2i) -> void: ## `ov18_021E7564`: Kanto's button, before one can go there.
	var map: Dictionary = Nds2d.screen(files().unpacked(bottom.archive, _how["map"]))
	var wide: int = area.size.x + 2
	for row: int in 3:
		bottom.surface.layer(2).copy_map(map["entries"], int(map["width"]), Rect2i(area.position.x - 1, area.position.y - 2, wide, 1), area.position + Vector2i(-1, row - 1))
	bottom.surface.layer(2).copy_map(map["entries"], int(map["width"]), Rect2i(area.position.x - 1, area.position.y - 3, wide, 1), area.position + Vector2i(-1, 2))


func _label(index: int) -> void:
	var tiles: Rect2i = _tiles_of(index)
	if _item == Item.BODY:
		if index != Gen4HeartGoldPokedexOrder.ANYTHING[Asked.BODY]:
			bottom.sprite(Gen4HeartGoldPokedexCriteria.BODIES, Gen4HeartGoldPokedexCriteria.BODY_COLOURS, index, tiles.get_center() * Nds2d.TILE, 20, 2)
		return
	bottom.print_in([2, tiles.position.x, tiles.position.y, tiles.size.x, 2, Gen4HeartGoldPokedexCriteria.ROW], _text(index), tiles.size.x * Nds2d.TILE / 2, Vector2i(2, 1), true)


func _text(index: int) -> String:
	match _item:
		Item.ORDER: return bottom.say(Gen4HeartGoldPokedexCriteria.Line.ORDERS + index)
		Item.NAME: return Gen4HeartGoldPokedexCriteria.letter(bottom, index)
		Item.TYPE: return bottom.say(Gen4HeartGoldPokedexCriteria.TYPE_NAMES[index])
	return bottom.say(Gen4HeartGoldPokedexCriteria.Line.AREAS + index)


func _show() -> void: ## What is chosen, on the buttons and beside the title.
	var asked_for: int = _how["asked"]
	var chosen: Array[int] = [order.wanted[asked_for]]
	if _item == Item.TYPE:
		chosen.append(order.wanted[Asked.TYPE_2])
	for index: int in int(_how["count"]):
		if index not in cursor.off:
			bottom.surface.layer(2).repaint(_tiles_of(index), FORM_ROWS.x if index in chosen else FORM_ROWS.y)
	for index: int in _values.size():
		var about: int = TYPE_ABOUTS[index] if _item == Item.TYPE else int(_how["values"][index][1]) * Nds2d.TILE / 2
		Gen4HeartGoldPokedexCriteria.put(bottom, _values[index], Gen4HeartGoldPokedexCriteria.value(bottom, order, asked_for + index), about)
	if _item == Item.BODY:
		if _body == null:
			_body = bottom.sprite(Gen4HeartGoldPokedexCriteria.BODIES, Gen4HeartGoldPokedexCriteria.BODY_COLOURS, 0, VALUE_BODY, 20, 2)
		Gen4HeartGoldPokedexCriteria.show_body(_body, chosen[0])


func _point() -> void:
	var place: Rect2i = cursor.boxes[cursor.at]
	point(OK_SHAPE if cursor.at >= int(_how["count"]) else int(_how["shape"]), place.get_center())


func step(pad: Gen4Pad) -> void:
	var count: int = _how["count"]
	var chosen: int = count if pad.hit(PokeButton.START) else cursor.step(pad)
	if cursor.moved:
		_sound.call(&"SEQ_SE_GS_ZKN03")
	_point()
	if chosen in [count + 1, Gen4HeartGoldPokedexCursor.CANCELLED]:
		order.wanted = _before
		_sound.call(&"SEQ_SE_GS_GEARCANCEL")
		light_part(2, _leave)
	elif chosen == count:
		if order.wanted[Asked.TYPE_1] == order.wanted[Asked.TYPE_2]:
			order.wanted[Asked.TYPE_2] = Gen4HeartGoldPokedexOrder.ANYTHING[Asked.TYPE_2]
		_sound.call(&"SEQ_SE_GS_ZKN04")
		light_part(0, _leave)
	elif chosen >= 0:
		_choose(chosen)


func _leave() -> void:
	asked = &"form"


func _choose(index: int) -> void:
	if _item == Item.TYPE:
		if not choose_type(order.wanted, index):
			return
	else:
		order.wanted[int(_how["asked"])] = index
	_sound.call(&"SEQ_SE_GS_ZKN04")
	_show()


static func choose_type(wanted: Array[int], type: int) -> bool: ## Into the first free place of the two, or after the one chosen last; "any" frees the last one.
	var any: int = Gen4HeartGoldPokedexOrder.ANYTHING[Asked.TYPE_1]
	if type == any:
		wanted[Asked.TYPE_2 if wanted[Asked.TYPE_2] != any else Asked.TYPE_1] = any
		return true
	if wanted[Asked.TYPE_1] == any:
		wanted[Asked.TYPE_1] = type
		return true
	if wanted[Asked.TYPE_2] == any:
		if wanted[Asked.TYPE_1] == type:
			return false
	elif wanted[Asked.TYPE_2] == type:
		return false
	else:
		wanted[Asked.TYPE_1] = wanted[Asked.TYPE_2]
	wanted[Asked.TYPE_2] = type
	return true
