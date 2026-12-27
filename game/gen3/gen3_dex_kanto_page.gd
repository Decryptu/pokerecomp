class_name Gen3DexKantoPage
extends Gen3DexPage # What FireRed and LeafGreen's Pokédex pages share: the two bars, the paper tiles, their ink, arrows and icons.

const WHITE: int = 0x7FFF
const BLACK: int = 0
const INKS: Array[Vector3i] = [Vector3i(1, 3, 0), Vector3i(5, 1, 0), Vector3i(15, 14, 0), Vector3i(11, 1, 0), Vector3i(1, 2, 15), Vector3i(10, 11, 0)] # `DexScreen_AddTextPrinterParameterized`'s text and shadow, then the palette; last, a locked habitat's.
const PLAIN: int = 0
const COUNTED: int = 2
const BAR: int = 4
const LOCKED: int = 5
const PAPER: int = 14 # Tiles of the page behind everything.
const HABITAT: int = 2
const TURNED: int = 12
const LINE: Dictionary = {"line": 14}
const NUMBER: String = "<EXTRA_SYMBOL 8>"
const CRY: String = "<KEYPAD_ICON 4>CRY"
const ROWS: int = 9
const ROW_HEIGHT: int = 14
const ARROWS: Dictionary = {"left": [Vector2i(16, 80), 0, -1], "right": [Vector2i(224, 80), 0, 1], "up": [Vector2i(200, 19), 4, -1], "down": [Vector2i(200, 141), 4, 1]} # Centre, first tile, and which way it nudges first.
const ICONS: Array[int] = [0x20, 0x64, 0x60, 0x80, 0x48, 0x44, 0x6C, 0x68, 0x88, 0xA4, 0x24, 0x28, 0x2C, 0x40, 0x84, 0x4C, 0xA0, 0x8C] # `sMenuInfoIcons`' first tile by type.
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

var colors: PackedInt32Array
var font: Gen3Font


func _init(owner: Gen3DexScreen) -> void:
	super(owner)
	colors = Gen3Canvas.colors(dex.assets.bytes("national_colors" if dex.national_enabled() else "kanto_colors"), true)
	font = screen.box.font
	font.keypad = colors.slice(240, 256)


func title() -> String:
	return ""


func title_right() -> String: # With one the title keeps left; alone it is centred.
	return ""


func controls() -> String:
	return ""


func controls_left() -> String:
	return ""


func over(canvas: Gen3Canvas) -> void: # The bars' palette fades only when the Pokédex closes.
	if screen.fade_color != BLACK:
		draw_bars(canvas)


func draw_bars(canvas: Gen3Canvas) -> void:
	for y: int in [0, 144]:
		canvas.fill(Rect2i(0, y, 240, 16), colors[255])
	var width: int = font.width(title())
	write(canvas, Vector2i(8 if title_right() != "" else (240 - width) / 2, 2), title(), BAR, Gen3Font.NORMAL)
	write(canvas, Vector2i(232 - font.width(title_right()), 2), title_right(), BAR, Gen3Font.NORMAL)
	write(canvas, Vector2i(8, 146), controls_left(), BAR)
	write(canvas, Vector2i(236 - font.width(controls(), Gen3Font.SMALL), 146), controls(), BAR)


func write(canvas: Gen3Canvas, at: Vector2i, text: String, kind: int = PLAIN, style: StringName = Gen3Font.SMALL, options: Dictionary = LINE) -> int:
	var ink: Vector3i = INKS[kind]
	return font.draw(canvas.image, at, text, PackedInt32Array([colors[ink.z * 16 + ink.x], colors[ink.z * 16 + ink.y]]), style, options)


func write_number(canvas: Gen3Canvas, at: Vector2i, species: int) -> void: # `DexScreen_PrintMonDexNo`.
	write(canvas, at, NUMBER)
	write(canvas, at + Vector2i(9, 0), "%03d" % species)


func tile(number: int, flip: Vector2i = Vector2i.ZERO) -> Image:
	return art("tile/%d/%s" % [number, flip], func() -> Image:
		var out: Image = Gen3Canvas.tiles(dex.assets.bytes("national_tiles" if dex.national_enabled() else "kanto_tiles"), colors, 1, number, 1)
		if flip.x != 0:
			out.flip_x()
		if flip.y != 0:
			out.flip_y()
		return out)


func background(number: int) -> Image: # The whole screen in one tile.
	return art("background/%d" % number, func() -> Image:
		var canvas := Gen3Canvas.new(colors[0])
		canvas.draw_wrapped(tile(number), Vector2i.ZERO, Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE))
		return canvas.image)


func strip(canvas: Gen3Canvas, number: int, cells: Rect2i, flip: Vector2i = Vector2i.ZERO) -> void: # `FillBgTilemapBufferRect`.
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			canvas.draw(tile(number, flip), Vector2i(x, y) * 8)


func frame(canvas: Gen3Canvas, cells: Rect2i, first: int) -> void: # Three tiles and their mirrors, around [param cells].
	for corner: Vector2i in CORNERS:
		strip(canvas, first, Rect2i(cells.position - Vector2i.ONE + corner * (cells.size + Vector2i.ONE), Vector2i.ONE), corner)
	for side: int in 2:
		strip(canvas, first + 1, Rect2i(cells.position.x, cells.position.y - 1 + side * (cells.size.y + 1), cells.size.x, 1), Vector2i(0, side))
		strip(canvas, first + 2, Rect2i(cells.position.x - 1 + side * (cells.size.x + 1), cells.position.y, 1, cells.size.y), Vector2i(side, 0))


func paper(cells: Rect2i, divider: int) -> Image: # `DexScreen_DexPageZoomEffectFrame`: a page of any size, the band across it at row [param divider].
	return art("paper/%s" % cells, func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var above := Rect2i(cells.position, Vector2i(cells.size.x, divider - cells.position.y))
		var below := Rect2i(cells.position.x, divider + 1, cells.size.x, cells.end.y - divider - 1)
		frame(canvas, cells, 4)
		for side: int in 2:
			var x: int = cells.position.x - 1 + side * (cells.size.x + 1)
			strip(canvas, 10, Rect2i(x, cells.end.y, 1, 1), Vector2i(side, 0))
			strip(canvas, 7, Rect2i(x, divider, 1, 1), Vector2i(side, 0))
			strip(canvas, 9, Rect2i(x, divider + 1, 1, below.size.y), Vector2i(side, 0))
		strip(canvas, 11, Rect2i(cells.position.x, cells.end.y, cells.size.x, 1))
		strip(canvas, 1, above)
		strip(canvas, 8, Rect2i(cells.position.x, divider, cells.size.x, 1))
		strip(canvas, 2, below)
		return canvas.image)


func draw_arrow(canvas: Gen3Canvas, name: String) -> void: # `SpriteCallback_ScrollIndicatorArrow`, there only between fades.
	if screen.fade != 0:
		return
	var row: Array = ARROWS[name]
	var picture: Image = art("arrow/" + name, func() -> Image:
		var out: Image = Gen3Canvas.tiles(dex.assets.bytes("arrows"), Gen3Canvas.colors(dex.assets.bytes("arrows_palette")), 2, row[1], 4)
		if name == "right":
			out.flip_x()
		elif name == "down":
			out.flip_y()
		return out)
	var nudge: int = Gen3Trig.sine(screen.clock * 8 * -int(row[2])) * 2 / 256
	canvas.draw(picture, (row[0] as Vector2i) - Vector2i(8, 8) + (Vector2i(nudge, 0) if int(row[1]) == 0 else Vector2i(0, nudge)))


func icon(first: int, width: int, bank: int) -> Image: # `BlitMenuInfoIcon`.
	return art("info/%d" % first, func() -> Image:
		var sheet: Image = Gen3Canvas.tiles(dex.assets.bytes("info_icons"), Gen3Canvas.colors(dex.assets.bytes("info_palette_%d" % bank)), 16)
		return sheet.get_region(Rect2i(first % 16 * 8, first / 16 * 8, width, 12)))


func draw_types(canvas: Gen3Canvas, at: Vector2i, species: int) -> void:
	var types: Array = _data.species(species)["types"]
	for index: int in 1 if int(types[1]) == int(types[0]) else 2:
		var type: int = int(types[index])
		canvas.draw(art("type/%d" % type, func() -> Image: return font.on_plate(icon(ICONS[_data.type_like(type)], 32, 1), _data, type)), at + Vector2i(32 * index, 0))
