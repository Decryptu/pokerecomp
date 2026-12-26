class_name Gen4StorageView
extends RefCounted

## The open box on Sinnoh's upper screen (`view.c` and `buttons_graphics.c`): its wallpaper with its
## name, the thirty places and the two buttons under them. Two wallpapers have room side by side on
## the background, so one can slide in as the other leaves.

const ARCHIVE: StringName = &"box"
const GRID := Vector2i(112, 40) ## The middle of the first place.
const CELL: int = 24
const COMPARE_X: int = -44 ## Everything stands further left when two are compared.
const PAPERS: int = 28 ## Each its colours, its tiles and its map.
const PAPER := Vector2i(21, 20)
const PAPER_TILES: int = 420
const BARE_ROWS: int = 4 ## Under the wallpaper, in its first tile.
const ACROSS: int = 23 ## Columns from one box to the next.
const MAP := Vector2i(64, 32)
const LEFT: int = 11 ## The first box's column.
const ROWS: Array[int] = [9, 10] ## Of the colours, for either wallpaper.
const EMPTY: int = 9 << 12 | 0x18
const NAME := Vector2i(21, 4)
const NAME_AT := Vector2i(84, 13)
const SCROLL: int = 30
const SEEN := Vector2i(72, 272) ## A place has its picture between these while the boxes slide.
const FIRST_ORDER: int = 11
const FLASH: int = 8
const FLASH_WAIT: int = 3
const BUTTONS := Vector2i(183, 176)
enum Pressed { NONE, PARTY, CLOSE }

var surface: Gen4Surface
var storage: Gen4Storage
var icons: Gen4StorageIcons
var clock: Gen4StorageClock
var offset: int = 0
var slots: Array[Gen4Sprite] = []
var _files: Gen4Files
var _tiles: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
var _side: int = 0 ## Which of the two the open box has.
var _column: int = LEFT
var _buttons: Gen4Sprite


func _init(pictures: Gen4StorageIcons, screen: Gen4Surface, ticker: Gen4StorageClock, comparing: bool) -> void:
	icons = pictures
	storage = pictures.storage
	surface = screen
	clock = ticker
	offset = COMPARE_X if comparing else 0
	_files = pictures.files
	var layer: Gen4Layer = surface.layer(3)
	layer.resize(MAP.x, MAP.y)
	layer.fill(Rect2i(Vector2i.ZERO, MAP), EMPTY)
	layer.scroll = Vector2i(-offset, 0)
	_buttons = surface.sprite(Gen4Cells.open(_files, ARCHIVE, 9, 10, 11).one_row(), Pressed.NONE, BUTTONS + Vector2i(offset, 0), 2, 44)
	_buttons.row = 1
	_paper(storage.current)
	slots = _nobody()
	fill_in()


static func _nobody() -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	out.resize(Gen4State.BOX_SLOTS)
	return out


func spot_of(slot: int) -> Vector2i:
	return GRID + Vector2i(offset + slot % Gen4Storage.COLUMNS * CELL, slot / Gen4Storage.COLUMNS * CELL)


func press(button: Pressed) -> void:
	_buttons.play(button)


func _paper(box: int) -> void:
	var member: int = PAPERS + storage.wallpaper(box) * 3
	surface.colours.load(_files, ARCHIVE, member, ROWS[_side], 1)
	var tiles: PackedByteArray = Nds2d.characters(_files.unpacked(ARCHIVE, member + 1))["pixels"].duplicate()
	tiles.resize(PAPER_TILES * Nds2d.TILE_PIXELS)
	write_name(tiles, storage.name_of(box), NAME_AT, icons.data)
	_tiles[_side] = tiles
	if _tiles[1].is_empty():
		_tiles[1].resize(tiles.size())
	surface.layer(3).put_tiles(_tiles[0] + _tiles[1])
	var map: PackedInt32Array = Nds2d.screen(_files.unpacked(ARCHIVE, member + 2))["entries"]
	var bare: int = ROWS[_side] << 12 | _side * PAPER_TILES
	for x: int in ACROSS:
		for y: int in PAPER.y + BARE_ROWS:
			var entry: int = map[y * PAPER.x + x] & 0xFFF if x < PAPER.x and y < PAPER.y else 0
			surface.layer(3).put_entry((_column + x) % MAP.x, y, bare + entry)


static func write_name(tiles: PackedByteArray, name: String, at: Vector2i, game_data: GameData) -> void: ## Into a wallpaper's first four rows; [param at] is its middle and its top.
	var font: Gen4Font = Gen4Font.of(game_data)
	var window := Gen4Window.new(NAME)
	window.pixels = Nds2d.tiles_to_image(tiles, NAME.x, 0, NAME.x * NAME.y)
	window.colours(2, 1, 0)
	window.write(font, name, at.x - font.text_width(name) / 2, at.y)
	var pixels: PackedByteArray = window.pixels.get_data()
	var across: int = NAME.x * Nds2d.TILE
	for index: int in NAME.x * NAME.y * Nds2d.TILE_PIXELS:
		var tile: int = index / Nds2d.TILE_PIXELS
		tiles[index] = pixels[(tile / NAME.x * Nds2d.TILE + (index >> 3 & 7)) * across + tile % NAME.x * Nds2d.TILE + (index & 7)]
	window.free()


func fill_in() -> void: ## `BoxView_CreateMissingIcons`
	for slot: int in slots.size():
		if slots[slot] == null:
			slots[slot] = _picture(storage.current, slot, spot_of(slot))


func _picture(box: int, slot: int, at: Vector2i) -> Gen4Sprite:
	var mon: Dictionary = storage.mon(Vector2i(box, slot))
	return icons.icon(surface, mon, at, 2, order_of(slot)) if not mon.is_empty() else null


static func order_of(slot: int) -> int:
	return FIRST_ORDER + slot / Gen4Storage.COLUMNS * Gen4Storage.COLUMNS + Gen4Storage.COLUMNS - 1 - slot % Gen4Storage.COLUMNS


func turn_to(box: int, way: int) -> void: ## `BoxView_StartScroll`: [param box], already the open one, slides in from the side [param way] points to.
	var leaving: Array[Gen4Sprite] = slots
	slots = _nobody()
	_side ^= 1
	_column = posmod(_column + way * ACROSS, MAP.x)
	_paper(box)
	clock.play(SCROLL, _slide.bind(box, leaving, surface.layer(3).scroll.x, way * ACROSS * Nds2d.TILE))


func _slide(tick: int, box: int, leaving: Array[Gen4Sprite], from: int, distance: int) -> void:
	var gone: int = distance * tick / SCROLL
	surface.layer(3).scroll = Vector2i(posmod(from + gone, MAP.x * Nds2d.TILE), 0)
	for slot: int in slots.size():
		var home: Vector2i = spot_of(slot)
		var out: int = home.x - gone
		if leaving[slot] != null:
			leaving[slot].position.x = out
			leaving[slot].visible = _seen(out)
		if slots[slot] == null and _seen(out + distance):
			slots[slot] = _picture(box, slot, home)
		if slots[slot] != null:
			slots[slot].position.x = out + distance
	if tick == SCROLL:
		for sprite: Gen4Sprite in leaving:
			if sprite != null:
				sprite.free()


func _seen(x: int) -> bool:
	return x > SEEN.x + offset and x < SEEN.y + offset


func change_paper() -> void: ## `BoxView_StartWallpaperChange`: through white to the wallpaper just chosen.
	await _flash(1)
	_paper(storage.current)
	await _flash(-1)


func _flash(way: int) -> void:
	var first: int = ROWS[_side] * Gen4Palette.ROW
	var source: PackedByteArray = surface.colours.bytes.duplicate()
	var shade: Callable = func(tick: int) -> void:
		var level: int = tick / FLASH_WAIT if way > 0 else FLASH - tick / FLASH_WAIT
		surface.colours.blend(first, Gen4Palette.ROW, Color.WHITE, level * 16 / FLASH, source)
	shade.call(0)
	clock.play(FLASH * FLASH_WAIT, shade)
	await clock.settled()


func take(slot: int) -> Gen4Sprite:
	var out: Gen4Sprite = slots[slot]
	slots[slot] = null
	return out


func put(slot: int, sprite: Gen4Sprite) -> void:
	slots[slot] = sprite
	sprite.position = spot_of(slot)
	sprite.z_index = Gen4Surface.depth(2, order_of(slot))
	refresh(slot)


func drop(slot: int) -> void:
	slots[slot].free()
	slots[slot] = null


func refresh(slot: int, chosen: bool = false) -> void:
	if slots[slot] != null:
		icons.refresh(slots[slot], storage.mon(Vector2i(storage.current, slot)), chosen)


func mark_out(area: Rect2i = Rect2i()) -> void: ## `BoxView_ApplyMultiSelectMonShading`, in columns and rows; also after [member Gen4StorageIcons.mask] changed.
	for slot: int in slots.size():
		refresh(slot, area.has_point(Vector2i(slot % Gen4Storage.COLUMNS, slot / Gen4Storage.COLUMNS)))
