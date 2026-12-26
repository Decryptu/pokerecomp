class_name Gen4BerryTagPage
extends Gen4Page

## The tag of a Berry out of the bag (`applications/berry_tag.c`), without a sound. Up and down turn to the next kind
## the player has, and the place that the bag remembers goes along.

enum Member { MAP, TITLE_MAP, TILES, COLOURS, FIRST_PICTURE = 6, FIRST_COLOURS = 70 }
enum Entry { TITLE, SPICY, SIZE_LABEL = 8, SIZE, FIRMNESS_LABEL, VERY_SOFT }
enum Turn { OUT, CHANGE, IN }
const ARCHIVE: StringName = &"ntag_gra"
const BANKS: Dictionary = {&"diamond": [351, 372, 373], &"platinum": [398, 423, 424]} ## The labels, the descriptions, and the names.
const NEW: int = 1 ## The background of what changes with the Berry.
const BACK: int = 2
const LABELS: int = 3
const PICTURE_AT := Rect2i(2, 5, 8, 8)
const PICTURE_ROW: int = 3
const TITLE_ROW: int = 2
const TEXT_ROW: int = 15
const TITLE := Rect2i(1, 0, 12, 2)
const FLAVORS: Array[Rect2i] = [Rect2i(18, 1, 7, 2), Rect2i(26, 6, 6, 2), Rect2i(23, 12, 6, 2), Rect2i(14, 12, 6, 2), Rect2i(11, 6, 6, 2)]
const SIZE_LABEL := Rect2i(2, 13, 6, 2)
const FIRMNESS_LABEL := Rect2i(2, 15, 6, 2)
const NAME := Rect2i(1, 3, 10, 2)
const SIZE := Rect2i(8, 13, 6, 2)
const FIRMNESS := Rect2i(8, 15, 15, 2)
const DESCRIPTION := Rect2i(2, 17, 28, 6)
const WHOLE: int = 16 ## Of the blending of [constant NEW] over [constant BACK].
const PACE: int = 4
const BAG_ROWS: int = 9

var state: Gen4State
var graph := Gen4BerryGraph.new()
var berry: int ## Counted from 0.
var _owned: Array = []
var _rows: int ## Of the bag's list, its blank ones and the one that closes it included.
var _faint: int = 0 ## Sixteenths that are gone of [constant NEW].
var _turn: Turn = Turn.OUT
var _texts: PackedStringArray
var _name: Gen4Window
var _size: Gen4Window
var _firmness: Gen4Window
var _description: Gen4Window
var _begun: bool = false
var _doing: Callable = _wait


func _init(game_data: GameData, game_state: Gen4State, item: int, more_rows: int = 3) -> void: ## [param more_rows] is how many the bag's list has that are no Berry.
	super(game_data)
	state = game_state
	berry = item - Gen4BagRules.FIRST_BERRY
	_owned = Gen4Bag.contents(state, Gen4Bag.Pocket.BERRIES).map(func(row: Array) -> int: return int(row[0]) - Gen4BagRules.FIRST_BERRY)
	_owned.sort()
	_rows = _owned.size() + more_rows
	_texts = data.gen4_text(_bank(0))
	_paint()
	_write_labels()
	_name = _window(NEW, NAME)
	_size = _window(NEW, SIZE)
	_firmness = _window(NEW, FIRMNESS)
	_description = _window(NEW, DESCRIPTION)
	_description.colours(1, 2, 0)
	graph.z_index = Gen4Surface.plane(0, Gen4Surface.LAYERS - 1)
	top.add_child(graph)
	_show_berry()
	fade(DARK, 0)


func _bank(which: int) -> int:
	return BANKS[Gen4Layout.family(data.id)][which]


func _paint() -> void:
	top.colours.load(files, ARCHIVE, Member.COLOURS)
	top.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
	for row: Array in [[LABELS, 1], [NEW, 2], [BACK, 3]]:
		top.set_priority(row[0], row[1])
	for row: Array in [[BACK, Member.MAP], [LABELS, Member.TITLE_MAP]]:
		top.layer(row[0]).load_tiles(files, ARCHIVE, Member.TILES)
		top.layer(row[0]).load_map(files, ARCHIVE, row[1])
	top.layer(BACK).scroll.y = 8
	top.layer(NEW).fill(PICTURE_AT, PICTURE_ROW << 12 | 1, PICTURE_AT.size.x)


func _window(layer: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = top.window(layer, area, TEXT_ROW)
	out.colours(TEXT_ROW, 2, 0)
	return out


func _write_labels() -> void:
	var font: Gen4Font = Gen4Font.of(data)
	var title: Gen4Window = top.window(LABELS, TITLE, TITLE_ROW)
	title.colours(1, 2, 4)
	title.fill(4)
	title.write_centred(font, _texts[Entry.TITLE])
	for flavor: int in FLAVORS.size():
		_window(LABELS, FLAVORS[flavor]).write_centred(font, _texts[Entry.SPICY + flavor])
	_window(LABELS, SIZE_LABEL).write(font, _texts[Entry.SIZE_LABEL])
	_window(LABELS, FIRMNESS_LABEL).write(font, _texts[Entry.FIRMNESS_LABEL])


static func inches(millimetres: int) -> PackedStringArray: ## Whole ones and tenths.
	var tenths: int = (millimetres * 1000 / 254 + 5) / 10
	return [str(tenths / 10), str(tenths % 10)]


func _show_berry() -> void:
	var font: Gen4Font = Gen4Font.of(data)
	var facts: PackedByteArray = files.member(&"nuts_data", berry)
	top.layer(NEW).load_tiles(files, ARCHIVE, Member.FIRST_PICTURE + berry, 1)
	top.colours.load(files, ARCHIVE, Member.FIRST_COLOURS + berry, PICTURE_ROW, 1)
	for window: Gen4Window in [_name, _size, _firmness, _description]:
		window.fill(0)
	Gen4Digits.mark(_name, data, Gen4Digits.Mark.NUMBER, Vector2i(0, 5))
	_name.write(font, "%02d" % (berry + 1), 16)
	_name.write(font, data.gen4_text(_bank(2))[berry], 40)
	var long: PackedStringArray = inches(facts.decode_u16(0))
	_size.write(font, Gen4Text.filled(_texts[Entry.SIZE], {0: long[0], 1: long[1]}))
	_firmness.write(font, _texts[Entry.VERY_SOFT + maxi(facts[2] - 1, 0)])
	_description.write(font, data.gen4_text(_bank(1))[berry])
	graph.grow(Array(facts.slice(6, 11)))


func step(pad: Gen4Pad) -> void: ## The graph is seen a step after it is drawn, as all that the console draws in three dimensions.
	if _begun:
		graph.step()
	_begun = true
	_doing.call(pad)


func _wait(_pad: Gen4Pad) -> void:
	if not fading():
		_doing = _browse


func _browse(pad: Gen4Pad) -> void: ## `BerryTag_HandleInput`: a held button goes on turning.
	if pad.down(PokeButton.UP) or pad.down(PokeButton.DOWN):
		_turn_to(-1 if pad.down(PokeButton.UP) else 1)
	elif pad.hit(PokeButton.B) or pad.touched:
		_doing = _close


func _close(_pad: Gen4Pad) -> void:
	if not fading():
		leave()


func _turn_to(way: int) -> void:
	var next: int = _owned.find(berry) + way
	if next < 0 or next >= _owned.size():
		return
	berry = _owned[next]
	_follow(way)
	_turn = Turn.OUT
	_doing = _blend


func _follow(way: int) -> void:
	var places: Dictionary = (state.extra.get_or_add("bag", {}) as Dictionary).get_or_add("places", {})
	var key: String = str(Gen4Bag.Pocket.BERRIES)
	places[key] = place_after(places.get(key, [0, 1]), way, _rows)


## Where the bag's list is after a step up or down it: how far it is scrolled, and which row in sight is chosen. In the
## middle of the window the list moves, and not the choice.
static func place_after(place: Array, way: int, rows: int) -> Array:
	var from: int = int(place[0])
	var at: int = int(place[1])
	var scrolls: bool = at == 3 and from != 0 if way < 0 else at == 5 and from + BAG_ROWS < rows
	return [from + way, at] if scrolls else [from, at + way]


func _blend(_pad: Gen4Pad) -> void: ## `BerryTag_WaitFade`
	match _turn:
		Turn.OUT:
			_faint += PACE
			if _faint == WHOLE:
				_turn = Turn.CHANGE
		Turn.CHANGE:
			_show_berry()
			_turn = Turn.IN
		Turn.IN:
			_faint -= PACE
			if _faint == 0:
				_doing = _browse
	top.layer(NEW).modulate.a = 1.0 - _faint / float(WHOLE)
