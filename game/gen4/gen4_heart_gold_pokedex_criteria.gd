class_name Gen4HeartGoldPokedexCriteria
extends RefCounted

## What Johto's search asks for, as its first page and the screen over its results show it
## (`ov18_021EF528`): the same on either screen, and all of it can stand lower.

const TILES: int = 58
const MAP: int = 57
const CAPTIONS: Array[Array] = [[4, 1, 9], [1, 4, 5], [1, 7, 5], [1, 10, 5], [1, 13, 5], [1, 16, 5], [25, 4, 6]] ## Corner and width in tiles.
const FIRST_CAPTION: int = 26
const VALUES: Array[Array] = [[16, 1, 11], [7, 4, 9], [7, 7, 8], [15, 7, 8], [7, 10, 6], [15, 10, 6], [7, 13, 9], [18, 13, 9], [7, 16, 7]] ## By [enum Gen4HeartGoldPokedexOrder.Asked].
const TYPE_ABOUT: int = 29
const ROW: int = 2
const TYPE_NAMES: Array[int] = [58, 50, 60, 56, 54, 48, 63, 53, 59, 61, 62, 51, 55, 49, 52, 57, 47, 64]
const BODIES: Array[int] = [72, 73, 74] ## Their silhouettes.
const BODY_COLOURS: int = 75
const BODY_AT := Vector2i(224, 72)
const NO_LETTER: int = 113
const TENTHS_OF_POUND: int = 220462
const INCH: int = 254
const TALLEST: Vector2i = Vector2i(999, 1188) ## So many tenths of a metre stand for a height without end, and the inches it is said to be.
const HEAVIEST: Vector2i = Vector2i(9999, 99990)
enum Line { ORDERS = 41, AREAS = 65, LETTERS = 69, WEIGHT = 38, HEIGHT = 175 }

var body: Gen4Sprite
var _art: Gen4HeartGoldPokedexArt
var _order: Gen4HeartGoldPokedexOrder
var _number: int
var _windows: Array[Gen4Window] = []
var _values: Array[Gen4Window] = []


func _init(art: Gen4HeartGoldPokedexArt, order: Gen4HeartGoldPokedexOrder, number: int = 2, priority: int = 2) -> void:
	_art = art
	_order = order
	_number = number
	art.surface.layer(number).resize(32, 64)
	art.background(number, TILES, MAP, priority)
	for index: int in CAPTIONS.size():
		var at: Array = CAPTIONS[index]
		_windows.append(art.print_in([number, at[0], at[1], at[2], 2, ROW], art.say(FIRST_CAPTION + index), int(at[2]) * Nds2d.TILE / 2))
	for at: Array in VALUES:
		_values.append(art.window([number, at[0], at[1], at[2], 2, ROW]))
	body = art.sprite(BODIES, BODY_COLOURS, 0, BODY_AT, 20, priority)
	write()


func write() -> void:
	for asked: int in VALUES.size():
		var about: int = TYPE_ABOUT if asked in [Gen4HeartGoldPokedexOrder.Asked.TYPE_1, Gen4HeartGoldPokedexOrder.Asked.TYPE_2] else int(VALUES[asked][2]) * Nds2d.TILE / 2
		put(_art, _values[asked], value(_art, _order, asked), about)
	show_body(body, _order.wanted[Gen4HeartGoldPokedexOrder.Asked.BODY])


static func put(art: Gen4HeartGoldPokedexArt, window: Gen4Window, text: String, about: int) -> void:
	window.fill(0)
	window.write(art.font(), text, about - art.font().text_width(text) / 2)


static func show_body(sprite: Gen4Sprite, which: int) -> void:
	sprite.visible = which != Gen4HeartGoldPokedexOrder.ANYTHING[Gen4HeartGoldPokedexOrder.Asked.BODY]
	if sprite.visible:
		sprite.play(which)


func stand(down: int) -> void: ## [param down] pixels under its place.
	_art.surface.layer(_number).scroll.y = -down
	for index: int in _windows.size():
		_windows[index].position.y = int(CAPTIONS[index][1]) * Nds2d.TILE + down
	for index: int in _values.size():
		_values[index].position.y = int(VALUES[index][1]) * Nds2d.TILE + down
	body.position.y = BODY_AT.y + down


# What is asked, in words.


static func value(art: Gen4HeartGoldPokedexArt, order: Gen4HeartGoldPokedexOrder, asked: int) -> String:
	var wanted: int = order.wanted[asked]
	match asked:
		Gen4HeartGoldPokedexOrder.Asked.ORDER: return art.say(Line.ORDERS + wanted)
		Gen4HeartGoldPokedexOrder.Asked.LETTER: return letter(art, wanted)
		Gen4HeartGoldPokedexOrder.Asked.AREA: return art.say(Line.AREAS + wanted)
		Gen4HeartGoldPokedexOrder.Asked.TYPE_1, Gen4HeartGoldPokedexOrder.Asked.TYPE_2: return art.say(TYPE_NAMES[wanted])
	var step: Vector2i = Gen4HeartGoldPokedexOrder.steps(art.files)[wanted]
	return height(art, step.x) if asked in [Gen4HeartGoldPokedexOrder.Asked.SHORTEST, Gen4HeartGoldPokedexOrder.Asked.TALLEST] else weight(art, step.y)


static func letter(art: Gen4HeartGoldPokedexArt, which: int) -> String:
	return art.say(NO_LETTER if which == Gen4HeartGoldPokedexOrder.ANYTHING[Gen4HeartGoldPokedexOrder.Asked.LETTER] else Line.LETTERS + which)


static func inches(tenths: int) -> int: ## `ov18_021EFD00`
	return TALLEST.y if tenths == TALLEST.x else (tenths * 10000 / INCH + 5) / 10


static func tenths_of_pounds(weight_of: int) -> int: ## `ov18_021EFDB4`
	return HEAVIEST.y if weight_of == HEAVIEST.x else (weight_of * TENTHS_OF_POUND + 50000) / 100000


static func height(art: Gen4HeartGoldPokedexArt, tenths: int) -> String:
	var whole: int = inches(tenths)
	return Gen4Text.filled(art.say(Line.HEIGHT), {0: whole / 12, 1: "%02d" % (whole % 12)})


static func weight(art: Gen4HeartGoldPokedexArt, tenths: int) -> String:
	var whole: int = tenths_of_pounds(tenths)
	return Gen4Text.filled(art.say(Line.WEIGHT), {0: whole / 10, 1: whole % 10})
