class_name Gen5BoxList
extends RefCounted

## The boxes beside the open one: six small pictures of them, four and what comes after either way,
## with how many Pokémon each holds, and the name of the one that the hand is on.

const ARCHIVE: StringName = &"box"
const THUMB: int = 32
const THUMB_TILES: int = 71
const THUMB_COLOURS: int = 72
const GROUND: int = 8 ## The colour of the picture that the wallpaper's takes the place of.
const GROUNDS: Array[int] = [
	0x1B, 0x17, 0x1C, 0x1D, 0x1E, 0x1F, 0x20, 0x21, 0x22, 0x23, 0x24, 0x25, 0x26, 0x27, 0x10, 0x28, 0x18, 0x29, 0x2A, 0x2B, 0x2C, 0x2D, 0x2E, 0x2F,
]
const DOTS := Vector2i(10, 11)
const DOT := Vector2i(2, 2)
const FIRST_BODY: int = 16
const DRAWN: int = 6
const TALL: int = 34
const FROM_PANEL: int = 44 ## Pixels from the panel's side to the middle of a picture.
const COUNT := Vector2i(68, 6) ## The middle of a count from the panel's side and the middle of its picture.
const FULL := Vector2i(5, 4)
const NORMAL := Vector2i(1, 2)
const NAME_AT := Vector2i(206, 52)
const NAME_ORDER: int = 30
const FRAME: int = 5
const LIT: int = 0
const SCROLL: Array[int] = [8, 16, 24, 32, 34] ## Pixels after each tick.

var scroll: int = 0 ## The box in the first row.
var _view: Gen5BoxView
var _storage: Gen5Storage
var _panels: Gen5BoxPanels
var _thumbs: Array[Gen4Sprite] = []
var _counts: Array[Gen4Sprite] = []
var _light: Gen4Sprite
var _name: Array[Gen4Sprite] = []
var _open: bool = false


func _init(view: Gen5BoxView, storage: Gen5Storage, panels: Gen5BoxPanels) -> void:
	_view = view
	_storage = storage
	_panels = panels
	view.surface.sprite_colours.load(view.data.gen4_files(), ARCHIVE, THUMB_COLOURS, 0, 3)


func box_at(row: int) -> int:
	return posmod(scroll + row, _storage.total())


func open(from: int = _storage.current) -> void: ## Slides in with [param from] in its first row.
	scroll = from
	_open = true
	draw()
	_panels.go(Gen5BoxPanels.Board.LIST, true, _follow)


func close() -> void:
	name_row(-1)
	_open = false
	_panels.go(Gen5BoxPanels.Board.LIST, false, _follow)


func is_open() -> bool:
	return _open


func draw() -> void:
	for sprite: Gen4Sprite in _thumbs + _counts:
		sprite.free()
	_thumbs.clear()
	_counts.clear()
	for index: int in DRAWN:
		var box: int = box_at(index - 1)
		_thumbs.append(_view.surface.sprite(_thumb(box), 0, Vector2i.ZERO, 1, 80))
		var count: int = _storage.count(box)
		var inks: Vector2i = FULL if count == Gen4State.BOX_SLOTS else NORMAL
		var number: Gen4Sprite = _view.letters(str(count), Vector2i(2, 1), inks, 0, Gen5Font.of(_view.data, Gen5Font.NUMBERS))
		number.z_index = Gen4Surface.depth(1, NAME_ORDER)
		_counts.append(number)
	if _light == null:
		_light = _view.ui_sprite(LIT, Vector2i.ZERO, 1, 6)
	_place(0)


func redraw() -> void: ## If it is there at all.
	if _open:
		draw()


func _follow() -> void:
	_place(0)


func _place(by: int) -> void:
	var left: int = _panels.at(Gen5BoxPanels.Board.LIST).x * Nds2d.TILE
	var lit: int = -1
	for index: int in DRAWN:
		_thumbs[index].position = Vector2(left + FROM_PANEL, index * TALL + by)
		_counts[index].position = _thumbs[index].position + Vector2(COUNT) - Vector2(FROM_PANEL, 0)
		if box_at(index - 1) == _storage.current:
			lit = index
	_light.visible = lit >= 0
	if lit >= 0:
		_light.position = _thumbs[lit].position


func move(way: int) -> void: ## A row down or up.
	name_row(-1)
	_view.clock.play(SCROLL.size(), func(tick: int) -> void:
		if tick < SCROLL.size():
			_place(-way * SCROLL[tick - 1])
		else:
			scroll = box_at(way)
			draw())


func spot(row: int) -> Vector2i: ## The middle of its picture.
	return Vector2i(_thumbs[row + 1].position)


func name_row(row: int) -> void: ## Beside the list, the name of the box in [param row]; none for -1.
	for sprite: Gen4Sprite in _name:
		sprite.free()
	_name.clear()
	if row < 0:
		return
	var at: Vector2i = NAME_AT + Vector2i(0, row * TALL)
	_name.append(_view.ui_sprite(FRAME, at, 1, NAME_ORDER + 10))
	var letters: Gen4Sprite = _view.letters(_storage.name_of(box_at(row)), Gen5BoxView.NAME_TILES, NORMAL)
	letters.position = at
	letters.z_index = Gen4Surface.depth(1, NAME_ORDER)
	_name.append(letters)


func _thumb(box: int) -> Gen4Cells:
	var pixels: PackedByteArray = Nds2d.characters(_view.data.gen4_files().unpacked(ARCHIVE, THUMB_TILES))["pixels"].duplicate()
	for index: int in pixels.size():
		if pixels[index] == GROUND:
			pixels[index] = GROUNDS[_storage.wallpaper(box)]
	var image: Image = Nds2d.tiles_to_image(pixels, THUMB / Nds2d.TILE)
	for slot: int in Gen4State.BOX_SLOTS:
		var mon: Dictionary = _storage.mon(Vector2i(box, slot))
		if not mon.is_empty():
			var at: Vector2i = DOTS + Vector2i(slot % Gen4Storage.COLUMNS, slot / Gen4Storage.COLUMNS) * DOT
			image.fill_rect(Rect2i(at, DOT), Color8(FIRST_BODY + Gen4StorageIcons.body_of(_view.data, mon), 0, 0))
	return Gen4Cells.picture(image.get_data(), THUMB, THUMB)
