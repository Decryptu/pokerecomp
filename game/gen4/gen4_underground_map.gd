class_name Gen4UndergroundMap
extends RefCounted
## The upper screen of Sinnoh's Underground (`underground/top_screen.c`): the tunnels, the player and what the radar
## heard of the walls, over a box that tells what goes on down there, line after line.

enum State { SETTING, SHOWN, ENDING, OVER }
enum Look { PLAYER = 1, BASE = 3, SPHERE = 9, TRAP = 11, SPOT = 12 } ## Sequences of the marks.

const ARCHIVE: StringName = &"underg_radar"
const PICTURE_LAYER: int = 0
const WORDS_LAYER: int = 3
const COLOUR_ROWS: int = 2
const FIRST := Vector2i(60, 9) ## Pixels, where the tunnels begin, how many they take, and for how many squares.
const EXTENT := Vector2i(138, 128)
const SQUARES := Vector2i(448, 416)
const LINE_AT := Vector2i(0, Gen4Font.HEIGHT)
const SCROLL: int = 2 ## Pixels a frame, for so many frames.
const SCROLLS: int = 8
const STAYS: int = 60 ## Frames that the player's mark outlives its way into a Secret Base.
const SETS_IN: int = 5

var state: State = State.SETTING
var _surface: Gen4Surface
var _font: Gen4Font
var _window: Gen4Window
var _printer: Gen4Printer
var _lines: PackedStringArray = []
var _scrolled: int = 0
var _wait: int = SETS_IN
var _stays: int = 0
var _player: Gen4Sprite
var _base: Gen4Sprite
var _marks: Array[Gen4Sprite] = []
var _silence := Gen4Pad.new()


func _init(page: Gen4Page) -> void:
	_surface = page.bottom
	_font = Gen4Font.of(page.data, Gen4Font.MESSAGE)
	_surface.clear()
	_surface.colours.load(page.files, ARCHIVE, 0, 0, COLOUR_ROWS)
	_surface.colours.set_colour(0, Color.BLACK)
	_surface.sprite_colours.load(page.files, ARCHIVE, 3)
	_surface.layer(PICTURE_LAYER).load_tiles(page.files, ARCHIVE, 1)
	_surface.layer(PICTURE_LAYER).load_map(page.files, ARCHIVE, 2)
	_surface.set_priority(PICTURE_LAYER, 1)
	_surface.set_priority(WORDS_LAYER, 0)
	_window = page.text_window(_surface, WORDS_LAYER, Gen4Talk.BOX)
	_window.palette.put(Gen4Underground.dress(page.files)[0])
	_window.fill(0)
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, 4, 5, 6)
	_player = _mark(cells, Look.PLAYER)
	_base = _mark(cells, Look.BASE)
	for index: int in Gen4UndergroundScan.SHOWN:
		_marks.append(_mark(cells, Look.SPOT))


func _mark(cells: Gen4Cells, look: Look) -> Gen4Sprite:
	var out: Gen4Sprite = _surface.sprite(cells, look, Vector2i.ZERO)
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


static func pixel(square: Vector2i) -> Vector2i: ## Of a square of the tunnels.
	return FIRST + (square - Gen4Underground.CORNER) * EXTENT / SQUARES


func tell(text: String) -> void: ## `MessageQueue_TryEnqueue`: each line comes up on its own.
	_lines.append_array(text.replace("\r", "\n").split("\n"))


func end() -> void: ## `UndergroundTopScreen_EndTask`: once the line being printed is there.
	state = State.ENDING


func step(tunnels: Gen4FieldPuzzleUnderground) -> void:
	match state:
		State.SETTING:
			_wait -= 1
			if _wait <= 0:
				state = State.SHOWN
		State.SHOWN:
			_show_player(tunnels.square())
			_show_marks(tunnels)
			_step_words()
		State.ENDING:
			if _printer == null or _printer.done:
				for mark: Gen4Sprite in _marks + [_player, _base]:
					mark.visible = false
				_window.fill(0)
				state = State.OVER
			else:
				_printer.step(_silence)


func _show_marks(tunnels: Gen4FieldPuzzleUnderground) -> void: ## `UndergroundMap_FetchRadarAndBaseInfo`
	var marks: Array[Vector2i] = tunnels.marks()
	var look: Look = Gen4UndergroundScan.LOOKS[tunnels.scan.kind] if tunnels.scan != null else Look.SPOT
	for index: int in _marks.size():
		_marks[index].play(look)
		_place(_marks[index], marks[index] if index < marks.size() else Gen4UndergroundSpots.NOWHERE)
	_place(_base, tunnels.base.base.entrance())


func _show_player(square: Vector2i) -> void:
	if Gen4Underground.in_tunnels(square.x, square.y):
		_stays = STAYS
		_place(_player, square)
	elif _stays > 0:
		_stays -= 1
		_player.visible = _stays > 0


func _place(mark: Gen4Sprite, square: Vector2i) -> void:
	var there: bool = Gen4Underground.in_tunnels(square.x, square.y)
	if there:
		mark.position = pixel(square)
	mark.visible = there


func _step_words() -> void: ## `UndergroundTopScreen_HandleMessageQueue`
	if _printer != null and not _printer.done:
		_printer.step(_silence)
	elif not _lines.is_empty():
		if _printer != null and _scrolled < SCROLLS:
			_scrolled += 1
			_window.paper = 0
			_window.scroll(SCROLL)
			_window.paper = Gen4Font.PAPER
			return
		_scrolled = 0
		_printer = Gen4Printer.new(_window, _font, _lines[0], LINE_AT)
		_lines.remove_at(0)
