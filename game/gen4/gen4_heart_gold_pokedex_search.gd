class_name Gen4HeartGoldPokedexSearch
extends Gen4HeartGoldPokedexQuery

## The first page of Johto's search and the search itself (`PokedexApp_MainSeq_22` to `_25`): with what was
## asked gone up to the other screen, the species found come up from under this one.
## [member asked] is `&"choose"` for the page of [member chosen_item], `&"results"` or `&"grid"`.

enum Item { ORDER, NAME, TYPE, HEIGHT, WEIGHT, AREA, BODY, RESET, START, CANCEL }
enum Phase { ASKING, SEARCHING, OPENING, SHUTTING, TELLING, RISING }
const BOXES: Array[Rect2i] = [
	Rect2i(128, 8, 88, 16), Rect2i(56, 32, 72, 16), Rect2i(56, 56, 122, 16), Rect2i(56, 80, 128, 16), Rect2i(56, 104, 184, 16), Rect2i(56, 128, 56, 16), Rect2i(208, 56, 32, 32),
	Rect2i(4, 164, 72, 24), Rect2i(92, 164, 72, 24), Rect2i(180, 164, 72, 24),
]
const NEIGHBOURS: Array[Array] = [[0, 1, 0, 0], [0, 2, 1, 6], [1, 3, 2, 6], [2, 4, 3, 6], [3, 5, 4, 4], [4, 136, 5, 5], [0, 4, 129, 6], [5, 7, 7, 8], [5, 8, 7, 9], [5, 9, 8, 9]]
const STANDS: Array[Vector2i] = [
	Vector2i(172, 16), Vector2i(92, 40), Vector2i(116, 64), Vector2i(112, 88), Vector2i(136, 112), Vector2i(84, 136), Vector2i(224, 72), Vector2i(40, 176), Vector2i(128, 176), Vector2i(216, 176),
]
const SHAPES: Array[int] = [39, 35, 36, 59, 60, 38, 34, 35, 35, 35]
const LIT_PARTS: Array[Rect2i] = [Rect2i(16, 1, 11, 2), Rect2i(7, 4, 9, 2), Rect2i(7, 7, 16, 2), Rect2i(7, 10, 14, 2), Rect2i(7, 13, 20, 2), Rect2i(7, 16, 7, 2), Rect2i(26, 7, 4, 4)]
const WORDS: Array[int] = [35, 36, 37]
const OPENED: int = 32 ## Steps the ball stands open before what was found comes.
const TOLD: int = 60 ## Steps that nothing was found is said for, unless pressed away.
const WAY: int = 24 ## Lines of tiles everything goes up, one a step.

var chosen_item: int = 0
var criteria: Gen4HeartGoldPokedexCriteria
var _page: Gen4HeartGoldPokedexPage
var _phase: Phase = Phase.ASKING
var _steps: int = 0
var _found: Gen4HeartGoldPokedexCriteria ## The same on the upper screen, on its way.


func _init(page: Gen4HeartGoldPokedexPage, at: int = 0) -> void:
	super(page)
	_page = page
	cursor = Gen4HeartGoldPokedexCursor.new(BOXES, NEIGHBOURS)
	cursor.at = at


func open() -> void:
	set_up(Gen4HeartGoldPokedexBoard.Line.PLEASE, Strip.FORM, WORDS)
	criteria = Gen4HeartGoldPokedexCriteria.new(bottom, order)
	_point()


func _point() -> void:
	point(SHAPES[cursor.at], STANDS[cursor.at])


func step(pad: Gen4Pad) -> void:
	step_strip()
	match _phase:
		Phase.ASKING: _ask(pad)
		Phase.RISING: _rise()
		_: _run(pad)


func _ask(pad: Gen4Pad) -> void:
	var item: int = Item.START if pad.hit(PokeButton.START) else cursor.step(pad)
	if cursor.moved:
		_sound.call(&"SEQ_SE_GS_ZKN03")
	_point()
	if item in [Item.CANCEL, Gen4HeartGoldPokedexCursor.CANCELLED]:
		_sound.call(&"SEQ_SE_GS_GEARCANCEL")
		light_part(2, func() -> void: asked = &"grid")
	elif item != Gen4HeartGoldPokedexCursor.NOTHING:
		_sound.call(&"SEQ_SE_GS_ZKN04")
		match item:
			Item.RESET: light_part(0, _reset)
			Item.START: light_part(1, _start)
			_: _choose(item)


func _choose(item: int) -> void:
	chosen_item = item
	light(2, LIT_PARTS[item], FORM_ROWS, func() -> void: asked = &"choose")


func _reset() -> void:
	order.wanted = Gen4HeartGoldPokedexOrder.ANYTHING.duplicate()
	criteria.write()


func _start() -> void:
	pointer.visible = false
	board.tell(Gen4HeartGoldPokedexBoard.Line.SEARCHING)
	slide_strip(true)
	board.bar.visible = true
	board.bar.play(Gen4HeartGoldPokedexBoard.Shape.BAR, true)
	_sound.call(&"SEQ_SE_DP_Z_SEARCH")
	_go_on(Phase.SEARCHING)


func _go_on(to: Phase) -> void:
	_phase = to
	_steps = 0


func _run(pad: Gen4Pad) -> void: ## `PokedexApp_MainSeq_23`
	_steps += 1
	match _phase:
		Phase.SEARCHING when board.bar.finished():
			board.bar.visible = false
			var found: bool = order.search()
			board.ball.play(Gen4HeartGoldPokedexBoard.Shape.OPEN if found else Gen4HeartGoldPokedexBoard.Shape.EMPTY, true)
			_go_on(Phase.OPENING if found else Phase.SHUTTING)
		Phase.OPENING when _steps == OPENED:
			_start_rising()
		Phase.SHUTTING when board.ball.finished():
			board.tell(Gen4HeartGoldPokedexBoard.Line.AGAIN, Gen4HeartGoldPokedexBoard.Line.NOTHING)
			_sound.call(&"SEQ_SE_DP_CUSTOM06")
			_go_on(Phase.TELLING)
		Phase.TELLING when _steps == TOLD or pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
			board.tell(Gen4HeartGoldPokedexBoard.Line.PLEASE)
			slide_strip(false)
			pointer.visible = true
			_go_on(Phase.ASKING)


func _start_rising() -> void:
	board.tell_found(order.seen)
	_found = Gen4HeartGoldPokedexCriteria.new(top, order)
	_page.grid.open(false)
	criteria = Gen4HeartGoldPokedexCriteria.new(bottom, order, 1, 0)
	_sound.call(&"SEQ_SE_GS_ZUKAN06")
	_go_on(Phase.RISING)
	_rise()


func _rise() -> void:
	_steps += 1
	var left: int = (WAY - _steps) * Nds2d.TILE
	_found.stand(left)
	criteria.stand(left - WAY * Nds2d.TILE)
	_page.grid.stand(left)
	if left == 0:
		asked = &"results"
