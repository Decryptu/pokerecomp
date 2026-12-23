class_name Gen3DexSearch
extends Gen3DexPage # The Hoenn games' search page: parameters to look for, or another order for the list.

enum Item { NAME, COLOR, TYPE_LEFT, TYPE_RIGHT, ORDER, MODE, OK }

const BAR: Array[String] = ["Search for POKéMON based on\nselected parameters.", "Switch POKéDEX listings.", "Return to the POKéDEX."]
const SPOTTED: Dictionary = {&"ruby": "/", &"emerald": ""}
const DESCRIPTIONS: Array[String] = [
	"List by the first letter in the name.\n%sSpotted POKéMON only.", "List by body color.\n%sSpotted POKéMON only.", "List by type.\n%sOwned POKéMON only.",
	"List by type.\n%sOwned POKéMON only.", "Select the POKéDEX listing mode.", "Select the POKéDEX mode.", "Execute search/switch.",
]
const COLORS: Array[String] = ["RED", "BLUE", "YELLOW", "GREEN", "BLACK", "BROWN", "PURPLE", "GRAY", "WHITE", "PINK"]
const ORDERS: Array[String] = ["NUMERICAL MODE", "A TO Z MODE", "HEAVIEST MODE", "LIGHTEST MODE", "TALLEST MODE", "SMALLEST MODE"]
const ORDER_TEXTS: Array[String] = [
	"POKéMON are listed according to their\nnumber.", "Spotted and owned POKéMON are listed\nalphabetically.", "Owned POKéMON are listed from the\nheaviest to the lightest.",
	"Owned POKéMON are listed from the\nlightest to the heaviest.", "Owned POKéMON are listed from the\ntallest to the smallest.", "Owned POKéMON are listed from the\nsmallest to the tallest.",
]
const MODES: Array[String] = ["HOENN DEX", "NATIONAL DEX"]
const MODE_TEXTS: Array[String] = ["HOENN region's POKéDEX", "National edition POKéDEX"]
const SEARCHING: Dictionary = {&"ruby": "Searching...\nPlease wait.", &"emerald": "Searching…\nPlease wait."}
const MYSTERY: int = 9
const TYPES: int = 18
const TITLES: Array[Rect2i] = [Rect2i(0, 2, 5, 2), Rect2i(0, 4, 5, 2), Rect2i(0, 6, 5, 2), Rect2i(0, 6, 5, 2), Rect2i(0, 8, 5, 2), Rect2i(0, 10, 5, 2), Rect2i(0, 12, 5, 2)]
const VALUES: Array[Rect2i] = [Rect2i(5, 2, 12, 2), Rect2i(5, 4, 12, 2), Rect2i(5, 6, 6, 2), Rect2i(11, 6, 6, 2), Rect2i(5, 8, 12, 2), Rect2i(5, 10, 12, 2), Rect2i()]
const BAR_AREAS: Array[Rect2i] = [Rect2i(0, 0, 5, 2), Rect2i(6, 0, 5, 2), Rect2i(12, 0, 5, 2)]
const UP_FROM: Array[int] = [Item.NAME, Item.NAME, Item.COLOR, Item.COLOR, Item.TYPE_LEFT, Item.ORDER, Item.MODE]
const DOWN_FROM: Array[int] = [Item.COLOR, Item.TYPE_LEFT, Item.ORDER, Item.ORDER, Item.MODE, Item.OK, Item.OK]
const TYPE_ITEMS: Array[int] = [Item.TYPE_LEFT, Item.TYPE_RIGHT]
const DISABLED: int = 3
const ROWS: int = 6
const BOX_COLUMNS := Vector2i(17, 29)
const BOX_BOTTOM: int = 13
const CORNER: Array[int] = [0xC0B, 0x80D, 0x80B]
const MIDDLE: Array[int] = [0x40A, 0x002, 0x00A]
const FOOT: Array[int] = [0x40B, 0x00D, 0x00B]
const CURSOR_WIDTH: int = 88
const SEARCH_FRAMES: int = 60 # About what `SE_DEX_SEARCH` lasts.

var _bar: int = 0
var _item: int = -1 # Below the bar, once one of its pages is entered.
var _choosing: bool = false
var _values: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var _tops: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var _before := Vector2i.ZERO
var _message: String = ""
var _wait: int = 0
var _found: Array[int] = []


func _init(owner: Gen3DexScreen) -> void:
	super(owner)
	_reset()


func _reset() -> void: # `SetDefaultSearchModeAndOrder`.
	_values[Item.ORDER] = int(_events.dex_view["order"])
	_values[Item.MODE] = int(bool(_events.dex_view["national"]))


func idle() -> void:
	if _message != "":
		_run_search()
	elif _choosing:
		_run_choice()
	elif _item < 0:
		_run_bar()
	else:
		_run_items()


func _run_bar() -> void:
	var next: int = clampi(_bar + int(PokeButton.RIGHT in screen._pressed) - int(PokeButton.LEFT in screen._pressed), 0, 2)
	if screen.pressed_any([PokeButton.B]) or (_bar == 2 and screen.pressed_any([PokeButton.A])):
		_leave()
	elif screen.pressed_any([PokeButton.A]):
		screen.play("pin")
		_item = Item.NAME if _bar == 0 else Item.ORDER
	elif next != _bar:
		_bar = next
		screen.play("dex_page")


func _leave() -> void:
	screen.play("pc_off")
	screen.turn(screen.list)


func _run_items() -> void:
	if screen.pressed_any([PokeButton.B]):
		screen.play("ball")
		_reset()
		_item = -1
	elif not screen.pressed_any([PokeButton.A]):
		_move()
	elif _item != Item.OK:
		screen.play("pin")
		_before = Vector2i(_values[_item], _tops[_item])
		_choosing = true
	elif _bar == 0:
		screen.play("dex_search")
		_message = SEARCHING[screen.engine]
		_wait = SEARCH_FRAMES
	else:
		(screen.list as Gen3DexList).relist(_in_national(), _values[Item.ORDER] as Gen3Dex.Order)
		_leave()


func _in_national() -> bool:
	return dex.national_enabled() and _values[Item.MODE] == 1


func _move() -> void:
	var next: int = _item
	if screen.pressed_any([PokeButton.UP]):
		next = _skipping(UP_FROM)
	elif screen.pressed_any([PokeButton.DOWN]):
		next = _skipping(DOWN_FROM)
	elif screen.pressed_any([PokeButton.LEFT if _item == Item.TYPE_RIGHT else PokeButton.RIGHT]) and _item in TYPE_ITEMS:
		next = Item.TYPE_LEFT + Item.TYPE_RIGHT - _item
	if next != _item and (_bar == 0 or next >= Item.ORDER):
		_item = next
		screen.play("select")


func _skipping(way: Array[int]) -> int: # Without the national Pokédex there is no mode to choose.
	return way[way[_item]] if way[_item] == Item.MODE and not dex.national_enabled() else way[_item]


func _options() -> Array[String]:
	var out: Array[String] = []
	match _item:
		Item.NAME:
			out.assign(["DON'T SPECIFY."] + Gen3Dex.NAME_GROUPS)
		Item.COLOR:
			out.assign(["DON'T SPECIFY."] + COLORS)
		Item.ORDER:
			out.assign(ORDERS)
		Item.MODE:
			out.assign(MODES)
		_:
			for index: int in TYPES:
				out.append(_type_title(index))
	return out


func _type_title(index: int) -> String:
	return "NONE" if index == 0 else _data.type_name(_type(index))


static func _type(index: int) -> int:
	return index - 1 if index <= MYSTERY else index


func _run_choice() -> void:
	var count: int = _options().size()
	var move: int = int(PokeButton.DOWN in screen._repeated) - int(PokeButton.UP in screen._repeated)
	if screen.pressed_any([PokeButton.A, PokeButton.B]):
		if screen.pressed_any([PokeButton.A]):
			screen.play("pin")
		else:
			screen.play("ball")
			_values[_item] = _before.x
			_tops[_item] = _before.y
		_choosing = false
	elif move != 0 and _values[_item] + move >= 0 and _values[_item] + move < count:
		_values[_item] += move
		_tops[_item] = clampi(_tops[_item], _values[_item] - ROWS + 1, _values[_item])
		screen.play("select")


func _run_search() -> void:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_found = _search()
			screen.play("failure" if _found.is_empty() else "success")
			_message = "No matching POKéMON were found." if _found.is_empty() else "Search completed."
	elif screen.pressed_any([PokeButton.A]):
		_message = ""
		if _found.is_empty():
			screen.play("ball")
			return
		screen.play("pc_off")
		screen.run([screen.fade_out, screen.call_once(_show_results), screen.fade_in])


func _search() -> Array[int]:
	var types: Array[int] = []
	for item: int in TYPE_ITEMS:
		if _values[item] > 0:
			types.append(_type(_values[item]))
	return dex.search(_in_national(), _values[Item.ORDER] as Gen3Dex.Order, _values[Item.NAME] - 1, _values[Item.COLOR] - 1, types)


func _show_results() -> void:
	(screen.list as Gen3DexList).show_results(_found, _in_national())
	screen.show_page(screen.list)


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	var colors: PackedInt32Array = Gen3Canvas.colors(dex.assets.bytes("search_palette"))
	var ink: PackedInt32Array = screen.box.ink if screen.engine == &"ruby" else PackedInt32Array([colors[15], colors[2]])
	canvas.draw(_background(colors), Vector2i.ZERO)
	var emerald: int = int(screen.engine == &"emerald")
	var font: Gen3Font = screen.box.font
	for item: int in Item.OK if dex.national_enabled() else Item.MODE:
		font.draw(canvas.image, VALUES[item].position * 8 + Vector2i(5, emerald), _value(item), ink)
	font.draw(canvas.image, Vector2i(9 - emerald, 120 + emerald), _description(), ink)
	if _choosing:
		_draw_options(canvas, ink, emerald)
	return canvas.image


func _value(item: int) -> String:
	var value: int = _values[item]
	match item:
		Item.NAME:
			return "DON'T SPECIFY." if value == 0 else Gen3Dex.NAME_GROUPS[value - 1]
		Item.COLOR:
			return "DON'T SPECIFY." if value == 0 else COLORS[value - 1]
		Item.ORDER:
			return ORDERS[value]
		Item.MODE:
			return MODES[value]
	return _type_title(value)


func _description() -> String:
	if _message != "":
		return _message
	if _choosing:
		return ORDER_TEXTS[_values[_item]] if _item == Item.ORDER else MODE_TEXTS[_values[_item]] if _item == Item.MODE else ""
	if _item < 0:
		return BAR[_bar]
	return DESCRIPTIONS[_item] % SPOTTED[screen.engine] if DESCRIPTIONS[_item].contains("%s") else DESCRIPTIONS[_item]


func _background(colors: PackedInt32Array) -> Image: # `DrawSearchMenuItemBgHighlight`: a palette for the chosen, the others and those out of reach.
	var hoenn: bool = not dex.national_enabled() and dex.assets.has("search_map_hoenn")
	return art("search/%d/%d/%s" % [_bar, _item, _choosing], func() -> Image:
		var map_bytes: PackedByteArray = dex.assets.bytes("search_map_hoenn" if hoenn else "search_map").duplicate()
		if not hoenn and not dex.national_enabled():
			_drop_mode(map_bytes)
		for index: int in 3:
			_shade(map_bytes, BAR_AREAS[index], int(index != _bar))
		for item: int in Item.size():
			if item == Item.MODE and not dex.national_enabled():
				continue
			var bank: int = 0 if item == _item else DISABLED if _bar == 2 or (_bar == 1 and item < Item.ORDER) else 1
			var title: Rect2i = TITLES[item]
			if item == Item.OK and not dex.national_enabled():
				title.position.y -= 2
			if item not in TYPE_ITEMS:
				_shade(map_bytes, title, bank)
			elif item == Item.TYPE_LEFT:
				_shade(map_bytes, title, 0 if _item in TYPE_ITEMS else bank)
			_shade(map_bytes, VALUES[item], bank)
		if _choosing:
			_box(map_bytes)
		return Gen3Canvas.tilemap(dex.assets.bytes("search_tiles"), map_bytes, colors, Vector2i(30, 20), {"stride": 32}))


static func _drop_mode(map_bytes: PackedByteArray) -> void: # Ruby's OK moves up over the mode it does not offer yet.
	for y: int in 2:
		for x: int in BOX_COLUMNS.x:
			var at: int = ((10 + y) * 32 + x) * 2
			map_bytes.encode_u16(at, map_bytes.decode_u16(at + 128))
			map_bytes.encode_u16(at + 128, 1)


static func _shade(map_bytes: PackedByteArray, area: Rect2i, bank: int) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var at: int = (y * 32 + x) * 2
			map_bytes.encode_u16(at, map_bytes.decode_u16(at) & 0xFFF | bank << 12)


func _box(map_bytes: PackedByteArray) -> void: # `DrawOrEraseSearchParameterBox`; Emerald's right side runs off the screen.
	for y: int in BOX_BOTTOM + 1:
		var row: Array[int] = CORNER if y == 0 else FOOT if y == BOX_BOTTOM else MIDDLE
		for x: int in range(BOX_COLUMNS.x, BOX_COLUMNS.y + 1):
			var side: int = 0 if x == BOX_COLUMNS.x else 2 if x == BOX_COLUMNS.y and screen.engine == &"ruby" else 1
			map_bytes.encode_u16((y * 32 + x) * 2, row[side])


func _draw_options(canvas: Gen3Canvas, ink: PackedInt32Array, emerald: int) -> void:
	var options: Array[String] = _options()
	var top: int = _tops[_item]
	for row: int in mini(ROWS, options.size() - top):
		screen.box.font.draw(canvas.image, Vector2i(144 + emerald * 8, row * 16 + 8 + emerald), options[top + row], ink)
	screen.box.cursor(canvas, Vector2i(144, (_values[_item] - top) * 16 + 8 + emerald), CURSOR_WIDTH, ink)
	var arrow: Image = art("search_arrow", func() -> Image:
		return Gen3Canvas.tiles(dex.assets.bytes("sprites"), Gen3Canvas.colors(dex.assets.bytes("palette")), 2, 1, 2))
	var bob: int = Gen3Trig.sine(screen.clock * 8) / 128
	if top > 0:
		canvas.draw(arrow, Vector2i(176, bob))
	if options.size() - top > ROWS:
		canvas.draw(art("search_arrow_down", func() -> Image:
			var out: Image = arrow.duplicate()
			out.flip_y()
			return out), Vector2i(176, 104 - bob))
