class_name Gen4HeartGoldPokedexBoard
extends RefCounted

## The upper screen of Johto's search: a ball that opens on what is found, and two lines of text under it
## (`ov18_021E7048`, `ov18_021EEED0`).

enum Member { MESSAGE_MAP = 60, LINES_MAP = 59, TILES = 58, BALL_COLOURS = 32 }
enum Line { SEARCH = 12, PLEASE = 13, RESULTS = 14, COUNT = 15, NOTHING = 23, AGAIN = 24, SEARCHING = 25 }
enum Shape { SHUT = 0, OPEN = 1, BAR = 2, EMPTY = 3 }
const BALL: Array[int] = [23, 24, 25]
const BALL_AT := Vector2i(128, 80)
const MESSAGE: Array[int] = [1, 2, 19, 28, 5, 2]
const MESSAGE_ABOUT: int = 112
const MESSAGE_ROWS := Vector2i(6, 22)

var ball: Gen4Sprite
var bar: Gen4Sprite
var _art: Gen4HeartGoldPokedexArt
var _message: Gen4Window


func _init(art: Gen4HeartGoldPokedexArt) -> void:
	_art = art
	art.background(3, Member.TILES, Member.LINES_MAP, 3)
	art.background(1, Member.TILES, Member.MESSAGE_MAP, 1)
	_message = art.window(MESSAGE)
	ball = art.sprite(BALL, Member.BALL_COLOURS, Shape.SHUT, BALL_AT, 20, 3)
	bar = art.sprite(BALL, Member.BALL_COLOURS, Shape.BAR, BALL_AT, 10, 3)
	bar.visible = false
	ball.speed = 1.0
	bar.speed = 1.0


func tell(second: int, first: int = Line.SEARCH) -> void:
	_write(_art.say(first), _art.say(second))


func tell_found(count: int) -> void:
	_write(_art.say(Line.RESULTS), Gen4Text.filled(_art.say(Line.COUNT), {0: "%03d" % count}))


func _write(first: String, second: String) -> void:
	var font: Gen4Font = Gen4Font.of(_art.data)
	_message.fill(0)
	_message.write(font, first, MESSAGE_ABOUT - font.text_width(first) / 2, MESSAGE_ROWS.x)
	_message.write(font, second, MESSAGE_ABOUT - font.text_width(second) / 2, MESSAGE_ROWS.y)
