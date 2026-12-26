class_name Gen4SlotsView
extends RefCounted

## The slot machine itself, on the upper screen: its reels, its two counters, the symbols of a jackpot that
## fall out of it onto the lower screen, and the message box over it.

const ARCHIVE: StringName = &"slot"
const BANKS: Dictionary[StringName, int] = {&"diamond": 489, &"platinum": 544}
const MESSAGE_LAYER: int = 0
const MACHINE_LAYER: int = 1
const GLASS_LAYER: int = 2
const PAPER_LAYER: int = 3
const SKY_LAYER: int = 3
const GLASS_MIX := Vector2i(8, 9) ## Sixteenths of its own and of the symbols' colours.
const GLASS_ROW: int = 7
const PAPER_ROW: int = 13
const COLOUR_ROWS: int = 13
const REEL_X: Array[int] = [68, 128, 188]
const REEL_Y: int = 16
const SHOWN: int = 5 ## Symbols of a reel that go round.
const COUNTERS: Array[int] = [108, 180] ## Where the coins held and the coins won end.
const COUNTER_Y: int = 180
const DIGITS: int = 5
const BUTTONS: Array[Rect2i] = [Rect2i(7, 17, 3, 2), Rect2i(15, 17, 3, 2), Rect2i(22, 17, 3, 2)]
const BUTTON_ROWS: Array[int] = [5, 6] ## Up and pressed.
const MESSAGE := Rect2i(2, 19, 26, 4)
const PRIZES: Array[int] = [14, 17] ## Of the two jackpots.
const PRIZE_PACE: int = 4
const PRIZE_END: int = 240
const PRIZE_REST: int = 30
const PRIZE_BLINKS: int = 3
const PRIZE_DARK: int = 12

var reels: Gen4SlotsReels
var _page: Gen4Page
var _symbols: Array[Gen4Sprite] = []
var _counters: Array[Gen4Sprite] = []
var _window: Gen4Window
var _prize: Array[Gen4Sprite] = [] ## Three on the upper screen, then the same on the lower.
var _prize_step: int = 0
var _prize_y: Array[int] = []


func _init(page: Gen4Page, turned: Gen4SlotsReels) -> void:
	_page = page
	reels = turned
	var top: Gen4Surface = page.top
	for screen: Gen4Surface in [top, page.bottom]:
		screen.colours.load(page.files, ARCHIVE, 3, 0, COLOUR_ROWS)
		screen.sprite_colours.load(page.files, ARCHIVE, 10, 0, 1)
	for row: Array in [[top, MACHINE_LAYER, 0, 1], [top, GLASS_LAYER, 8, 9], [page.bottom, SKY_LAYER, 2, 4]]:
		var layer: Gen4Layer = (row[0] as Gen4Surface).layer(row[1])
		layer.load_tiles(page.files, ARCHIVE, row[2])
		layer.load_map(page.files, ARCHIVE, row[3])
	_lay_glass(top)
	top.sprite_colours.load(page.files, ARCHIVE, 20, 1, 1)
	var cells: Gen4Cells = _cells(11)
	for index: int in Gen4SlotsReels.REELS * SHOWN:
		_symbols.append(top.sprite(cells, 0, Vector2i(REEL_X[index / SHOWN], 0), 3, 2))
	cells = _cells(21)
	for right: int in COUNTERS:
		for place: int in DIGITS:
			var digit: Gen4Sprite = top.sprite(cells, 0, Vector2i(right - 8 * place, COUNTER_Y), 1, 1)
			digit.row = 1
			_counters.append(digit)


func _lay_glass(top: Gen4Surface) -> void: ## It mixes with the symbols alone. What it would add to the paper between them is taken off a second one behind.
	top.layer(GLASS_LAYER).add_up(GLASS_MIX.x, GLASS_MIX.y)
	var behind: Gen4Layer = top.layer(PAPER_LAYER)
	behind.load_tiles(_page.files, ARCHIVE, 8)
	behind.load_map(_page.files, ARCHIVE, 9)
	behind.repaint(Rect2i(0, 0, 32, 24), PAPER_ROW)
	var colours: PackedByteArray = Nds2d.palette(_page.files.unpacked(ARCHIVE, 3)).slice(GLASS_ROW * Gen4Palette.ROW * 4, (GLASS_ROW + 1) * Gen4Palette.ROW * 4)
	for index: int in colours.size():
		if index % 4 != 3:
			colours[index] = roundi(colours[index] * float(16 - GLASS_MIX.x) / GLASS_MIX.y)
	top.colours.put(colours, PAPER_ROW * Gen4Palette.ROW)


func _cells(first: int) -> Gen4Cells:
	return Gen4Cells.open(_page.files, ARCHIVE, first, first + 1, first + 2)


func step(held: int, due: int) -> void: ## With the coins to show on the two counters.
	for index: int in _symbols.size():
		var reel: int = index / SHOWN
		var down: int = (reels.at[reel] + index % SHOWN * Gen4SlotsReels.TILE) % (SHOWN * Gen4SlotsReels.TILE)
		_symbols[index].position.y = REEL_Y + (down * Gen4SlotsReels.ONE + reels.shake[reel]) / Gen4SlotsReels.ONE
		_symbols[index].play(reels.symbol_at(reel, down / Gen4SlotsReels.TILE))
	_count(0, held, 1)
	_count(DIGITS, due, 0)
	if not _prize.is_empty():
		_step_prize()


func _count(first: int, value: int, least: int) -> void: ## With at least so many digits.
	var digits: String = str(value) if value > 0 or least > 0 else ""
	for place: int in DIGITS:
		_counters[first + place].visible = place < digits.length()
		if place < digits.length():
			_counters[first + place].play(int(digits[-1 - place]))


func press(reel: int, down: bool) -> void:
	_page.top.layer(MACHINE_LAYER).repaint(BUTTONS[reel], BUTTON_ROWS[int(down)])


func say(entry: int, frame: int) -> void:
	_window = _page.text_window(_page.top, MESSAGE_LAYER, MESSAGE)
	_window.palette.put(Gen4Font.battle_colours(_page.data))
	_window.frame(_page.data, Gen4Window.Frame.MESSAGE, frame)
	_window.fill(Gen4Font.PAPER)
	_window.write(Gen4Font.of(_page.data, Gen4Font.MESSAGE), _page.data.gen4_text(BANKS[Gen4Layout.family(_page.data.id)])[entry])


func hush() -> void:
	_window.queue_free()
	_window = null


# --- A jackpot -------------------------------------------------------------------------------------------------

func drop_prize(symbol: int, line: int) -> void: ## `ov101_021D7B08`
	drop_nothing()
	var cells: Gen4Cells = _cells(PRIZES[symbol])
	_prize_y.clear()
	for reel: int in Gen4SlotsReels.REELS:
		_prize_y.append(REEL_Y + int(Gen4SlotsReels.LINES[line][reel]) * Gen4SlotsReels.TILE)
	for screen: Gen4Surface in [_page.top, _page.bottom]:
		for reel: int in Gen4SlotsReels.REELS:
			var sprite: Gen4Sprite = screen.sprite(cells, 0, Vector2i(REEL_X[reel], Gen4Surface.SIZE.y * 2), 1, 0)
			_prize.append(sprite)
	_prize_step = 0


func drop_nothing() -> void:
	for sprite: Gen4Sprite in _prize:
		sprite.queue_free()
	_prize.clear()


func _step_prize() -> void:
	if _prize_step > 1:
		var falls: bool = false
		for reel: int in _prize_y.size():
			_prize_y[reel] = mini(_prize_y[reel] + PRIZE_PACE, PRIZE_END)
			falls = falls or _prize_y[reel] < PRIZE_END
		if falls:
			_prize_step = 1
	_prize_step += 1
	for index: int in _prize.size():
		var y: int = _prize_y[index % Gen4SlotsReels.REELS] if _prize_step > 1 else Gen4Surface.SIZE.y * 2
		_prize[index].position.y = y - index / Gen4SlotsReels.REELS * Gen4Surface.SIZE.y
	var rested: int = _prize_step - 3 - PRIZE_REST
	var blinks: bool = rested > 0 and rested <= PRIZE_REST * PRIZE_BLINKS
	for sprite: Gen4Sprite in _prize:
		sprite.visible = not blinks or rested % PRIZE_REST >= PRIZE_DARK or rested % PRIZE_REST == 0
	if rested > PRIZE_REST * (PRIZE_BLINKS + 1):
		drop_nothing()
