class_name Gen5WordsFound
extends RefCounted
## What the letters typed so far find, on a sheet that comes up from the bottom of the upper screen.

enum Member { TILES = 18, MAP = 31 }

const LAYER: int = 0
const AREA := Rect2i(1, 1, 30, 22)
const MOST: int = 22
const COLUMNS: Array[int] = [8, 128]
const LINE: int = 16
const MARGIN: int = 8
const LEAST: int = 48 ## Dots that show.
const SLIDE: int = 8 ## Vertical blanks.

var _data: GameData
var _layer: Gen4Layer
var _window: Gen4Window
var _from: int = 0
var _to: int = 0
var _high: int = 0


func _init(data: GameData, surface: Gen4Surface) -> void:
	_data = data
	_layer = surface.layer(LAYER)
	_layer.resize(32, 64)
	_layer.load_tiles(data.gen4_files(), Gen5Sentence.ARCHIVE, Member.TILES)
	_layer.load_map(data.gen4_files(), Gen5Sentence.ARCHIVE, Member.MAP)
	_window = surface.window(LAYER, AREA, 0)
	_window.colours(1, 2, 15)
	_rise(0)


func show_words(words: PackedInt32Array) -> void: ## [method slide] brings them, or takes them away if there are none.
	_from = _high
	_to = 0
	if words.is_empty():
		return
	_window.fill(15)
	var many: int = mini(words.size(), MOST)
	for index: int in many:
		_window.write(Gen5Font.of(_data), Gen5Words.word(_data, words[index]), COLUMNS[index % 2], index / 2 * LINE)
	_to = clampi((many + 1) / 2 * LINE + MARGIN, LEAST, Gen4Surface.SIZE.y)


func slide(tick: int) -> void: ## In [constant SLIDE].
	_rise(_from + (_to - _from) * tick / SLIDE)


func _rise(high: int) -> void:
	_high = high
	var top: int = Gen4Surface.SIZE.y - high
	_layer.visible = high > 0
	_layer.scroll.y = -top
	_window.visible = high > 0
	_window.position.y = AREA.position.y * Nds2d.TILE + top
