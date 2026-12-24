class_name Gen3MatchCallScreen
extends Gen3PokenavPage # The PokéNav's list of trainers: Ruby's Trainer's Eyes, and Emerald's MATCH CALL with its CALL and CHECK.

const LOOKS: Dictionary = { # Frames for each row that goes or comes, the picture's first corner and its way in.
	&"ruby": {"pace": 2, "picture": Vector2i(8, 72), "away": -72},
	&"emerald": {"pace": 1, "picture": Vector2i(12, 72), "away": -80},
}
const MOST_BATTLES: int = 99999
const BALL_X: int = 232
const SHADE := Rect2i(232, 8, 8, 128) # Ruby's column of Poké Balls darkens and lights up again,
const SHADE_COLOR: int = 0x60000000
const SHADE_FRAMES: int = 9
const GLOW_STEP: int = 4 # and Emerald's Poké Balls change colour by a sine.
const PICTURE_SPEED: int = 8
const PAGE_LINES: int = 7
const SPINNER := Vector2i(8, 96)
const DOTS: String = "·<PAUSE 4>·<PAUSE 4>·<PAUSE 4>·<PAUSE 4>·<PROMPT_CLEAR>"
const CALL_TEXT := Vector2i(32, 1)
const OPTION_CURSOR := Vector2i(0, 72)

enum Mode { LIST, OPTIONS, CALL, CHECK }

var model: Gen3MatchCall
var contacts: Array[Dictionary] = []
var list: Gen3PokenavList
var mode: Mode = Mode.LIST
var choices: Array[String] = [] # `call`, `check` and `cancel`, while they are asked.
var choice: int = 0
var said: String = "" # The last thing heard on the line.
var _map: Array = []
var _lesson: Dictionary = {} # Shared with the menu while Mr. Stone waits for the first call: `called`.
var _look: Dictionary
var _pieces: Gen3MatchCallArt
var _printer: Gen3Printer
var _speaking: bool = false # The call window is the PokéNav's own; else a notice in the player's frame.
var _asked: bool = false # The Poké Ball of a battle just asked for comes once the call is over.
var _open: bool = false
var _glow: int = 0
var _shown: int = 0 # Whose place the left column names.
var _erased: int = 0 # Rows gone from the page's top.
var _slid: int = 0 # Pixels the chosen row has risen.
var _page: Dictionary = {}
var _before: Dictionary = {} # The page being written over.
var _lines: int = 0
var _picture: int = 0
var _wait: int = 0


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void: # `map`, the player's `[group, number]`.
	super(data, events, options)
	titles.assign(["trainers"])
	help = "contacts"
	_map = options.get("map", [])
	_lesson = options.get("lesson", {})
	_look = LOOKS[engine]
	_pieces = Gen3MatchCallArt.new(data, box)
	model = Gen3MatchCall.new(data, events)
	contacts = model.contacts()
	list = Gen3PokenavList.new(engine, contacts.size())
	_picture = _look["away"]
	enter([call_once(func() -> void: _open = true)])


func idle() -> void:
	match mode:
		Mode.LIST: _on_list()
		Mode.OPTIONS: _on_options()
		Mode.CALL: _hang_up()
		Mode.CHECK: _on_check()


func chosen() -> Dictionary:
	return contacts[list.selected()] if list.selected() < contacts.size() else {}


func _on_list() -> void:
	var moved: Gen3PokenavList.Moved = list.step(_repeated)
	if moved != Gen3PokenavList.Moved.NO:
		play("select")
		run([_settled])
	elif PokeButton.A in _pressed and not contacts.is_empty():
		play("select")
		if engine == &"ruby":
			_open_check()
		else:
			_ask()
	elif PokeButton.B in _pressed:
		if not bool(_lesson.get("called", true)):
			play("failure")
			return
		_open = false
		leave()


func _settled() -> bool:
	if list.scroll == 0:
		_shown = list.selected()
	return list.scroll == 0


func _ask() -> void:
	mode = Mode.OPTIONS
	help = "choices"
	choice = 0
	choices.assign(["call", "cancel"] if model.check(chosen()).is_empty() else ["call", "check", "cancel"])


func _back_to_list() -> void:
	mode = Mode.LIST
	help = "contacts"
	choices.clear()


func _on_options() -> void:
	if PokeButton.UP in _pressed and choice > 0:
		play("select")
		choice -= 1
	elif PokeButton.DOWN in _pressed and choice < choices.size() - 1:
		play("select")
		choice += 1
	elif PokeButton.B in _pressed or (PokeButton.A in _pressed and choices[choice] == "cancel"):
		play("select")
		_back_to_list()
	elif PokeButton.A in _pressed and choices[choice] == "check":
		play("select")
		_open_check()
	elif PokeButton.A in _pressed:
		_call()


func _call() -> void:
	mode = Mode.CALL
	if not _lesson.is_empty():
		_lesson["called"] = true
	_asked = false
	_speaking = not model.close_by(chosen(), _map)
	var palette: PackedInt32Array = Gen3Canvas.colors(_data.gen3_assets(&"match_call").bytes("call_palette"), true)
	_printer = Gen3Printer.new(box.font, Gen3MatchCallArt.CALL.size * 8, palette, [2, 3, 1], {"top": CALL_TEXT if _speaking else Vector2i(0, 1), "arrow": Gen3Printer.arrow_frames(_data, engine, palette)})
	if _speaking:
		play("call")
		_printer.start(DOTS, 1)
		run([_spoken, call_once(_answer), _spoken])
	else:
		play("select")
		_printer.start(_data.gen3_assets(&"match_call").bytes("text_close_by"), 1)
		run([_spoken])


func _spoken() -> bool:
	if _printer.frame(PokeButton.A in _held, pressed_any([PokeButton.A, PokeButton.B])):
		play("select")
	return _printer.done()


func _answer() -> void:
	var answer: Dictionary = model.answer(chosen(), _map)
	said = answer["text"]
	_asked = answer["asked"]
	_printer.start(said, Gen3Printer.SPEEDS[engine][clampi(int(_events.options.get("text_speed", 1)), 0, 2)])


func _hang_up() -> void:
	if not pressed_any([PokeButton.A, PokeButton.B]):
		return
	if _speaking:
		play("hang_up")
	play("select")
	_printer = null
	_asked = false
	_back_to_list()


func _open_check() -> void: # The other rows go one by one, this one rises to the top, and the page is written under it.
	mode = Mode.CHECK
	help = "contact"
	choices.clear()
	_page = model.check(chosen())
	run([_erase, _rise, call_once(_write), _written])


func _paced(done: bool, action: Callable) -> bool:
	_wait += 1
	if not done and _wait >= int(_look["pace"]):
		_wait = 0
		action.call()
	return done


func _erase() -> bool:
	return _paced(_erased >= Gen3PokenavList.SHOWN, func() -> void: _erased += 1)


func _rise() -> bool:
	var to: int = list.cursor * Gen3PokenavList.ROW
	_slid = move_toward(_slid, to, list.speed(list.cursor))
	return _slid == to


func _write() -> void:
	_lines = 0
	_wait = 0


func _written() -> bool:
	_picture = mini(_picture + PICTURE_SPEED, 0)
	return _paced(_lines >= PAGE_LINES, func() -> void: _lines += 1) and _picture == 0


func _gone() -> bool:
	_picture = maxi(_picture - PICTURE_SPEED, _look["away"])
	return _picture == int(_look["away"])


func _on_check() -> void:
	var way: int = int(PokeButton.DOWN in _repeated) - int(PokeButton.UP in _repeated)
	var next: int = _next_page(way) if way != 0 else Gen3MatchCall.NOBODY
	if next != Gen3MatchCall.NOBODY:
		play("select")
		run([_gone, call_once(_turn_to.bind(next)), _written, call_once(func() -> void: _before = {})])
	elif PokeButton.B in _pressed:
		play("select")
		run([_gone, call_once(_close_check), _shown_again, call_once(_back_to_list)])


func _next_page(way: int) -> int:
	var index: int = list.selected() + way
	while index >= 0 and index < contacts.size():
		if not model.check(contacts[index]).is_empty():
			return index
		index += way
	return Gen3MatchCall.NOBODY


func _turn_to(index: int) -> void:
	_before = _page
	list.select(index)
	_shown = index
	_slid = list.cursor * Gen3PokenavList.ROW
	_page = model.check(chosen())
	_write()


func _close_check() -> void:
	_page = {}
	list.select(list.selected())
	_slid = 0
	_lines = 0


func _shown_again() -> bool:
	return _paced(_erased == 0, func() -> void: _erased -= 1)


func animate() -> void:
	super()
	list.tick()
	if _open:
		_glow = (_glow + GLOW_STEP) & 0x7F


func paint(canvas: Gen3Canvas) -> void:
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), _pieces.color(_pieces.look["paper"]))
	_paint_rows(canvas)
	if engine == &"ruby" and _title_ticks > 0 and clock / SHADE_FRAMES % 2 == 1:
		canvas.draw(Gen3Canvas.solid(SHADE.size if mode != Mode.CHECK else Vector2i(SHADE.size.x, Gen3PokenavList.ROW), SHADE_COLOR), SHADE.position)
	canvas.draw(_pieces.frame(), Vector2i.ZERO)
	_paint_column(canvas)
	if mode != Mode.CHECK and _erased == 0:
		list.draw_marks(canvas, _art)
	if _printer != null:
		_paint_call(canvas)


func _paint_rows(canvas: Gen3Canvas) -> void:
	var left: int = (_pieces.look["row"] as Vector2i).x
	var bright: int = int(sin(_glow * TAU / 256.0) * 256.0) >> 4 if engine == &"emerald" else 0
	for index: int in list.seen():
		var chosen_row: bool = index == list.selected()
		var y: int = list.y_of(index) - (_slid if chosen_row else 0)
		if y < -Gen3PokenavList.ROW or (index - list.top < _erased and not chosen_row):
			continue
		if chosen_row and not _page.is_empty() and _slid == list.cursor * Gen3PokenavList.ROW and _erased >= Gen3PokenavList.SHOWN:
			canvas.draw(_pieces.bar(contacts[index]), Vector2i((_pieces.look["bar_area"] as Rect2i).position.x, y))
		else:
			canvas.draw(_pieces.row(contacts[index]), Vector2i(left, y))
		if model.ready(contacts[index]) and not (chosen_row and _asked):
			canvas.draw(_pieces.ball(bright), Vector2i(BALL_X, y))
	for index: int in PAGE_LINES if not _page.is_empty() else 0:
		var from: Dictionary = _page if index < _lines else _before
		if not from.is_empty():
			canvas.draw(_pieces.line(index, from["lines"]), Vector2i(_pieces.look["lines"], Gen3PokenavList.TOP + (index + 1) * Gen3PokenavList.ROW))


func _paint_column(canvas: Gen3Canvas) -> void:
	if not contacts.is_empty():
		canvas.draw(_pieces.place(model.place(contacts[_shown])), (_pieces.look["place"] as Rect2i).position)
	if not choices.is_empty():
		canvas.draw(_pieces.options(choices), Vector2i.ZERO)
		canvas.draw(_pieces.option_cursor(), OPTION_CURSOR + Vector2i(clock / 4 % 8, choice * 16))
	elif mode != Mode.CHECK:
		canvas.draw(_pieces.status(contacts.size(), mini(int(_events.stats.get(Gen3Rematches.TRAINER_BATTLES, 0)), MOST_BATTLES)), Vector2i.ZERO)
	elif not _page.is_empty() and _picture > int(_look["away"]):
		canvas.draw(Gen3Pictures.trainer(_data, _page["picture"]), (_look["picture"] as Vector2i) + Vector2i(_picture, 0))


func _paint_call(canvas: Gen3Canvas) -> void:
	if _speaking:
		canvas.draw(_pieces.call_window(), Vector2i.ZERO)
	else:
		box.window(canvas, Gen3MatchCallArt.CALL, _pieces.color(["call_palette", 1]))
	canvas.draw(_printer.image, Gen3MatchCallArt.CALL.position * 8)
	if _speaking:
		canvas.draw(_art.spinner(clock), SPINNER)
