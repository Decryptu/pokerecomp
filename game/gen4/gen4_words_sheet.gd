class_name Gen4WordsSheet
extends RefCounted
## A background of the easy chat with words in its own tiles, darker while something else is chosen from.

const ROWS: int = 14
const PAPER: int = 15
const SHADE: int = 10 ## Sixteenths, while something else is chosen from.
const CLEAR: int = 16

var ink_row: int = 11 ## The words' colours.
var _layer: Gen4Layer
var _colours := Gen4Palette.new()
var _unshaded: PackedByteArray


func _open(layer: Gen4Layer, files: Gen4Files, archive: StringName, colours: int) -> void:
	_colours.load(files, archive, colours, 0, ROWS)
	_unshaded = _colours.bytes.duplicate()
	_layer = layer
	_layer.palette = _colours


func _window(size: Vector2i) -> Gen4Window:
	var out := Gen4Window.new(size)
	out.fill(PAPER)
	return out


## Into the background's own tiles, which scroll with it.
func _put(window: Gen4Window, to: Vector2i, first: int = _layer.tiles.size() / Nds2d.TILE_PIXELS) -> void:
	_layer.put_tiles(Nds2d.image_to_tiles(window.pixels), first)
	_layer.fill(Rect2i(to, window.tiles), first | ink_row << 12, window.tiles.x)
	window.free()


# What changes, by ticks of a sixtieth of a second.


func shade(sixteenths: int) -> void: ## `G2_SetBlendBrightness`
	_layer.mix(CLEAR, 0)
	_colours.dim(0, ROWS * Gen4Palette.ROW, sixteenths, _unshaded)
	_colours.flush()


func light_up(tick: int) -> void: ## In 16.
	shade(SHADE - SHADE * tick / 16)


func darken(tick: int) -> void:
	shade((SHADE * tick + 15) / 16)


func fade_out(tick: int) -> void: ## In 12, like [method fade_in].
	_blend(Gen4WordsList.FULL - tick * 10)


func fade_in(tick: int) -> void:
	_blend(tick * 10)


func _blend(eighths: int) -> void:
	_layer.visible = eighths > Gen4WordsList.GONE
	_layer.mix(eighths >> 3, CLEAR - (eighths >> 3))
