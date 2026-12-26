class_name Gen4StoragePopup
extends RefCounted

## Over Sinnoh's box screen: the band of small boxes one is picked from, and the panel that tells
## what an item is (`popup_graphics.c`).

const LAYER: int = 1
const BAND: int = 3
const BAND_TOP: int = 5
const BAND_ROWS: int = 10
const SCREEN: int = 32
const SHOWN: int = 7
const THUMB_AT := Vector2i(32, 88)
const THUMB_ORDER: int = 11
const FADE: int = 7
const NAME := Rect2i(10, 6, 12, 2)
const NAME_X: int = 48
const COUNTS := Rect2i(3, 13, 26, 1)
const TEXT_ROW: int = 2
const ITEM: int = 2
const ITEM_AREA := Rect2i(0, 24, 32, 7)
const ITEM_TEXT := Rect2i(5, 25, 27, 6)
const ITEM_SLIDE: int = 56
const ITEM_TICKS: int = 6
const ITEM_ICON := Vector2i(18, 224)
const ITEM_ROW: int = 6
const READING: int = 4 ## Steps the cartridge spends on the pictures of the boxes before the band shows.

var surface: Gen4Surface
var icons: Gen4StorageIcons
var clock: Gen4StorageClock
var box: int = 0
var _thumbs: Array[Gen4Sprite] = []
var _small: Dictionary = {} ## The pictures of this opening.
var _name: Gen4Window
var _counts: Gen4Window
var _text: Gen4Window
var _icon: Gen4Sprite


func _init(screen: Gen4Surface, pictures: Gen4StorageIcons, ticker: Gen4StorageClock) -> void:
	surface = screen
	icons = pictures
	clock = ticker


func _map(member: int) -> PackedInt32Array:
	return Nds2d.screen(icons.files.unpacked(Gen4StorageView.ARCHIVE, member))["entries"]


func open(first: int) -> void:
	box = first
	_small = {}
	await clock.steps(READING)
	for half: int in range(1, BAND_ROWS / 2 + 1):
		_unroll(half)
		await clock.stepped
	for slot: int in SHOWN:
		_thumbs.append(surface.sprite(_thumb(slot), 0, THUMB_AT + Vector2i(slot * Gen4StorageIcons.THUMB_SIZE, 0), 0, THUMB_ORDER))
	for white: int in range(FADE, -1, -1):
		_whiten(white)
		await clock.stepped
	_name = surface.window(LAYER, NAME, TEXT_ROW)
	_name.colours(2, 8, 7)
	_counts = surface.window(LAYER, COUNTS, TEXT_ROW)
	_counts.colours(2, 13, 4)
	_write()


func _unroll(half: int) -> void: ## So many rows of the band either way from its middle.
	var middle: int = BAND_TOP + BAND_ROWS / 2
	surface.layer(LAYER).fill(Rect2i(0, BAND_TOP, SCREEN, BAND_ROWS), 0)
	surface.layer(LAYER).copy_map(_map(BAND), SCREEN, Rect2i(0, 0, SCREEN, half), Vector2i(0, middle - half))
	surface.layer(LAYER).copy_map(_map(BAND), SCREEN, Rect2i(0, BAND_ROWS - half, SCREEN, half), Vector2i(0, middle))


func _whiten(step: int) -> void:
	Gen4StorageIcons.load_thumb_colours(surface.sprite_colours, icons.data)
	var first: int = Gen4StorageIcons.THUMB_ROW * Gen4Palette.ROW
	surface.sprite_colours.blend(first, 3 * Gen4Palette.ROW, Color.WHITE, step * 16 / FADE, surface.sprite_colours.bytes.duplicate())


func _box_at(slot: int) -> int:
	return posmod(box - SHOWN / 2 + slot, Gen4State.BOXES)


func _thumb(slot: int) -> Gen4Cells:
	var number: int = _box_at(slot)
	if not _small.has(number):
		_small[number] = icons.thumb(number)
	return _small[number]


func turn(way: int) -> void:
	box = posmod(box + way, Gen4State.BOXES)
	for slot: int in SHOWN:
		_thumbs[slot].show_cells(_thumb(slot))
	_write()


func _write() -> void:
	var font: Gen4Font = Gen4Font.of(icons.data)
	var name: String = icons.storage.name_of(box)
	_name.fill(_name.paper)
	_name.write(font, name, NAME_X - font.text_width(name) / 2)
	_counts.fill(_counts.paper)
	for slot: int in SHOWN:
		var count: int = icons.storage.count(_box_at(slot))
		for digit: int in 2:
			Gen4Digits.number(_counts, icons.data, [count / 10, count % 10][digit], Vector2i(slot * Gen4StorageIcons.THUMB_SIZE + digit * Nds2d.TILE, 0))


func close() -> void:
	for sprite: Gen4Sprite in _thumbs:
		sprite.free()
	_thumbs = []
	_name.free()
	_counts.free()
	await clock.stepped
	for half: int in range(BAND_ROWS / 2 - 1, -1, -1):
		_unroll(half)
		await clock.stepped


func open_item(item: int) -> void:
	surface.layer(LAYER).copy_map(_map(ITEM), SCREEN, Rect2i(Vector2i.ZERO, ITEM_AREA.size), ITEM_AREA.position)
	_text = surface.window(LAYER, ITEM_TEXT, TEXT_ROW)
	_text.colours(2, 1, 4)
	_text.fill(_text.paper)
	_text.write(Gen4Font.of(icons.data), icons.data.gen4_names(&"item_descriptions")[item])
	_icon = icons.item(surface, item, ITEM_ROW, ITEM_ICON, 0)
	await _slide(1)


func close_item() -> void:
	await _slide(-1)
	surface.layer(LAYER).fill(ITEM_AREA, 0)
	_text.free()
	_icon.free()


func _slide(way: int) -> void:
	_raise(0 if way > 0 else ITEM_SLIDE)
	clock.play(ITEM_TICKS, func(tick: int) -> void: _raise(ITEM_SLIDE * (tick if way > 0 else ITEM_TICKS - tick) / ITEM_TICKS))
	await clock.settled()


func _raise(by: int) -> void:
	surface.layer(LAYER).scroll = Vector2i(0, by)
	_text.position.y = ITEM_TEXT.position.y * Nds2d.TILE - by
	_icon.position.y = ITEM_ICON.y - by
