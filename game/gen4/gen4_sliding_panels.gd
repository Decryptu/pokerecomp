class_name Gen4SlidingPanels
extends RefCounted

## Panels and buttons that slide over a storage screen, each a picture made once of the cartridge's
## tiles with its rows of colours in the numbers of its pixels. Which there are is up to who extends it.

enum { LAYER, SIZE, SHOWN, AWAY }
const PRESSED: int = 4
const PRESSED_AFTER: int = 2

var data: GameData
var surface: Gen4Surface
var clock: Gen4StorageClock
var places: Array[Array] = [] ## The background, then in tiles the size and the two ends of the way.
var windows: Array[Gen4Window] = []
var frame_first: int = 0 ## Maps number the frame's tiles from here.
var _tiles: PackedByteArray
var _frame: PackedByteArray


func _init(screen: Gen4Surface, game_data: GameData, ticker: Gen4StorageClock) -> void:
	surface = screen
	data = game_data
	clock = ticker


func _make(which: Array[Array]) -> void:
	places = which
	for place: Array in places:
		windows.append(_window(place[LAYER], Rect2i(place[AWAY], place[SIZE])))


func _window(layer: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = surface.window(layer, area, 0)
	out.fill(0)
	return out


func _put_map(window: Gen4Window, member: int) -> void:
	var map: Dictionary = Nds2d.screen(data.gen4_files().unpacked(&"box", member))
	var wide: int = map["width"]
	var entries: PackedInt32Array = map["entries"]
	for index: int in entries.size():
		_put(window, entries[index], Vector2i(index % wide, index / wide))


func _put(window: Gen4Window, entry: int, spot: Vector2i) -> void:
	var number: int = entry & 0x3FF
	var source: PackedByteArray = _tiles if number < frame_first else _frame
	var from: int = (number if number < frame_first else number - frame_first) * Nds2d.TILE_PIXELS
	var pixels: PackedByteArray = source.slice(from, from + Nds2d.TILE_PIXELS)
	for index: int in pixels.size():
		if pixels[index] != 0:
			pixels[index] |= entry >> 12 << 4
	var tile: Image = Image.create_from_data(Nds2d.TILE, Nds2d.TILE, false, Image.FORMAT_R8, pixels)
	if entry & 0x400 != 0:
		tile.flip_x()
	if entry & 0x800 != 0:
		tile.flip_y()
	window.put_image(tile, spot * Nds2d.TILE)


func _frame_button(window: Gen4Window, area: Rect2i, row: int, inside: int, high: int) -> void: ## [param area] in tiles, of a frame three tiles wide and [param high] tall.
	window.fill_rect(Rect2i(area.position * Nds2d.TILE, area.size * Nds2d.TILE).grow(-Nds2d.TILE), row << 4 | inside)
	for y: int in area.size.y:
		for x: int in area.size.x:
			var part := Vector2i(int(x > 0) + int(x == area.size.x - 1), y if y == 0 else high - 1 if y == area.size.y - 1 else 1)
			if part.x != 1 or part.y == 0 or part.y == high - 1:
				_put(window, row << 12 | frame_first + part.y * 3 + part.x, area.position + Vector2i(x, y))


func go(panel: int, shown: bool, moved: Callable = Callable()) -> void:
	slide(panel, places[panel][SHOWN if shown else AWAY], moved)


func slide(panel: int, to: Vector2i, moved: Callable = Callable()) -> void: ## A tile a tick, [param moved] being told after each.
	var window: Gen4Window = windows[panel]
	var from: Vector2i = at(panel)
	var way: Vector2i = to - from
	var ticks: int = maxi(absi(way.x), absi(way.y))
	if ticks > 0:
		clock.play(ticks, func(tick: int) -> void:
			window.position = (from + way * tick / ticks) * Nds2d.TILE
			if moved.is_valid():
				moved.call())


func set_at(panel: int, spot: Vector2i) -> void:
	windows[panel].position = spot * Nds2d.TILE


func at(panel: int) -> Vector2i: ## In tiles.
	return Vector2i(windows[panel].position) / Nds2d.TILE


func is_shown(panel: int) -> bool:
	return at(panel) != places[panel][AWAY]


func press(panel: int, part: Rect2i = Rect2i()) -> void: ## `ov14_021E5F4C`: it takes the colours of the row beside its own for a moment.
	var area := Rect2i(part.position * Nds2d.TILE, part.size * Nds2d.TILE) if part.has_area() else Rect2i(Vector2i.ZERO, windows[panel].pixels.get_size())
	_recolour(windows[panel], area)
	await clock.steps(PRESSED / Gen4StorageClock.TICKS)
	_recolour(windows[panel], area)
	await clock.steps(PRESSED_AFTER / Gen4StorageClock.TICKS)


func _recolour(window: Gen4Window, area: Rect2i) -> void:
	var part: Image = window.pixels.get_region(area)
	var pixels: PackedByteArray = part.get_data()
	for index: int in pixels.size():
		if pixels[index] != 0:
			pixels[index] ^= 1 << 4
	window.put_image(Image.create_from_data(area.size.x, area.size.y, false, Image.FORMAT_R8, pixels), area.position)
