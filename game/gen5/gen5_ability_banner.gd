class_name Gen5AbilityBanner
extends Gen4Window

## The banner that tells an ability at work: it slides in on its owner's side, then its text comes a
## column at a time (`btlv_scu.c`).

enum Phase { HIDDEN, SLIDES, WRITES, FLASHES, SOUNDS, COARSER, FINER, SHOWN }
const TILES := Vector2i(18, 4)
const PLACES: Array[Vector2i] = [Vector2i(0, 112), Vector2i(120, 48)] ## The player's side and the other.
const MEMBERS := Vector2i(0x1E3, 0x1E4) ## Characters, and the colours from their second row on.
const TEXT: int = 0x67
const INKS := Vector3i(1, 2, 0)
const AWAY: int = 144
const SLIDE_TICKS: int = 8
const ROWS := Vector2i(7, 18) ## Where the two lines are written.
const LINE_LEFT: int = 8
const LINE_RIGHT: int = 132
const LINES_SHARE: int = 12
const ALONE: int = 136
const PALE := Vector3i(31, 31, 31)
const COARSEST: int = 15
const COARSE_TICKS: int = 2

var phase: Phase = Phase.HIDDEN
var mon: int = -1
var ability: int = -1
var _page: Gen4Page
var _side: int
var _blank: Image
var _written: Image
var _squared: Image
var _flashes: bool
var _ticks: int
var _colours: PackedByteArray
var _fade: Gen5Fade


func _init(page: Gen4Page, side: int) -> void:
	super(TILES)
	_page = page
	_side = side
	var sequel: bool = Gen5Layout.family(page.data.id) == Gen5Layout.SECOND
	var files: Gen4Files = page.data.gen4_files()
	var tiles_of: PackedByteArray = Nds2d.characters(files.unpacked(&"batt_obj", Gen5Arena.member(sequel, MEMBERS.x)))["pixels"]
	var count: int = TILES.x * TILES.y * Nds2d.TILE_PIXELS
	_blank = Nds2d.tiles_to_image(tiles_of.slice(side * count, (side + 1) * count), TILES.x)
	_colours = Nds2d.palette(files.unpacked(&"batt_obj", Gen5Arena.member(sequel, MEMBERS.y))).slice((side + 1) * Gen4Palette.ROW * 4, (side + 2) * Gen4Palette.ROW * 4)
	palette = Gen4Palette.new(Gen4Palette.ROW)
	palette.put(_colours)
	_fade = Gen5Fade.new(func(now: Gen5Fade) -> void: palette.put(now.blend(_colours)), Gen5Fade.PALETTES)
	z_index = 1
	page.top.layer(2 + side).add_child(self)
	hide_banner()


func tell(whose: int, number: int, words: Array, flashes: bool) -> void: ## [param words]: the Pokémon's name and the ability's.
	if phase != Phase.HIDDEN and whose == mon:
		return
	_write(whose, number, words)
	_flashes = flashes
	phase = Phase.SLIDES
	_ticks = 0


func change(whose: int, number: int, words: Array) -> void: ## The banner stays, and its text becomes another.
	_write(whose, number, words)
	phase = Phase.COARSER
	_ticks = 0
	_page.sound(&"SEQ_SE_DECIDE3")


func hide_banner() -> void:
	phase = Phase.HIDDEN
	visible = false


func tells(whose: int) -> bool:
	return phase != Phase.HIDDEN and mon == whose


func busy() -> bool:
	return phase not in [Phase.HIDDEN, Phase.SHOWN]


func _write(whose: int, number: int, words: Array) -> void:
	if whose == mon and number == ability:
		return
	mon = whose
	ability = number
	var font: Gen4Font = Gen5Font.of(_page.data, Gen5Font.MEDIUM)
	var text: String = Gen4Text.filled(_page.data.gen4_names(&"battle_plain")[TEXT], {0: words[0], 1: words[1]})
	var lines: PackedStringArray = text.split("\n")
	show_pixels(_blank.duplicate())
	colours(INKS.x, INKS.y, INKS.z)
	if lines.size() < 2:
		write(font, text, maxi((ALONE - font.text_width(text)) / 2, 0), ROWS.y)
	else:
		var end: int = LINE_LEFT + font.text_width(lines[0])
		var from: int = LINE_RIGHT - font.text_width(lines[1])
		var short: int = maxi(LINES_SHARE - (end - from), 0)
		write(font, lines[0], LINE_LEFT + short / 2, ROWS.x)
		write(font, lines[1], maxi(from - (short - short / 2), 0), ROWS.y)
	_written = pixels
	show_pixels(_blank.duplicate())


func tick() -> void: ## A sixtieth of a second.
	_ticks += 1
	match phase:
		Phase.SLIDES:
			_slide()
		Phase.WRITES:
			_reveal()
		Phase.FLASHES:
			_fade.tick()
			if not _fade.running:
				phase = Phase.SOUNDS
		Phase.SOUNDS:
			if not _page.playing(&"effect"):
				phase = Phase.SHOWN
		Phase.COARSER, Phase.FINER:
			_blur()


func _slide() -> void:
	if _ticks == 1:
		show_pixels(_blank.duplicate())
		_page.sound(&"SEQ_SE_SHOOTER")
	var left: int = AWAY - (_ticks - 1) * AWAY / SLIDE_TICKS
	position = PLACES[_side] + Vector2i(left if _side == 1 else -left, 0)
	visible = true
	if left == 0:
		phase = Phase.WRITES
		_ticks = 0


func _reveal() -> void:
	if _ticks < TILES.x:
		pixels.blit_rect(_written, Rect2i((_ticks - 1) * Nds2d.TILE, 0, Nds2d.TILE, TILES.y * Nds2d.TILE), Vector2i((_ticks - 1) * Nds2d.TILE, 0))
		touch()
	elif _flashes:
		phase = Phase.FLASHES
		_page.sound(&"SEQ_SE_DECIDE6")
		_fade.start(Gen5Fade.WHOLE, 0, 0, PALE)
	else:
		phase = Phase.SHOWN


func _blur() -> void: ## `G2_SetBGMosaicSize`: the old text in ever larger squares, then the new one in ever smaller ones.
	if _ticks == 1 and phase == Phase.COARSER:
		_squared = pixels.duplicate()
	if _ticks % COARSE_TICKS != 0:
		return
	var step: int = _ticks / COARSE_TICKS
	show_pixels(_in_squares(_squared, (step if phase == Phase.COARSER else COARSEST - step) + 1, PLACES[_side]))
	if step == COARSEST:
		phase = Phase.FINER if phase == Phase.COARSER else Phase.SOUNDS
		_squared = _written
		_ticks = 0


static func _in_squares(source: Image, size: int, corner: Vector2i) -> Image: ## Each of one colour, that of its first pixel; they are counted from the screen's corner.
	var from: PackedByteArray = source.get_data()
	var out := PackedByteArray()
	out.resize(from.size())
	var wide: int = source.get_width()
	for y: int in source.get_height():
		var row: int = maxi(y - (y + corner.y) % size, 0) * wide
		for x: int in wide:
			out[y * wide + x] = from[row + maxi(x - (x + corner.x) % size, 0)]
	return Image.create_from_data(wide, source.get_height(), false, Image.FORMAT_R8, out)
