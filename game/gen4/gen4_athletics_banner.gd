class_name Gen4AthleticsBanner
extends RefCounted

## The strip with an event's name and dome across the top screen (`ov96_021EE5B4` and those after it).

const GRAPHICS: StringName = &"a/2/1/9"
const COLOURS: int = 11
const TILES: int = 12 ## The first event's,
const MAPS: int = 22 ## and its map.
const TEXTS: int = 309
const NAMES: int = 166
const PLACES: int = 187
const WORDS: int = 2 ## Layers.
const PICTURE: int = 3
const NAME_AREA := Rect2i(7, 8, 18, 4)
const PLACE_AREA := Rect2i(4, 13, 24, 2)

var _top: Gen4Surface


func _init(page: Gen4Page, event: int, down: int, priority: int = 0) -> void: ## [param down]: tiles it is under its place in the map.
	_top = page.top
	_top.set_priority(WORDS, priority)
	_top.set_priority(PICTURE, priority + 1)
	var colours := Gen4Palette.new()
	colours.load(page.files, GRAPHICS, COLOURS)
	colours.flush()
	_top.layer(PICTURE).palette = colours
	_top.layer(PICTURE).load_tiles(page.files, GRAPHICS, TILES + event)
	_top.layer(PICTURE).load_map(page.files, GRAPHICS, MAPS + event)
	_top.layer(PICTURE).scroll = Vector2i(0, -down * Nds2d.TILE)
	var texts: PackedStringArray = page.data.gen4_text(TEXTS)
	_write(page, NAME_AREA, down, texts[NAMES + event], Gen4Font.BUTTONS)
	_write(page, PLACE_AREA, down, texts[PLACES + event], Gen4Font.SYSTEM)


func _write(page: Gen4Page, area: Rect2i, down: int, text: String, font: int) -> void:
	var window: Gen4Window = page.text_window(_top, WORDS, Rect2i(area.position + Vector2i(0, down), area.size))
	window.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	Gen4Printer.new(window, Gen4Font.of(page.data, font), text).finish()


func grow(by: float) -> void:
	_top.stretch(WORDS, Vector2.ONE * by)
	_top.stretch(PICTURE, Vector2.ONE * by)


func show(on: bool) -> void:
	_top.layer(WORDS).visible = on
	_top.layer(PICTURE).visible = on
