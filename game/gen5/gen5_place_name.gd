class_name Gen5PlaceName
extends RefCounted
## The name of a place as the player walks in. Black and White let its letters slide along a band one after the other
## (`field_place_name.c`, `place_name_letter.c`); the sequels close two shaded corners around the picture.

enum { IDLE, COMING, STAYING, LEAVING }

const ARCHIVE: StringName = &"place_name"
const LAYER: int = 3
const WHOLE: int = 16
const THROUGH: int = 4 ## Sixteenths of the land that are still seen under the band.
const BAND := Rect2i(0, 1, 32, 2)
const BAND_COLOUR: int = 3
const COMES: int = 10
const GOES: int = 20
const HELD: int = 30
const EACH: int = 3
const LETTER := Vector2i(16, 16)
const FROM := Vector2(256.0, 9.0)
const LEFT: float = 14.0
const SPEED: float = -20.0

const NAME := Vector2i(200, 16)
const PARTS: Array[Vector2i] = [Vector2i(30, 3), Vector2i(16, 8), Vector2i(226, 188)] ## The name, the place's picture and the season.
const CORNERS := Vector2i(128, 96)
const SLIDES: Array[int] = [6, 4, 12, 32, -64] ## Frames to come, to sway and to leave, and how far away the upper corner starts and ends.
const SWAY: int = 3
const WHITE_PICTURES: int = 3
const ICON: int = 23
const ICONS: int = 2
const ICON_ROW: int = 1
const SEASON_ROW: int = 2

var _page: Gen4Page
var _state: int = IDLE
var _frame: int = 0
var _next: Array = []
var _sprites: Array[Gen4Sprite] = []
var _targets: PackedFloat32Array = []
var _halves: Array = [] ## The rows that each corner lets the picture through, as rectangles.


func _init(page: Gen4Page) -> void:
	_page = page


func show(text: String, icon: int, season: int) -> void:
	if _state != IDLE:
		_next = [text, icon, season]
		if _state != LEAVING:
			_leave()
		return
	_state = COMING
	_frame = 0
	var layer: Gen4Layer = _page.top.layer(LAYER)
	_page.top.set_priority(LAYER, 1)
	if _is_band():
		_open_band(layer, text)
	else:
		_open_corners(layer, text, icon, season)
	_place()


func hide() -> void:
	for sprite: Gen4Sprite in _sprites:
		sprite.queue_free()
	_sprites.clear()
	_halves.clear()
	_targets.clear()
	if _state != IDLE:
		_page.top.drop(LAYER)
	_state = IDLE


func step() -> void:
	if _state == IDLE:
		return
	_frame += 1
	match _state:
		COMING:
			if _frame > _coming():
				_state = STAYING
				_frame = 0
		STAYING:
			if _frame > HELD:
				_leave()
		LEAVING:
			if _frame > (GOES if _is_band() else SLIDES[2]):
				hide()
				if not _next.is_empty():
					var next: Array = _next
					_next = []
					show(next[0], next[1], next[2])
				return
	_place()


func _leave() -> void:
	_state = LEAVING
	_frame = 0


func _is_band() -> bool:
	return Gen5Layout.family(_page.data.id) == Gen5Layout.FIRST


func _coming() -> int:
	if not _is_band():
		return SLIDES[0] + SLIDES[1]
	return COMES + HELD + _sprites.size() * EACH + _travel(_targets[0] if not _targets.is_empty() else LEFT)


static func _travel(to: float) -> int: ## Frames for a letter to slow down on its place.
	return int((to - FROM.x) * 2.0 / SPEED)


func _place() -> void:
	if _is_band():
		_place_band()
	else:
		_place_corners()


func _open_band(layer: Gen4Layer, text: String) -> void:
	var colours: Gen4Palette = _page.top.colours
	colours.load(_page.files, ARCHIVE, 1, Gen4Palette.ROW - 1, 1)
	_page.top.sprite_colours.load(_page.files, ARCHIVE, 3, 0, 1)
	var tile := PackedByteArray()
	tile.resize(Nds2d.TILE * Nds2d.TILE * 2)
	for at: int in Nds2d.TILE * Nds2d.TILE:
		tile[Nds2d.TILE * Nds2d.TILE + at] = BAND_COLOUR
	layer.put_tiles(tile)
	layer.fill(BAND, 1 | (Gen4Palette.ROW - 1) << 12)
	var font: Gen4Font = Gen5Font.of(_page.data, Gen5Font.NORMAL)
	var x: float = LEFT
	for letter: String in text:
		if letter != " ":
			var drawn := Gen4Window.new(LETTER / Nds2d.TILE)
			drawn.fill(0)
			drawn.colours(1, 2, 0)
			drawn.put_glyph(font, letter, Vector2i.ZERO)
			_add(Gen4Cells.picture(drawn.pixels.get_data(), LETTER.x, LETTER.y), 0)
			drawn.free()
			_targets.append(x)
		x += font.width(letter) + 1.0


func _place_band() -> void:
	var there: float = 1.0
	if _state == LEAVING:
		there = 1.0 - _frame / float(GOES)
	elif _state == COMING:
		there = minf(_frame / float(COMES), 1.0)
	var parts := Vector2i(int(WHOLE * there), int(THROUGH + (WHOLE - THROUGH) * (1.0 - there)))
	_page.top.layer(LAYER).add_up(parts.x, parts.y)
	for index: int in _sprites.size():
		var gone: int = _frame - COMES - HELD - index * EACH if _state == COMING else HELD
		var last: int = _travel(_targets[index])
		var x: float = _targets[index]
		if gone < last:
			var slows: float = -SPEED / last
			x = FROM.x + SPEED * gone + slows * gone * gone / 2.0
		_sprites[index].visible = gone > 0
		_sprites[index].position = Vector2(int(x), FROM.y) + Vector2(LETTER) / 2.0
		_sprites[index].parts = parts if _state == LEAVING else Gen4Palette.SOLID


func _add(cells: Gen4Cells, sequence: int, row: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = _page.top.sprite(cells, sequence, Vector2i.ZERO, 1)
	out.row = row
	_sprites.append(out)
	return out


func _open_corners(layer: Gen4Layer, text: String, icon: int, season: int) -> void:
	var files: Gen4Files = _page.files
	var first: int = WHITE_PICTURES if _page.data.id == &"white2" else 0
	_page.top.colours.load(files, ARCHIVE, first + 1, 0, 1)
	layer.load_tiles(files, ARCHIVE, first)
	layer.load_map(files, ARCHIVE, first + 2)
	var colours: Gen4Palette = _page.top.sprite_colours
	colours.load(files, ARCHIVE, 10, 0, 1)
	colours.load(files, ARCHIVE, 26, ICON_ROW, 1)
	colours.load(files, ARCHIVE, 9, SEASON_ROW, 1)
	var name := Gen4Window.new(NAME / Nds2d.TILE)
	name.fill(0)
	name.colours(15 if first > 0 else 1, 2, 0)
	name.write(Gen5Font.of(_page.data, Gen5Font.NORMAL), text)
	_add(Gen4Cells.picture(name.pixels.get_data(), NAME.x, NAME.y), 0)
	name.free()
	_add(Gen4Cells.open(files, ARCHIVE, icon + ICONS, ICON + 1, ICON), 0, ICON_ROW)
	var shapes: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 8, 7, 6)
	_add(shapes, 2 + season, SEASON_ROW)
	_halves = [_rows(shapes, 0), _rows(shapes, 1)]


static func _rows(shapes: Gen4Cells, cell: int) -> Array[Rect2i]: ## Each as wide as what is drawn there.
	var out: Array[Rect2i] = []
	var image: Image = shapes.image(cell)
	var at: Vector2i = CORNERS + shapes.offset(cell)
	for y: int in image.get_height():
		var row := _run(image, y)
		if row.y <= row.x:
			continue
		var area := Rect2i(at + Vector2i(row.x, y), Vector2i(row.y - row.x, 1))
		if not out.is_empty() and out[-1].position.x == area.position.x and out[-1].size.x == area.size.x:
			out[-1].size.y += 1
		else:
			out.append(area)
	return out


static func _run(image: Image, y: int) -> Vector2i:
	var row: PackedByteArray = image.get_region(Rect2i(0, y, image.get_width(), 1)).get_data()
	var first: int = 0
	var end: int = row.size()
	while first < end and row[first] == 0:
		first += 1
	while end > first and row[end - 1] == 0:
		end -= 1
	return Vector2i(first, end)


func _place_corners() -> void:
	var upper: int = 0
	var lower: int = 0
	if _state == COMING:
		var swayed: float = sin(PI * clampf((_frame - SLIDES[0]) / float(SLIDES[1]), 0.0, 1.0)) * SWAY
		lower = SLIDES[3] - SLIDES[3] * mini(_frame, SLIDES[0]) / SLIDES[0] + int(swayed)
		upper = -lower
	elif _state == LEAVING:
		upper = SLIDES[4] * _frame / SLIDES[2]
		lower = SLIDES[3] * _frame / SLIDES[2]
	for index: int in _sprites.size():
		_sprites[index].position = PARTS[index] + Vector2i(0, lower if index == 2 else upper) + (NAME / 2 if index == 0 else Vector2i.ZERO)
	var shown: Array[Rect2i] = []
	for half: int in 2:
		for row: Rect2i in _halves[half]:
			var moved := Rect2i(row.position + Vector2i(0, lower if half == 1 else upper), row.size).intersection(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE))
			if moved.has_area():
				shown.append(moved)
	_page.top.layer(LAYER).parts = shown
