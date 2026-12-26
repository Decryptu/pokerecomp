class_name Gen4LibraryTv
extends Gen4Page

## What Canalave's library sees of the explosion on its television, Platinum only (`library_tv.c`): a picture behind the
## lines of the programme before the game, for as long as that one can be read.

const ARCHIVE: StringName = &"library_tv"
const TILES: int = 2
const COLOURS: int = 3
const MAP: int = 4

var _left: int = -1 ## Steps, none before the screen is lit.
var _scroll: int = 0


func _init(game_data: GameData) -> void:
	super(game_data)
	top.brightness = DARK
	bottom.brightness = DARK
	for row: Array in [[0, 1, 4], [1, 2, 5]]:
		top.layer(row[0]).load_tiles(files, Gen4IntroTv.ARCHIVE, row[1])
		top.layer(row[0]).load_map(files, Gen4IntroTv.ARCHIVE, row[2])
	top.layer(3).load_tiles(files, ARCHIVE, TILES)
	top.layer(3).load_map(files, ARCHIVE, MAP)
	top.layer(1).modulate.a = Gen4IntroTv.LINES_SEEN
	top.colours.load(files, ARCHIVE, COLOURS)
	top.colours.put(Gen4Font.text_colours(data), Gen4Palette.ROW)
	top.colours.set_colour(0, Color.BLACK)
	bottom.colours.set_colour(0, Color.BLACK)
	fade(DARK, 0, 6, 1, func() -> void: _left = Gen4IntroTv.READING)


func advance(pad: Gen4Pad) -> void:
	_scroll += Gen4IntroTv.LINES_PACE
	top.layer(1).scroll.y = _scroll >> 4
	super(pad)


func step(_pad: Gen4Pad) -> void:
	if _left > 0:
		_left -= 1
	elif _left == 0 and not fading():
		leave()
