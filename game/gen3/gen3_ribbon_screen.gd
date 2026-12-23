class_name Gen3RibbonScreen
extends Gen3PokenavPage # `pokenav_ribbons_summary.c`: a winner's ribbons, and two lines about the chosen one. Options: `rows` and `index` from [Gen3PokenavMonList], and `gifts`, the save's numbers of its seven gift ribbons.

const SLIDES: Dictionary = { # The picture's way out and in, a frame each. Emerald divides a negative number as if it had no sign, so its picture is gone at once but for one frame.
	&"ruby": {"out": [-16, -32, -48, -64, -80], "in": [-64, -48, -32, -16, 0]},
	&"emerald": {"out": [-80, -80, -37, -80, -80, -80, -80], "in": [-60, -48, -36, -24, -12, 0, 0]},
}
const PICTURE: Dictionary = {&"ruby": Vector2i(6, 72), &"emerald": Vector2i(8, 72)}
const NAME: Dictionary = {&"ruby": Vector2i(104, 8), &"emerald": Vector2i(112, 8)}
const PAPERS: Array[Array] = [[Rect2i(112, 8, 104, 16), "text_palette", 1], [Rect2i(8, 40, 56, 16), "palette", 1], [Rect2i(96, 104, 128, 32), "palette", 4]] # Emerald's windows.
const INKS: Dictionary = {&"ruby": ["text_palette", 1, 5], &"emerald": ["palette", 2, 3]}
const BANKS: Dictionary = {&"ruby": 2, &"emerald": 1}
const PLACE := Vector2i(8, 40)
const WORDS := Vector2i(96, 104)
const ICONS := Vector2i(88, 32)
const CELL: int = 16
const COVER := Rect2i(88, 32, 152, 64) # Ruby's window without the ribbons, while the next picture comes,
const BACKDROP: int = 14 # and the colour behind.
const BACK: Array[int] = [13, 0x100]
const ZOOMS: int = 4 # A chosen ribbon grows from 16 pixels to 32.

var rows: Array[Dictionary] = []
var index: int = 0
var ribbons: Gen3Ribbons
var chosen: bool = false
var lines: Array[PackedByteArray] = [] # The chosen ribbon's; the count is shown without them.
var _pieces: Gen3PokenavMonArt
var _assets: Gen3Assets
var _shown: int = 0 # Whose picture and ribbons, and
var _named: int = 0 # whose name and place.
var _covered: bool = false
var _slide: int = 0
var _ticks: int = 0
var _zoom: int = -1
var _big: int = 0 # The big ribbon's place.


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(data, events, options)
	_assets = data.gen3_assets(&"ribbons")
	_pieces = Gen3PokenavMonArt.new(_assets, box, Gen3PokenavMons.new(data, events))
	rows.assign(options["rows"])
	index = options.get("index", 0)
	_named = index
	_turn()
	_covered = false
	help = "ribbons"
	titles.assign(["ribbons"])
	_title_ticks = TITLE_FRAMES[engine]
	var steps: Array = []
	if engine == &"ruby":
		_slide = SLIDES[engine]["out"][-1]
		steps = [_slid.bind("in")]
	enter(steps, [_page, _icons, _back, _picture])


func idle() -> void:
	if chosen:
		_read_ribbon()
		return
	var way: int = int(PokeButton.DOWN in _repeated) - int(PokeButton.UP in _repeated)
	var to: int = clampi(index + way, 0, rows.size() - 1)
	if to != index:
		play("select")
		index = to
		var steps: Array = [_slid.bind("out"), call_once(_turn), _slid.bind("in")]
		steps.insert(3 if engine == &"ruby" else 2, call_once(_tell))
		run(steps)
	elif PokeButton.A in _pressed:
		play("select")
		chosen = true
		if engine == &"ruby":
			help = "ribbon"
		run([_grow, call_once(_describe)])
	elif PokeButton.B in _pressed:
		play("select")
		run([_dimmed.bind(float(FADE_FULL)), call_once(finish.bind({"action": "close", "index": index}))])


func _read_ribbon() -> void: # `HandleExpandedRibbonInput`.
	for way: Array in [[PokeButton.UP, Vector2i.UP], [PokeButton.DOWN, Vector2i.DOWN], [PokeButton.LEFT, Vector2i.LEFT], [PokeButton.RIGHT, Vector2i.RIGHT]]:
		if way[0] in _repeated and ribbons.move(way[1]):
			play("select")
			run([_shrink, _grow, call_once(_describe)])
			return
	if PokeButton.B in _pressed:
		play("select")
		run([_shrink, call_once(_leave_ribbon)])


func _leave_ribbon() -> void:
	chosen = false
	lines.clear()
	help = "ribbons"


func _turn() -> void:
	_shown = index
	_covered = engine == &"ruby"
	ribbons = Gen3Ribbons.new(rows[index]["mon"])


func _tell() -> void:
	_named = index
	_covered = false


func _describe() -> void: # `PrintRibbonNameAndDescription`. A gift the save has no number for says nothing: Ruby clears the lines, and Emerald leaves what was there.
	help = "ribbon"
	var ribbon: int = ribbons.at(ribbons.position)
	var gifts: Array = _options.get("gifts", [])
	var gift: int = ribbon - Gen3Ribbons.FIRST_GIFT
	if gift >= 0 and (gift >= gifts.size() or int(gifts[gift]) == 0):
		if engine == &"ruby":
			lines.assign([Gen3Text.encode(""), Gen3Text.encode("")])
		return
	var name: String = "ribbon_%d" % ribbon if gift < 0 else "gift_%d" % (int(gifts[gift]) - 1)
	lines.assign([_assets.bytes(name + "_0"), _assets.bytes(name + "_1")])


func _slid(way: String) -> bool:
	_slide = SLIDES[engine][way][_ticks]
	_ticks = (_ticks + 1) % (SLIDES[engine][way] as Array).size()
	return _ticks == 0


func _grow() -> bool:
	_big = ribbons.position
	_zoom += 1
	return _zoom == ZOOMS


func _shrink() -> bool:
	_zoom -= 1
	return _zoom < 0


func paint(canvas: Gen3Canvas) -> void:
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), _pieces.color("palette", BACKDROP))
	canvas.draw(_page(), Vector2i.ZERO)
	if _covered:
		canvas.fill(COVER, _pieces.color("palette", BACKDROP))
	else:
		canvas.draw(_icons(), ICONS)
	if engine == &"ruby":
		canvas.draw(_back(), Vector2i.ZERO)
	for paper: Array in PAPERS if engine == &"emerald" else []:
		canvas.fill(paper[0], _pieces.color(paper[1], paper[2]))
	_paint_words(canvas)
	canvas.draw(_picture(), (PICTURE[engine] as Vector2i) + Vector2i(_slide, 0))
	if _zoom >= 0:
		var side: int = CELL + _zoom * ZOOMS
		var middle: Vector2i = ICONS + Vector2i(_big % Gen3Ribbons.ROW, _big / Gen3Ribbons.ROW) * CELL + Vector2i(CELL, CELL) / 2
		canvas.draw(_pieces.made("big_%d_%d" % [ribbons.at(_big), side], _large.bind(ribbons.at(_big), side)), middle - Vector2i(side, side) / 2)


func _paint_words(canvas: Gen3Canvas) -> void:
	var ink: PackedInt32Array = _pieces.ink(INKS[engine])
	var line := Vector2i(0, int(engine == &"emerald"))
	canvas.draw(_pieces.row(rows[_named], "ribbon"), NAME[engine])
	Gen3PokenavMonList.draw_total(canvas, box.font, PLACE + line, _named + 1, rows.size(), ink)
	for row: int in lines.size():
		box.font.draw(canvas.image, WORDS + line + Vector2i(0, row * CELL), lines[row], ink)
	if lines.is_empty() and not _covered:
		box.font.draw(canvas.image, WORDS + line, _assets.bytes("text_ribbons") + Gen3Text.encode(" %d" % int(rows[_named]["value"])), ink)


func _page() -> Image:
	return _layer("", BANKS[engine], 0)


func _back() -> Image: # Ruby's box behind the picture.
	return _layer("back_", BACK[0], BACK[1]) if engine == &"ruby" else null


func _layer(name: String, bank: int, base: int) -> Image:
	return _pieces.made("layer_" + name, func() -> Image:
		return Gen3Canvas.tilemap(_assets.bytes(name + "tiles"), _assets.bytes(name + "map"), Gen3Canvas.colors(_assets.bytes(name + "palette")), Vector2i(30, 20), {"stride": 32, "bank": bank, "base": base}))


func _picture() -> Image:
	return Gen3Pictures.mon(_data, rows[_shown]["mon"])


func _icons() -> Image:
	return _pieces.made("icons_%d" % _shown, _small.bind(ribbons))


func _small(shown: Gen3Ribbons) -> Image: # `DrawAllRibbonsSmall`: half of each is kept.
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(Gen3Ribbons.ROW, Gen3Ribbons.GIFT_ROW + 1) * CELL)
	for cell: int in shown.cells():
		canvas.draw(_whole("small_tiles", shown.at(cell), 1), Vector2i(cell % Gen3Ribbons.ROW, cell / Gen3Ribbons.ROW) * CELL)
	return canvas.image


func _whole(tiles: String, ribbon: int, columns: int) -> Image: # A picture from its left half, twice as high as it is wide.
	var icons: PackedByteArray = _assets.bytes("icons")
	var count: int = columns * columns * 2
	var half: Image = Gen3Canvas.tiles(_assets.bytes(tiles), Gen3Canvas.colors(_assets.bytes("icon_palettes")), columns, icons.decode_u16(ribbon * 4) * count, count, icons.decode_u16(ribbon * 4 + 2))
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(columns, columns) * CELL)
	canvas.draw(half, Vector2i.ZERO)
	canvas.draw(Gen3Canvas.flipped(half), Vector2i(columns * 8, 0))
	return canvas.image


func _large(ribbon: int, side: int) -> Image: # Emerald keeps the big ones whole.
	if engine == &"ruby":
		return Gen3Canvas.scaled(_whole("big_tiles", ribbon, 2), Vector2i(side, side))
	var icons: PackedByteArray = _assets.bytes("icons")
	return Gen3Canvas.scaled(Gen3Canvas.tiles(_assets.bytes("big_tiles"), Gen3Canvas.colors(_assets.bytes("icon_palettes")), 4, icons.decode_u16(ribbon * 4) * 16, 16, icons.decode_u16(ribbon * 4 + 2)), Vector2i(side, side))
