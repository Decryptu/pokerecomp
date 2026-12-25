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

var tiles := Vector2i.ZERO
var ink: int = Gen4Font.INK
var shadow: int = Gen4Font.SHADOW
var paper: int = Gen4Font.PAPER
var _frame: Gen4Picture
var _arrow: Gen4Picture
var _arrow_files: Array = []


func _init(size: Vector2i = Vector2i.ONE) -> void:
	tiles = size
	show_pixels(Image.create_empty(size.x * Nds2d.TILE, size.y * Nds2d.TILE, false, Image.FORMAT_R8))


func fill(colour: int) -> void: ## `Window_FillTilemap`.
	pixels.fill(Color8(colour, 0, 0))
	touch()


func fill_rect(area: Rect2i, colour: int) -> void:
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
		image = image.duplicate()
		image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
		cover = mask(image)
		across *= 2
	var area := Rect2i(Vector2i.ZERO, Vector2i(mini(across, image.get_width()), image.get_height()))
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
	pixels.blit_rect_mask(image, mask(image), Rect2i(Vector2i.ZERO, image.get_size()), at)
	touch()


func scroll(rows: int) -> void: ## `Window_Scroll`: up by [param rows], paper coming in under it.
	var size: Vector2i = pixels.get_size()
	pixels.blit_rect(pixels.get_region(Rect2i(0, rows, size.x, size.y - rows)), Rect2i(0, 0, size.x, size.y - rows), Vector2i.ZERO)
	fill_rect(Rect2i(0, size.y - rows, size.x, rows), paper)


func frame(data: GameData, kind: Frame, number: int = 0) -> void: ## `Window_DrawStandardFrame` or `Window_DrawMessageBox` with the player's box [param number].
	var files: Gen4Files = data.gen4_files()
	var characters: PackedByteArray = Nds2d.characters(files.unpacked(&"winframe", kind if kind != Frame.MESSAGE else FIRST_MESSAGE + number))["pixels"]
	var base: int = PALETTES.get(Gen4Layout.family(data.id), PALETTES_ELSEWHERE)
	var own := Gen4Palette.new(Gen4Palette.ROW)
	own.load(files, &"winframe", base if kind != Frame.MESSAGE else base + 1 + number)
	unframe()
	_frame = Gen4Picture.new()
	_frame.palette = own
	_frame.show_pixels(_frame_pixels(characters, kind == Frame.MESSAGE), Vector2i(-16 if kind == Frame.MESSAGE else -8, -8))
	add_child(_frame)
	_arrow_files = [files, characters, own]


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
	_arrow.show_pixels(_arrow_pixels(ARROW_FRAMES[step % ARROW_FRAMES.size()]), Vector2i((tiles.x + 1) * 8, 16))


func _arrow_pixels(number: int) -> Image: ## `DrawMessageBoxScrollCursor`: the frame's own right edge with the mark over it.
	var out := PackedByteArray()
	out.resize(256)
	for tile: int in 4:
		_blit_tile(_arrow_files[1], (10 + tile % 2) * 64, out, tile / 2 * 128 + tile % 2 * 8, 16)
	var files: Gen4Files = _arrow_files[0]
	var source: Dictionary = Nds2d.characters(files.unpacked(&"winframe", ARROW_MEMBER))
	var marks: Image = _arrow_sheet(source)
	for y: int in 16:
		for x: int in 12:
			var value: int = marks.get_pixel(4 + x, number * 16 + y).r8 if number * 16 + y < marks.get_height() else 0
			if value != 0:
				out[y * 16 + 1 + x] = value
	return Image.create_from_data(16, 16, false, Image.FORMAT_R8, out)


static func _arrow_sheet(source: Dictionary) -> Image: ## Two tiles across and six down, whichever way the file counts them.
	return Nds2d.tiles_to_image(source["pixels"], 2)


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
