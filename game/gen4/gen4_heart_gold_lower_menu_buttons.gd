class_name Gen4HeartGoldLowerMenuButtons
extends RefCounted

## What stands beside the closed board of HeartGold's lower screen (`overlay_27`): the two registered
## items, the running shoes, what A does, and in the Safari Zone or the contest the balls left.

enum Says { CHECK, TALK, FISHING, NEXT }

const ARCHIVE: StringName = Gen4HeartGoldLowerMenuPanel.ARCHIVE
const TEXTS: int = Gen4HeartGoldLowerMenuPanel.TEXTS
const COLOURS_ROW: int = Gen4HeartGoldLowerMenuPanel.MARK_ROW
const SAID: Array[int] = [18, 17, 22, 23] ## Of the texts, by [enum Says].
const ITEM_AT: Array[Vector2i] = [Vector2i(0xC8, 0x08), Vector2i(0xC8, 0x30)]
const ITEM_LOOK: Array[int] = [0, 8]
const THING_AT: Array[Vector2i] = [Vector2i(0xDC, 0x0B), Vector2i(0xDC, 0x33)]
const THING_ROW: int = 8 ## Of the sprites' colours, one for each item and one for the ball.
const THING_CELLS := Vector2i(54, 55) ## And their animations.
const BOUNCE: int = 2
const SHOES_AT := Vector2i(0xB8, 0x56)
const SHOES_LOOK: int = 3 ## The next one while they are locked.
const PAIR_AT := Vector2i(0xD2, 0x5E)
const PAIR_LOOK: Dictionary = {true: 7, false: 11} ## By whether they are locked.
const A_AT := Vector2i(0xA8, 0x90)
const A_LOOK: int = 5 ## The next one under the pen.
const A_TEXT := Rect2i(24, 20, 8, 2) ## In tiles.
const A_INKS := Vector3i(15, 1, 0)
const A_FONT: int = 4
const ITEM_TOUCH: Array[Rect2i] = [Rect2i(0xCB, 0x08, 0x35, 0x20), Rect2i(0xCB, 0x2E, 0x35, 0x20)]
const SHOES_TOUCH := Rect2i(0xB8, 0x56, 0x45, 0x31)
const A_TOUCH := Rect2i(0xA8, 0x90, 0x58, 0x2D)
const COUNT_TEXT: int = 31
const BALL_TEXT: int = 32
const COUNT_AT: Dictionary = {true: Vector2i(14, 19), false: Vector2i(14, 14)} ## In tiles, by whether it is the Safari Zone.
const BALL_AT: Dictionary = {true: Vector2i(100, 144), false: Vector2i(100, 104)}
const BALL_NAME := Rect2i(11, 21, 9, 2)
const BALL_LOOK: int = 0
const GREYED: Color = Gen4HeartGoldLowerMenuPanel.GREYED

var _page_ref: WeakRef
var _frames: Array[Gen4Sprite] = []
var _things: Array[Gen4Sprite] = [null, null]
var _numbers: Array[int] = [0, 0] ## The items shown.
var _shoes: Gen4Sprite
var _pair: Gen4Sprite
var _a: Gen4Sprite
var _label: Gen4Window
var _says: int = -1
var _ball: Gen4Sprite
var _texts: Array[Gen4Window] = [] ## The count and the ball's name.
var _count := Vector2i(-1, -1) ## The ball's item number and how many were last written.


func _init(page: Gen4Page) -> void:
	_page_ref = weakref(page)
	for which: int in 2:
		_frames.append(_part(ITEM_LOOK[which], ITEM_AT[which], 2))
	_shoes = _part(SHOES_LOOK, SHOES_AT, 2)
	_pair = _part(PAIR_LOOK[false], PAIR_AT, 1)
	_a = _part(A_LOOK, A_AT, 2)
	_label = page.bottom.window(1, A_TEXT, Gen4HeartGoldLowerMenuPanel.TEXT_ROW)
	_label.colours(A_INKS.x, A_INKS.y, A_INKS.z)


func _page() -> Gen4Page:
	return _page_ref.get_ref()


func _part(look: int, at: Vector2i, order: int) -> Gen4Sprite:
	var page: Gen4Page = _page()
	var of: Vector3i = Gen4HeartGoldLowerMenuPanel.MARK_CELLS
	var out: Gen4Sprite = page.bottom.sprite(Gen4Cells.open(page.files, ARCHIVE, of.x, of.y, of.z), look, at, 1, order)
	out.row = COLOURS_ROW
	return out


func _thing(number: int, slot: int, at: Vector2i) -> Gen4Sprite: ## An item's picture.
	var page: Gen4Page = _page()
	var picture: Dictionary = page.data.item(number)
	page.bottom.sprite_colours.load(page.files, &"item_icon", picture["icon_palette"], THING_ROW + slot, 1)
	var cells := Gen4Cells.from_bytes(page.files.unpacked(&"item_icon", picture["icon"]), page.files.unpacked(ARCHIVE, THING_CELLS.x), page.files.unpacked(ARCHIVE, THING_CELLS.y))
	var out: Gen4Sprite = page.bottom.sprite(cells.one_row(), 0, at, 1, 0)
	out.row = THING_ROW + slot
	out.speed = Gen4Sprite.SPEED
	return out


func show_items(numbers: Array[int]) -> void:
	for which: int in 2:
		if numbers[which] != _numbers[which]:
			Gen4HeartGoldLowerMenuPanel.drop([_things[which]])
			_things[which] = _thing(numbers[which], which, THING_AT[which]) if numbers[which] != 0 else null
	_numbers = numbers


func show_shoes(owned: bool, locked: bool) -> void:
	_shoes.visible = owned
	_pair.visible = owned
	_shoes.play(SHOES_LOOK + int(locked))
	_pair.play(PAIR_LOOK[locked])


func say(what: int) -> void: ## One of [enum Says], under the A button.
	if what == _says:
		return
	_says = what
	_label.fill(0)
	_label.write(Gen4Font.of(_page().data, A_FONT), _page().data.gen4_text(TEXTS)[SAID[what]])


func said() -> int:
	return _says


func press(down: bool) -> void:
	_a.play(A_LOOK + int(down))


func bounce(which: int) -> void: ## The item was used.
	if _things[which] != null:
		_things[which].play(BOUNCE, true)


func show_balls(item: int, count: int, safari: bool) -> void: ## [param item] 0 for none.
	if _count == Vector2i(item, count):
		return
	_count = Vector2i(item, count)
	Gen4HeartGoldLowerMenuPanel.drop([_ball] + _texts)
	_ball = null
	_texts.clear()
	if item == 0:
		return
	var page: Gen4Page = _page()
	var texts: PackedStringArray = page.data.gen4_text(TEXTS)
	_ball = _thing(item, 2, BALL_AT[safari])
	_ball.play(BALL_LOOK)
	_write(Rect2i(COUNT_AT[safari], Vector2i(6, 2)), Gen4Text.filled(texts[COUNT_TEXT], {0: str(count)}))
	if safari:
		_write(BALL_NAME, texts[BALL_TEXT])


func _write(area: Rect2i, text: String) -> void:
	var inks: Vector3i = Gen4HeartGoldLowerMenuPanel.INKS
	var window: Gen4Window = _page().bottom.window(1, area, Gen4HeartGoldLowerMenuPanel.TEXT_ROW)
	window.colours(inks.x, inks.y, inks.z)
	window.write_centred(Gen4Font.of(_page().data, 0), Gen4Text.plain(text))
	_texts.append(window)


func grey(on: bool) -> void:
	for part: Gen4Sprite in _frames + _things + [_shoes, _pair]:
		if part != null:
			part.modulate = GREYED if on else Color.WHITE


func show(on: bool) -> void: ## All of it goes while the menu is open.
	for which: int in 2:
		_frames[which].visible = on and _numbers[which] != 0
		if _things[which] != null:
			_things[which].visible = on
	_a.visible = on
	_label.visible = on
	if not on:
		_shoes.visible = false
		_pair.visible = false


func item_touched(pad: Gen4Pad) -> int: ## 0 or 1, or -1.
	for which: int in 2:
		if _numbers[which] != 0 and pad.touched_in(ITEM_TOUCH[which]):
			return which
	return -1


func shoes_touched(pad: Gen4Pad) -> bool:
	return _shoes.visible and pad.touched_in(SHOES_TOUCH)


func a_under(pad: Gen4Pad) -> bool: ## The pen rests on the A button.
	return _a.visible and A_TOUCH.has_point(pad.touch)
