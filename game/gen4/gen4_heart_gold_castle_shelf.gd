class_name Gen4HeartGoldCastleShelf
extends RefCounted
## What is for rent in Johto's Battle Castle (`overlay_83.s`): six wares to a page of the touch screen and, above, the
## Pokémon that is to hold one, with what is said of the ware pointed at.

enum Word { PAGE = 103, PRICE, RETURN, BERRIES, ITEMS }
enum Anim { CELL = 3, RETURN = 19 }
enum { PREVIOUS = 6, NEXT, BACK } ## After the cells.

const PICTURES: StringName = &"frontier_bg"
const MAPS := Vector2i(38, 39) ## Of the shelf and of a single ware.
const CARD := Vector2i(40, 41) ## Tiles and map behind who is to hold it.
const TEXT_LAYER: int = 0
const OVER_LAYER: int = 2
const SCREEN := Rect2i(0, 0, 32, 24)
const CELLS: int = 6
const CELL := Vector2i(24, 32) ## The first one's corner,
const CELL_STEP := Vector2i(128, 40)
const NAME := Vector2i(4, 4) ## and what is in it.
const PRICE := Vector2i(100, 20)
const PICTURE := Vector2i(20, 56)
const ONE_PICTURE := Vector2i(68, 76)
const ONE_NAME := Vector2i(80, 64)
const ONE_PRICE := Vector2i(176, 64)
const TITLE := Vector2i(16, 8)
const OWNER := Vector2i(128, 8)
const POINTS := Vector2i(240, 8)
const PAGE := Vector2i(128, 168)
const RETURN_AT := Vector2i(228, 168)
const HOLDER := Vector2i(48, 72) ## Above: its picture,
const HOLDER_Y: int = 40 ## name,
const HP := Vector2i(104, 64)
const HP_MIDDLE: int = 160
const ITEM := Vector2i(104, 88) ## and what it holds already,
const HELD_X: int = 152
const SHOWN := Vector2i(20, 164) ## then the ware pointed at.
const ABOUT := Rect2i(4, 17, 27, 6)
const SPOTS: Array[Rect2i] = [ ## The pen's, of each cell and of RETURN;
	Rect2i(0, 32, 128, 40), Rect2i(128, 32, 128, 40), Rect2i(0, 72, 128, 40), Rect2i(128, 72, 128, 40), Rect2i(0, 112, 128, 40), Rect2i(128, 112, 128, 40), Rect2i(200, 160, 56, 32)]
const HANDS: Array[Vector2i] = [Vector2i(64, 52), Vector2i(192, 52), Vector2i(64, 92), Vector2i(192, 92), Vector2i(64, 132), Vector2i(192, 132), Vector2i(228, 176)]
const WAYS: Array[Array] = [[0, 2, 0, 1], [1, 3, 0, 1], [0, 4, 2, 3], [1, 5, 2, 3], [2, 6, 4, 5], [3, 6, 4, 5], [Gen4HeartGoldPokedexCursor.BACK + 5, 6, 6, 6]]
const TURNS: Array[Rect2i] = [Rect2i(0, 160, 40, 32), Rect2i(40, 160, 40, 32)] ## those that turn the page,
const LIGHTS: Array[Rect2i] = [ ## and what lights up, in tiles.
	Rect2i(0, 4, 16, 5), Rect2i(16, 4, 16, 5), Rect2i(0, 9, 16, 5), Rect2i(16, 9, 16, 5), Rect2i(0, 14, 16, 5), Rect2i(16, 14, 16, 5), Rect2i(0, 20, 4, 4), Rect2i(6, 20, 4, 4), Rect2i(25, 20, 7, 4)]
const PLAIN: int = 5
const LIT: int = 6
const LIT_FOR: int = 4
const FLASH: int = 6

var wares: Array[Vector2i] ## Items and their prices.
var heard: StringName = &"" ## Of the last [method step].
var _page: Gen4CastlePage
var _items: bool
var _first: int = 0 ## Of the wares on show.
var _cursor: Gen4HeartGoldPokedexCursor
var _hand: Gen4Sprite
var _goods: Array[Gen4Sprite] = []
var _shown: Gen4Sprite
var _text: Gen4Window
var _above: Gen4Window
var _about: Gen4Window
var _light: int = -1 ## What was pressed,
var _count: int = 0 ## and for how long.


func _init(page: Gen4CastlePage, offered: Array[Vector2i], items: bool) -> void:
	_page = page
	wares = offered
	_items = items
	_cursor = Gen4HeartGoldPokedexCursor.new(SPOTS, WAYS)
	_cursor.holds = false
	var top: Gen4Surface = page.card.surface
	top.layer(OVER_LAYER).load_tiles(page.files, PICTURES, CARD.x)
	top.layer(OVER_LAYER).load_map(page.files, PICTURES, CARD.y)
	top.set_priority(OVER_LAYER, 1)
	_above = top.window(TEXT_LAYER, SCREEN, Gen4HeartGoldCastleCard.INK_ROW)
	_about = top.window(TEXT_LAYER, ABOUT, Gen4HeartGoldCastleCard.INK_ROW)
	_write_above()
	page.card.stand(HOLDER)
	_text = page.text_window(page.board, TEXT_LAYER, SCREEN)
	_hand = page.board.sprite(page.cells, Anim.CELL, HANDS[0], 1, 2)
	_hand.speed = 1.0
	again()


func step(pad: Gen4Pad) -> int: ## A ware, [constant Gen4List.CANCEL] or [constant Gen4List.NOTHING].
	heard = &""
	if _light >= 0:
		return _flash()
	var picked: int = _cursor.step(pad)
	if _cursor.moved or _cursor.by_pen and picked >= 0:
		heard = &"SEQ_SE_DP_SELECT"
		_point()
	if picked == Gen4HeartGoldPokedexCursor.CANCELLED or picked == CELLS:
		_press(BACK, &"SEQ_SE_DP_DECIDE")
	elif picked >= 0 and _first + picked < wares.size():
		_press(picked, &"SEQ_SE_DP_DECIDE")
	elif picked < 0 and not _cursor.moved:
		var turned: int = _turned(pad)
		if turned >= 0:
			_press(turned, &"SEQ_SE_DP_SELECT78")
	return Gen4List.NOTHING


func _turned(pad: Gen4Pad) -> int: ## Going on past either side does as the arrows do.
	for button: int in TURNS.size():
		if pad.touched_in(TURNS[button]) or _cursor.at < CELLS and _cursor.at % 2 == button and pad.hit([PokeButton.LEFT, PokeButton.RIGHT][button]):
			return PREVIOUS + button
	return -1


func _press(what: int, sound: StringName) -> void:
	_light = what
	_count = 0
	heard = sound


func _flash() -> int: ## `ov83_02242F2C`
	var over: Gen4Layer = _page.board.layer(OVER_LAYER)
	if _count == 0:
		over.repaint(LIGHTS[_light], LIT)
	elif _count == LIT_FOR:
		over.repaint(LIGHTS[_light], PLAIN)
	_count += 1
	if _count <= FLASH:
		return Gen4List.NOTHING
	var pressed: int = _light
	_light = -1
	if pressed == BACK:
		return Gen4List.CANCEL
	if pressed < CELLS:
		return _first + pressed
	var last: int = (wares.size() - 1) / CELLS * CELLS
	_first += CELLS if pressed == NEXT else -CELLS
	if _first < 0 or _first > last:
		_first = last if _first < 0 else 0
	_write()
	_tell()
	return Gen4List.NOTHING


func ask(index: int) -> void: ## That ware alone, for a question about it.
	_page.board.layer(OVER_LAYER).load_map(_page.files, PICTURES, MAPS.y)
	_hand.visible = false
	for slot: int in _goods.size():
		_goods[slot].visible = _first + slot == index
		_goods[slot].position = Vector2(ONE_PICTURE)
	var font: Gen4Font = Gen4Font.of(_page.data)
	_write_head(font)
	_text.write(font, Gen4Records.item_text(_page.data, wares[index].x), ONE_NAME.x, ONE_NAME.y)
	_text.write(font, _price(wares[index]), ONE_PRICE.x, ONE_PRICE.y)


func again() -> void: ## All of them, once it is answered.
	var over: Gen4Layer = _page.board.layer(OVER_LAYER)
	over.load_map(_page.files, PICTURES, MAPS.x)
	over.visible = true
	_hand.visible = true
	_write()
	_point()


func close() -> void:
	_clear(_goods + [_hand, _shown, _text, _above, _about])
	_goods.clear()
	_page.board.layer(OVER_LAYER).visible = false
	_page.card.surface.drop(OVER_LAYER)
	_page.card.stand(Gen4HeartGoldCastleCard.PICTURE)


static func _clear(parts: Array) -> void:
	for part: Variant in parts:
		if is_instance_valid(part):
			part.get_parent().remove_child(part)
			part.free()


func _write() -> void:
	var font: Gen4Font = Gen4Font.of(_page.data)
	_write_head(font)
	_clear(_goods)
	_goods.clear()
	for slot: int in mini(CELLS, wares.size() - _first):
		var corner: Vector2i = CELL + _step(slot)
		var ware: Vector2i = wares[_first + slot]
		_text.write(font, Gen4Records.item_text(_page.data, ware.x), corner.x + NAME.x, corner.y + NAME.y)
		_text.write_right(font, _price(ware), corner.x + PRICE.x, corner.y + PRICE.y)
		_goods.append(_picture_of(_page.board, ware.x, Gen4CastlePage.Row.WARES + slot, PICTURE + _step(slot)))
	_centre(font, Gen4Text.filled(_page.texts[Word.PAGE], {0: str(_first / CELLS + 1), 1: str((wares.size() - 1) / CELLS + 1)}), PAGE)
	_centre(font, _page.texts[Word.RETURN], RETURN_AT)


func _step(slot: int) -> Vector2i:
	return Vector2i(slot % 2, slot / 2) * CELL_STEP


func _write_head(font: Gen4Font) -> void:
	_text.fill(0)
	_text.colours(1, 2, 0)
	_text.write(font, _page.texts[Word.ITEMS if _items else Word.BERRIES], TITLE.x, TITLE.y)
	_text.write_right(font, Gen4Text.filled(_page.texts[Gen4CastlePage.Entry.POINTS], {0: str(_page.castle.at(Gen4FrontierCastle.Stat.POINTS))}), POINTS.x, POINTS.y)
	var ink: Vector2i = Gen4CastlePage.INKS[_page.state.gender]
	_text.colours(ink.x, ink.y, 0)
	_text.write(font, _page.state.player_name, OWNER.x, OWNER.y)
	_text.colours(1, 2, 0)


func _centre(font: Gen4Font, text: String, at: Vector2i) -> void:
	_text.write(font, text, at.x - font.text_width(text) / 2, at.y)


func _price(ware: Vector2i) -> String:
	return Gen4Text.filled(_page.texts[Word.PRICE], {0: str(ware.y)})


func _picture_of(screen: Gen4Surface, item: int, row: int, at: Vector2i) -> Gen4Sprite:
	return Gen4BagView.picture_of(screen, _page.data, item, row, at)


func _write_above() -> void: ## `ov83_02240984`
	var font: Gen4Font = Gen4Font.of(_page.data)
	var card: Gen4HeartGoldCastleCard = _page.card
	_above.colours(1, 2, 0)
	card.head(_above, HOLDER_Y, String(card.mon["nickname"]))
	_above.write(font, _page.texts[card.first + Gen4HeartGoldCastleCard.Word.HP], HP.x, HP.y)
	_above.write(font, card.health(), HP_MIDDLE - font.text_width(card.health()) / 2, HP.y)
	_above.write(font, _page.texts[card.first], ITEM.x, ITEM.y)
	_above.write(font, Gen4Records.item_text(_page.data, int(card.mon["item"])), HELD_X, ITEM.y)


func _point() -> void:
	var at: int = _cursor.at
	_hand.play(Anim.CELL if at < CELLS else Anim.RETURN, true)
	_hand.position = Vector2(HANDS[at])
	_tell()


func _tell() -> void: ## `ov83_022408E0`
	var at: int = _cursor.at
	_clear([_shown])
	_shown = null
	_about.fill(0)
	if at < CELLS and _first + at < wares.size():
		var item: int = wares[_first + at].x
		_shown = _picture_of(_page.card.surface, item, 0, SHOWN)
		_about.colours(1, 2, 0)
		_about.write(Gen4Font.of(_page.data), Gen4Records.item_text(_page.data, item, &"item_descriptions"))
