class_name Gen4Window
extends Gen4Picture

## A box of pixels in a background (`bg_window.c`'s Window), which text is printed into, and the
## frame around it (`render_window.c`).

enum Frame { SYSTEM, FIELD, MESSAGE }
const PALETTES: Dictionary = {&"heartgold": 25} ## The `winframe` member with the system frame's colours; the message boxes' follow it.
const PALETTES_ELSEWHERE: int = 24
const FIRST_MESSAGE: int = 2
const ARROW_MEMBER: int = 22
const ARROW_FRAMES: Array[int] = [0, 1, 2, 1]
const DIAL_MEMBER: int = 23
const DIAL_FRAMES: int = 8
const SIGN_PICTURE := Vector2i(6, 4) ## Tiles of what a map or an arrow signpost shows, left of its text.
const SIGN_FIRST: Array[int] = [33, 2] ## `field_board`'s first picture for either.
const MESSAGE_TILES: int = 18
const ONCE: int = 2 ## Rows of a letter of twice the height that are not there twice (`glyphTable` 0xFFFC).

var tiles := Vector2i.ZERO
var ink: int = Gen4Font.INK
var shadow: int = Gen4Font.SHADOW
var paper: int = Gen4Font.PAPER
var dress: Array[PackedByteArray] = [] ## The colours that a place has for its own, with the first message box: of the text, of that box, and of the standard frame.
var corners: int = 0 ## The colour of its own that a message box shows where it is clear (`ReplaceTransparentTiles`).
var _frame: Gen4Picture
var _arrow: Gen4Picture
var _undimmed: Array[PackedByteArray] = [] ## The colours of [method dim], as they are.
var _arrow_files: Array = []
var _emptied: int = -1 ## The paper of a window emptied since it was last shown.
var _indicators: int = -1 ## The `font` member with the marks of the two screens.


func _init(size: Vector2i = Vector2i.ONE) -> void:
	tiles = size
	show_pixels(Image.create_empty(size.x * Nds2d.TILE, size.y * Nds2d.TILE, false, Image.FORMAT_R8))


func fill(colour: int) -> void: ## `Window_FillTilemap`.
	_emptied = -1
	pixels.fill(Color8(colour, 0, 0))
	touch()


func empty() -> void: ## A fill that is not copied to the screen: what was written stays seen until something else is.
	_emptied = paper


func _settle() -> void:
	if _emptied >= 0:
		fill(_emptied)


func fill_rect(area: Rect2i, colour: int) -> void:
	_settle()
	pixels.fill_rect(area, Color8(colour, 0, 0))
	touch()


func colours(ink_colour: int, shadow_colour: int, paper_colour: int) -> void: ## `TEXT_COLOR`, for the text printed from here on.
	ink = ink_colour
	shadow = shadow_colour
	paper = paper_colour


func put_glyph(font: Gen4Font, character: String, at: Vector2i, double: bool = false) -> int: ## Answers how far it moved the pen.
	var across: int = font.width(character)
	var drawn: Array = font.glyph(character, ink, shadow, paper)
	var image: Image = drawn[0]
	var cover: Image = drawn[1]
	if double:
		var tall := Image.create_empty(image.get_width(), image.get_height() * 2 - ONCE, false, image.get_format())
		for y: int in tall.get_height():
			tall.blit_rect(image, Rect2i(0, mini(y, (y + ONCE) / 2), image.get_width(), 1), Vector2i(0, y))
		image = tall
		cover = mask(image)
	var area := Rect2i(Vector2i.ZERO, Vector2i(mini(across, image.get_width()), image.get_height()))
	_settle()
	pixels.blit_rect_mask(image, cover, area, at)
	touch()
	return across


static func mask(image: Image) -> Image: ## Index 0 of what is printed leaves the window as it is.
	var from: PackedByteArray = image.get_data()
	var out := PackedByteArray()
	out.resize(from.size() * 2)
	for index: int in from.size():
		out[index * 2 + 1] = 255 if from[index] != 0 else 0
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_LA8, out)


func write(font: Gen4Font, text: String, x: int = 0, y: int = 0, spacing: int = 0) -> void: ## A whole text at once (`TEXT_SPEED_NO_TRANSFER`).
	var printer := Gen4Printer.new(self, font, text, Vector2i(x, y), spacing)
	printer.finish()


func write_right(font: Gen4Font, text: String, right: int, y: int = 0) -> void:
	write(font, text, right - font.text_width(text), y)


func write_centred(font: Gen4Font, text: String, y: int = 0) -> void:
	write(font, text, (tiles.x * Nds2d.TILE - font.text_width(text)) / 2, y)


func put_image(image: Image, at: Vector2i) -> void: ## Indexed pixels, over what is there.
	_settle()
	pixels.blit_rect_mask(image, mask(image), Rect2i(Vector2i.ZERO, image.get_size()), at)
	touch()


func indicator(number: int) -> void: ## `Text_RenderScreenIndicator`: the mark, at a framed window's right end, of the screen an answer is given on.
	if _indicators >= 0:
		var marks: PackedByteArray = Nds2d.characters((_arrow_files[0] as Gen4Files).unpacked(&"font", _indicators))["pixels"]
		put_image(Nds2d.tiles_to_image(marks, 3, number * 12, 12), Vector2i((tiles.x - 3) * Nds2d.TILE, 0))


func scroll(rows: int) -> void: ## `Window_Scroll`: up by [param rows], paper coming in under it.
	var size: Vector2i = pixels.get_size()
	_settle()
	pixels.blit_rect(pixels.get_region(Rect2i(0, rows, size.x, size.y - rows)), Rect2i(0, 0, size.x, size.y - rows), Vector2i.ZERO)
	fill_rect(Rect2i(0, size.y - rows, size.x, rows), paper)


func frame(data: GameData, kind: Frame, number: int = 0) -> void: ## `Window_DrawStandardFrame` or `Window_DrawMessageBox` with the player's box [param number].
	var files: Gen4Files = data.gen4_files()
	if not dress.is_empty():
		number = 0
		kind = kind if kind == Frame.MESSAGE else Frame.FIELD
	var characters: PackedByteArray = Nds2d.characters(files.unpacked(&"winframe", kind if kind != Frame.MESSAGE else FIRST_MESSAGE + number))["pixels"]
	if corners > 0 and kind == Frame.MESSAGE:
		for index: int in MESSAGE_TILES * Nds2d.TILE_PIXELS:
			characters[index] = characters[index] if characters[index] != 0 else corners
	var base: int = PALETTES.get(Gen4Layout.family(data.id), PALETTES_ELSEWHERE)
	var own := Gen4Palette.new(Gen4Palette.ROW)
	own.load(files, &"winframe", base if kind != Frame.MESSAGE else base + 1 + number)
	if not dress.is_empty():
		palette.put(dress[0])
		own.put(dress[1 if kind == Frame.MESSAGE else 2])
	unframe()
	_frame = Gen4Picture.new()
	_frame.palette = own
	_frame.show_pixels(_frame_pixels(characters, kind == Frame.MESSAGE), Vector2i(-16 if kind == Frame.MESSAGE else -8, -8))
	add_child(_frame)
	_arrow_files = [files, characters, own]
	_indicators = int(Gen4Font.TEXT_COLOURS.get(Gen4Layout.family(data.id), Gen4Font.TEXT_COLOURS_ELSEWHERE)) - 1


func dim(sixteenths: int) -> void: ## Text and frame, towards black.
	var palettes: Array[Gen4Palette] = [palette]
	if _frame != null:
		palettes.append(_frame.palette)
	for index: int in palettes.size():
		if _undimmed.size() < palettes.size():
			_undimmed.append(palettes[index].bytes.duplicate())
		palettes[index].blend(0, Gen4Palette.ROW, Color.BLACK, sixteenths, _undimmed[index])
	if sixteenths == 0:
		_undimmed.clear()


func dimmed() -> bool:
	return not _undimmed.is_empty()


func recolour_frame(colours: Gen4Palette, number: int) -> void: ## With row [param number] of [param colours].
	_frame.palette.put(colours.bytes, 0, Gen4Palette.ROW, number * Gen4Palette.ROW)


func sign_frame(data: GameData, kind: int, picture: int) -> void: ## `Window_DrawSignpost`: [param kind] 0 shows a town's map and 1 a route's arrow; the others are a message box in wood or stone.
	var files: Gen4Files = data.gen4_files()
	var characters: PackedByteArray = Nds2d.characters(files.unpacked(&"field_board", 0))["pixels"]
	var own := Gen4Palette.new(Gen4Palette.ROW)
	own.load(files, &"field_board", 1, 0, 1, kind)
	palette.put(own.bytes)
	unframe()
	_frame = Gen4Picture.new()
	_frame.palette = own
	if kind < SIGN_FIRST.size():
		var shown: PackedByteArray = Nds2d.characters(files.unpacked(&"field_board", SIGN_FIRST[kind] + picture))["pixels"]
		_frame.show_pixels(_sign_pixels(characters, shown), Vector2i(-72, -8))
	else:
		_frame.show_pixels(_frame_pixels(characters, true), Vector2i(-16, -8))
	add_child(_frame)
	_arrow_files = [files, characters, own]


func _sign_pixels(characters: PackedByteArray, shown: PackedByteArray) -> Image: ## Nine columns before the text: two of frame, the picture, and one more of frame.
	var size := Vector2i(tiles.x + 12, tiles.y + 2)
	var out := PackedByteArray()
	out.resize(size.x * size.y * 64)
	for y: int in size.y:
		var row: int = 0 if y == 0 else 2 if y == size.y - 1 else 1
		for x: int in size.x:
			var column: int = x if x < 2 else 2 if x < tiles.x + 9 else x - tiles.x - 6
			var corner: int = (y * size.x * 8 + x) * 8
			if row != 1 or column != 2 or x == 8:
				_blit_tile(characters, (row * 6 + column) * 64, out, corner, size.x * 8)
			elif x < 2 + SIGN_PICTURE.x:
				_blit_tile(shown, ((y - 1) * SIGN_PICTURE.x + x - 2) * 64, out, corner, size.x * 8)
	return Image.create_from_data(size.x * 8, size.y * 8, false, Image.FORMAT_R8, out)


func unframe() -> void:
	arrow(-1)
	if _frame != null:
		remove_child(_frame)
		_frame.free()
		_frame = null


func _frame_pixels(characters: PackedByteArray, message: bool) -> Image: ## Columns and rows of the source, with its third (or second) repeated across the window.
	var left: int = 2 if message else 1
	var stride: int = 6 if message else 3
	var size := Vector2i(tiles.x + stride - 1, tiles.y + 2)
	var out := PackedByteArray()
	out.resize(size.x * size.y * 64)
	for y: int in size.y:
		var from_row: int = 0 if y == 0 else 2 if y == size.y - 1 else 1
		for x: int in size.x:
			var column: int = x if x < left else left if x < left + tiles.x else x - tiles.x + 1
			if from_row == 1 and column == left:
				continue
			_blit_tile(characters, (from_row * stride + column) * 64, out, (y * size.x * 8 + x) * 8, size.x * 8)
	return Image.create_from_data(size.x * 8, size.y * 8, false, Image.FORMAT_R8, out)


static func _blit_tile(from: PackedByteArray, at: int, to: PackedByteArray, corner: int, stride: int) -> void:
	for y: int in 8:
		for x: int in 8:
			to[corner + x] = from[at + x]
		at += 8
		corner += stride


func arrow(step: int) -> void: ## The bouncing mark at a message box's right edge while a press is waited for; -1 takes it away.
	if _arrow != null and step < 0:
		remove_child(_arrow)
		_arrow.free()
		_arrow = null
	if step < 0 or _arrow_files.is_empty():
		return
	if _arrow == null:
		_arrow = Gen4Picture.new()
		_arrow.palette = _arrow_files[2]
		add_child(_arrow)
	_arrow.show_pixels(_mark_pixels(ARROW_MEMBER, ARROW_FRAMES[step % ARROW_FRAMES.size()], Rect2i(4, 0, 12, 16), Vector2i(1, 0)), Vector2i((tiles.x + 1) * 8, 16))


func dial(step: int) -> void: ## `Window_AddWaitDial`: the turning mark of something that takes time, in the arrow's place; [method arrow] with -1 takes it away.
	if _arrow == null:
		arrow(0)
	if _arrow != null:
		_arrow.show_pixels(_mark_pixels(DIAL_MEMBER, step % DIAL_FRAMES, Rect2i(0, 0, 16, 16)), Vector2i((tiles.x + 1) * 8, 16))


func _mark_pixels(member: int, number: int, from: Rect2i, to: Vector2i = Vector2i.ZERO) -> Image: ## `DrawMessageBoxScrollCursor`: the frame's own right edge with a mark over it.
	var out := PackedByteArray()
	out.resize(256)
	for tile: int in 4:
		_blit_tile(_arrow_files[1], (10 + tile % 2) * 64, out, tile / 2 * 128 + tile % 2 * 8, 16)
	var files: Gen4Files = _arrow_files[0]
	var marks: Image = Nds2d.tiles_to_image(Nds2d.characters(files.unpacked(&"winframe", member))["pixels"], 2) ## Two tiles across, whichever way the file counts them.
	for y: int in from.size.y:
		for x: int in from.size.x:
			var value: int = marks.get_pixel(from.position.x + x, number * 16 + y).r8 if number * 16 + y < marks.get_height() else 0
			if value != 0:
				out[(to.y + y) * 16 + to.x + x] = value
	return Image.create_from_data(16, 16, false, Image.FORMAT_R8, out)


func flush() -> void:
	super()
	for child: Gen4Picture in [_frame, _arrow]:
		if child != null:
			child.flush()


func paint(canvas: PackedByteArray, size: Vector2i, offset: Vector2i) -> void:
	super(canvas, size, offset)
	for child: Gen4Picture in [_frame, _arrow]:
		if child != null:
			child.paint(canvas, size, offset + Vector2i(position))
