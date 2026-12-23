class_name Gen3MartView
extends RefCounted # `shop.c`'s buying page: the map behind its frame, the goods with their prices, and what the cursor is on.

const CURSOR: int = 0xEF # ▶.
const LAYOUTS: Dictionary = { # The list in pixels with its rows, the text's corner and line, the arrows, the frame's first tile, and the map: cells from the one the player faces, drawn from pixel `top`.
	&"ruby": {"list": Rect2i(112, 16, 126, 128), "rows": 8, "words": Vector2i(4, 104), "line": 16, "up": Vector2i(172, 12), "down": Vector2i(172, 148), "cells": Rect2i(-3, -3, 7, 6), "top": 16},
	&"emerald": {"list": Rect2i(112, 16, 120, 128), "rows": 8, "words": Vector2i(3, 105), "line": 16, "up": Vector2i(172, 12), "down": Vector2i(172, 148), "cells": Rect2i(-4, -4, 15, 10), "top": 0,
		"icon": Vector2i(24, 88)},
	&"firered": {"list": Rect2i(88, 8, 136, 96), "rows": 6, "words": Vector2i(40, 115), "line": 15, "up": Vector2i(160, 8), "down": Vector2i(160, 104), "cells": Rect2i(-2, -3, 5, 9), "top": 16,
		"icon": Vector2i(24, 140), "shaded": Vector2i(14, 6)},
	&"machines": {"list": Rect2i(88, 8, 136, 80), "rows": 5, "words": Vector2i(98, 99), "line": 14, "up": Vector2i(160, 8), "down": Vector2i(160, 88), "cells": Rect2i(-2, -3, 5, 9), "top": 16,
		"move": Vector2i(8, 112), "shaded": Vector2i(12, 8)},
}
const DECOR_AT := Vector2i(20, 84) # Where `AddDecorationIconObject` centres a piece of furniture or a doll.
const SHIELDS: Array[int] = [0x2A, 0x2B] # Which it lifts by four pixels.
const DEAR: int = 10000 # The one price Ruby prints from a picture, `Draw10000Sprite`, as it leaves its row no room.
const RED: Array[int] = [2, 8]
const GRAY: Array[int] = [3, 2]

var items: Array[int] = []
var decor: bool = false
var sale: bool = false
var list: Gen3ListMenu
var choosing: bool = false # A row was picked: its cursor greys, or it reddens in Ruby, and the text makes room.
var _page: WeakRef # The screen, which holds this view.
var _screen: Gen3MenuScreen:
	get: return _page.get_ref()
var _data: GameData
var _assets: Gen3Assets
var _layout: Dictionary
var _palette: PackedInt32Array
var _map: Image
var _images: Dictionary = {}
var _clock: int = 0


func _init(screen: Gen3MenuScreen, goods: Array[int], decorations: bool, half_price: bool) -> void:
	_page = weakref(screen)
	_data = screen.data
	items = goods
	decor = decorations
	sale = half_price
	_assets = _data.gen3_assets(&"mart_ui")
	_layout = LAYOUTS[&"machines" if _sells_machines() else screen.engine]
	_palette = Gen3Canvas.colors(_assets.bytes("frame_palette"))
	restart()


func _sells_machines() -> bool: # `GetMartTypeFromItemList`: one TM turns FireRed's whole list.
	return _screen.engine == &"firered" and items.any(func(item: int) -> bool: return item >= Gen3Bag.TM01 and item <= Gen3Bag.HM08)


func restart() -> void:
	list = Gen3ListMenu.new(items.size() + 1, _layout["rows"], Vector2i.ZERO, _screen.engine != &"ruby")
	choosing = false


func look(field: Gen3FieldScreen) -> void: # `BuyMenuDrawMapGraphics`: the map and the people around the cell the player faces.
	var objects: Gen3ObjectEvents = field.host.objects
	var player: Gen3ObjectEvents.ObjectEvent = field.host.avatar.object()
	var cells: Rect2i = _layout["cells"]
	var origin: Vector2i = (player.current + Gen3FieldCamera.DIRECTIONS[player.facing] + cells.position) * 16
	_map = field.vram.draw_screen(objects.camera.grid, origin, cells.size * 16, objects.sprites.oam(objects, origin))


func item() -> int: # 0 on the last row.
	return items[list.at()] if list.at() < items.size() else 0


func title(number: int = item()) -> String:
	return String((Gen3FieldAssets.decoration(_data, number) if decor else _data.item(number)).get("name", ""))


func price(number: int = item()) -> int:
	if decor:
		return int(Gen3FieldAssets.decoration(_data, number).get("price", 0))
	return int(_data.item(number).get("price", 0)) >> int(sale)


func description() -> String:
	if item() == 0:
		return _screen.words("shop_quit_text")
	return Gen3MartAssets.text(_data, item()) if decor else String(_data.item(item()).get("description", ""))


func animate() -> void:
	_clock += 1


func draw(canvas: Gen3Canvas) -> void:
	if _map != null:
		canvas.draw(_map, Vector2i(0, _layout["top"]))
	canvas.draw(_cached([&"frame", choosing and _layout.has("shaded")], _paint_frame), Vector2i.ZERO)
	var area: Rect2i = _layout["list"]
	canvas.draw(_cached([&"list", list.place(), choosing], _paint_list.bind(area.size)), area.position)
	if _layout.has("icon"):
		_draw_icon(canvas)
	if choosing:
		return
	if _layout.has("move"):
		_draw_move(canvas)
	_screen.font.draw(canvas.image, _layout["words"], description(), _ink([1, 2] if _screen.engine == &"firered" else _screen.metrics["ink"]), Gen3Font.NORMAL, {"line": _layout["line"]})
	if _screen.engine == &"ruby":
		canvas.outline(Rect2i(area.position + Vector2i(-1, list.row * 16), Vector2i(122, 16)), Gen3FieldVram.rgba(Gen3MenuScreen.RUBY_CURSOR))
	_draw_arrows(canvas)


func _ink(pair: Array) -> PackedInt32Array:
	var under_goods: bool = _screen.engine == &"firered" and not _layout.has("move") and pair == [1, 2]
	return _screen.pair(_screen.colors(&"menu" if under_goods else &"text"), pair)


func _cached(key: Array, made: Callable) -> Image:
	if not _images.has(key):
		_images[key] = made.call()
	return _images[key]


func _paint_frame() -> Image: # Its map's empty cells show the shop.
	var map: PackedByteArray = _assets.bytes("machine_map" if _layout.has("move") else "frame_map").duplicate()
	var shaded: Vector2i = _layout.get("shaded", Vector2i.ZERO) if choosing else Vector2i.ZERO # `RecolorItemDescriptionBox`.
	for cell: int in range(shaded.x * 32, (shaded.x + shaded.y) * 32):
		map.encode_u16(cell * 2, map.decode_u16(cell * 2) | 0x1000)
	return Gen3Canvas.tilemap(_assets.bytes("frame_tiles"), map, _palette, Vector2i(30, 20), {"stride": 32})


func _paint_list(size: Vector2i) -> Image:
	var image: Image = Gen3Canvas.new(Gen3Canvas.CLEAR, size).image
	var ink: PackedInt32Array = _ink(_screen.metrics["ink"])
	for row: int in list.shown:
		var index: int = list.scroll + row
		if index < items.size():
			_paint_row(image, items[index], row * 16, _ink(RED) if _screen.engine == &"ruby" and choosing and row == list.row else ink)
		else:
			_screen.font.draw(image, Vector2i({&"ruby": 0, &"emerald": 8, &"firered": 9}[_screen.engine], row * 16 + _top()), _screen.words("cancel"), ink, _style())
	if _screen.engine != &"ruby":
		_screen.font.draw(image, Vector2i(int(_screen.engine == &"firered"), list.row * 16 + _top()), PackedByteArray([CURSOR, Gen3Text.EOS]), _ink(GRAY) if choosing else ink)
	return image


func _top() -> int:
	return _screen.metrics["top"]


func _style() -> StringName:
	return Gen3Font.NARROW if _screen.engine == &"emerald" else Gen3Font.NORMAL


func _paint_row(image: Image, number: int, y: int, ink: PackedInt32Array) -> void:
	var font: Gen3Font = _screen.font
	var cost: int = price(number)
	match _screen.engine:
		&"ruby":
			font.draw(image, Vector2i(0, y), title(number), ink)
			if cost == DEAR and decor:
				image.blend_rect(_dear(ink[0] == _ink(RED)[0]), Rect2i(0, 0, 32, 16), Vector2i(88, y))
			else:
				font.draw(image, Vector2i(90, y), " ".repeat(maxi(4 - str(cost).length(), 0)) + "¥" + str(cost), ink, Gen3Font.NORMAL, {"least": 6})
		&"emerald":
			font.draw(image, Vector2i(8, y + 1), title(number), ink, Gen3Font.NARROW)
			font.draw_right(image, Vector2i(120, y + 1), _screen.words("yen", {1: cost}), ink, Gen3Font.NARROW)
		&"firered":
			font.draw(image, Vector2i(9, y + 2), title(number), ink)
			font.draw(image, Vector2i(105, y + 2), " ".repeat(maxi(4 - str(cost).length(), 0)) + _screen.words("yen", {1: cost}), ink, Gen3Font.SMALL)


func _dear(red: bool) -> Image:
	return _cached([&"dear", red], func() -> Image: return Gen3Canvas.tiles(_assets.bytes("price_10000"), _screen.colors(&"text"), 4, 8 if red else 0, 8))


func _draw_icon(canvas: Gen3Canvas) -> void: # An item's lies in the corner of a larger sprite.
	var number: int = item()
	if not decor or number == 0:
		canvas.draw(_cached([&"icon", number], Gen3BagView.icon_image.bind(_data.gen3_assets(&"bag_ui"), number if number != 0 else -1)), (_layout["icon"] as Vector2i) - Vector2i(16, 16))
		return
	var picture: Image = _cached([&"decor", number], _decor_picture.bind(number))
	if _assets.has("decor_icon_%d" % number):
		canvas.draw(picture, DECOR_AT - Vector2i(12, 12))
	else:
		canvas.draw(picture, DECOR_AT - picture.get_size() / 2 - Vector2i(0, 4 if number in SHIELDS else 0))


func _decor_picture(number: int) -> Image: # An icon, a piece of the secret bases' tileset or an object's own sprite.
	if _assets.has("decor_icon_%d" % number):
		return Gen3Canvas.tiles(_assets.bytes("decor_icon_%d" % number), Gen3Canvas.colors(_assets.bytes("decor_palette_%d" % number)), 3)
	if _assets.has("decor_map_%d" % number):
		var map: PackedByteArray = _assets.bytes("decor_map_%d" % number)
		return Gen3Canvas.tilemap(_assets.bytes("base_tiles"), map.slice(2), Gen3Canvas.colors(_assets.bytes("base_palettes")), Vector2i(map[0], map[1]))
	var graphics: Dictionary = _data.world_object_graphics(_assets.bytes("decor_object_%d" % number).decode_u16(0))
	var frame: Array = graphics["images"][0]
	return Gen3Canvas.tiles(_data.world_sprite_image(int(frame[0]), int(frame[1])), Gen3Canvas.colors(_data.world_object_palette(int(graphics["palette_tag"]))), int(graphics["width"]) / 8)


func _draw_move(canvas: Gen3Canvas) -> void: # `LoadTmHmNameInMart`.
	var ink: PackedInt32Array = _ink([2, 3])
	var number: String = _screen.words("three_hyphens")
	var move: String = _screen.words("seven_hyphens")
	if item() >= Gen3Bag.TM01 and item() <= Gen3Bag.HM08:
		number = _screen.words("number_clear") + "%02d" % (item() - Gen3Bag.TM01 + 1)
		move = String(_data.move(_data.tmhm_move(item() - Gen3Bag.TM01 + 1)).get("name", ""))
	_screen.font.draw(canvas.image, _layout["move"], number, ink, Gen3Font.SMALL)
	_screen.font.draw(canvas.image, (_layout["move"] as Vector2i) + Vector2i(0, 16), move, ink)


func _draw_arrows(canvas: Gen3Canvas) -> void:
	for name: String in ["up", "down"]:
		if list.above() if name == "up" else list.below():
			var arrow: Image = _cached([&"arrow", name], Gen3BagView.arrow_image.bind(_data.gen3_assets(&"bag_ui"), name))
			var sway: int = Gen3BagView.arrow_sway(_clock, _screen.engine)
			canvas.draw(arrow, (_layout[name] as Vector2i) - arrow.get_size() / 2 + Vector2i(0, sway if name == "up" else -sway))
