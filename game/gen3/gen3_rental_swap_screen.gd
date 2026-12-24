class_name Gen3RentalSwapScreen
extends Gen3RentalScreen # `DoBattleFactorySwapScreen`: one of the player's `party` for one of the beaten `foes`; finishes with both places, or empty.

const TEAM: int = 3
const SLIDE: int = 6
const OUT: int = 240
const HOMES: Dictionary = {"for_swap": 160, "cancel": 192} # Where each button rests.
const HEIGHTS: Dictionary = {"for_swap": 120, "cancel": 144}
const PIECES: Dictionary = {"for_swap": [["button_left", 0], ["button_right", 16], ["button_right", 48]], "cancel": [["button_left", 0], ["button_right", 16]]}
const LIT_PIECES: Dictionary = {"for_swap": [["lit_left", 0], ["lit_middle", 16], ["lit_right", 48]], "cancel": [["lit_left", 0], ["lit_right", 16]]}
const HIDDEN: int = 16
const LABEL_RIGHT: int = 238
const LABEL_COLOR: int = 5 # The buttons' own.
const BALL_STEP: int = 10

var teams: Array # The player's, then the foes'.
var side: int = 0
var cursor: int = 0
var given: int = 0
var arrow: bool = true
var labels: int = 0 # How far the buttons' names have faded into them.
var buttons: Dictionary = {"for_swap": OUT, "cancel": HOMES["cancel"]}
var _slides: Array = [] # `[button, target, frames to wait]`.
var _cycled: Array[bool] = []


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	teams = [options["party"], options["foes"]]
	for index: int in TEAM:
		add_ball(_home(index), true)
	info = "give"
	_show()
	fade_in(_go_on)


static func _home(index: int) -> int:
	return 72 + 48 * index


func _actions() -> Array:
	return ["for_swap", "cancel"] if side == 1 else ["cancel"]


func _mon() -> Dictionary:
	return teams[side][cursor] if cursor < TEAM else {}


func _show() -> void:
	category = _mon()
	named = category
	arrow = cursor < TEAM


func _go_on() -> void:
	pulsing = true
	task(_choose)


func _choose() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		pulsing = false
		if PokeButton.B in pressed or cursor >= TEAM and _actions()[cursor - TEAM] == "cancel":
			_slide_out(_ask_quit)
		elif cursor >= TEAM:
			_slide_out(_switch)
		elif side == 0:
			_slide_out(_open_mon)
		elif _has_already():
			show_panes([[88, _mon()]])
			task(_refuse)
		else:
			_slide_out(_ask_accept)
		return
	var across: int = int(PokeButton.RIGHT in repeated) - int(PokeButton.LEFT in repeated)
	var down: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	if across != 0 or down != 0:
		sound("select")
		cursor = _moved(across, down)
		_show()


func _moved(across: int, down: int) -> int:
	var count: int = TEAM + _actions().size()
	if across == 0 and cursor < TEAM:
		return TEAM if down > 0 else count - 1
	return posmod(cursor + (across if across != 0 else down), count)


func _has_already() -> bool: # `Swap_AlreadyHasSameSpecies`.
	return range(TEAM).any(func(index: int) -> bool: return index != given and int(teams[0][index]["species"]) == int(_mon()["species"]))


func _slide_out(then: Callable) -> void: # `Swap_Task_ScreenInfoTransitionOut`: the buttons' names fade, then the buttons go.
	task(func() -> void:
		labels += 1
		if labels == HIDDEN:
			_slides = [["for_swap", OUT, 0], ["cancel", OUT, 5]] if side == 1 else [["cancel", OUT, 0]]
			task(_run_slides.bind(then)))


func _slide_in() -> void: # `Swap_Task_ScreenInfoTransitionIn`.
	if moving():
		return
	_slides = [["for_swap", HOMES["for_swap"], 0], ["cancel", HOMES["cancel"], 10]] if side == 1 else [["cancel", HOMES["cancel"], 0]]
	task(_run_slides.bind(func() -> void:
		labels -= 1
		if labels == 0:
			info = "take" if side == 1 else "give"
			_show()
			_go_on()))


func _run_slides(then: Callable) -> void:
	for slide: Array in _slides:
		if int(slide[2]) > 0:
			slide[2] = int(slide[2]) - 1
		else:
			buttons[slide[0]] = move_toward(buttons[slide[0]], slide[1], SLIDE)
	if _slides.all(func(slide: Array) -> bool: return int(buttons[slide[0]]) == int(slide[1])):
		task(then)


func _open_mon() -> void:
	show_panes([[88, _mon()]])
	task(func() -> void:
		if not moving():
			open_choices(["summary", "swap", "rechoose"])
			task(_run_menu))


func _run_menu() -> void:
	match picked():
		0: summary(teams[0], cursor, _viewed)
		1:
			given = cursor
			_close(_switch)
		2, CANCELLED: _close(_slide_in)


func _viewed(last: int) -> void:
	cursor = last
	category = _mon()
	named = category
	panes = [[88, _mon()]]
	task(_run_menu)


func _close(then: Callable) -> void:
	choices = []
	hide_panes()
	task(then)


func _ask_quit() -> void:
	info = "quit"
	open_choices(["yes", "no"])
	task(_answer_quit)


func _answer_quit() -> void:
	match picked():
		0: leave({})
		1, CANCELLED:
			choices = []
			task(_slide_in)


func _ask_accept() -> void:
	info = "accept"
	show_panes([[88, _mon()]])
	task(func() -> void:
		if not moving():
			open_choices(["yes", "no"])
			task(_answer_accept))


func _answer_accept() -> void:
	match picked():
		0:
			hide_panes()
			task(_accept)
		1, CANCELLED: _close(_slide_in)


func _accept() -> void:
	if not moving():
		leave({"given": given, "taken": cursor})


func _refuse() -> void: # `Swap_TaskCantHaveSameMons`.
	if moving():
		return
	info = "already"
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		hide_panes()
		task(func() -> void:
			if not moving():
				info = "take"
				_go_on())


func _switch() -> void: # `Swap_Task_SwitchPartyScreen`: the other team's balls roll in from the left while the name fades.
	if moving():
		return
	arrow = false
	_cycled = [false, false, false]
	_tick = 0
	var rolling: Array = [true]
	task(func() -> void:
		if rolling[0]:
			rolling[0] = not _roll()
		if dimness < HIDDEN:
			_tick += 1
			if _tick > 3:
				_tick = 0
				dimness += 1
		elif not rolling[0]:
			side ^= 1
			cursor = 0
			named = {}
			pulse_back()
			task(_slide_in))


func _roll() -> bool: # `Swap_Task_SlideCycleBalls`; whether every ball is home.
	var last: int = 0
	var home: bool = false
	for index: int in [2, 1, 0]:
		var ball: Dictionary = balls[index]
		var gap: int = (last - int(ball["x"])) & 0xFF
		if index == TEAM - 1 or gap == 16 or _cycled[index + 1]:
			last = int(ball["x"]) & 0xFF
			ball["x"] = int(ball["x"]) + BALL_STEP
		elif gap > 16:
			ball["x"] = int(balls[index + 1]["x"]) - 48
		home = _cycled[index] and int(ball["x"]) >= _home(index)
		if home:
			ball["x"] = _home(index)
		if int(ball["x"]) - 16 > OUT:
			last = int(ball["x"]) & 0xFF
			ball["x"] = -16
			ball["chosen"] = side == 1
			_cycled[index] = true
	return home


func draw(canvas: Gen3Canvas) -> void:
	super(canvas)
	if arrow:
		centered_arrow(canvas, int(balls[mini(cursor, TEAM - 1)]["x"]))
	for name: String in buttons:
		_draw_button(canvas, name)
	draw_page(canvas, "swapping")


func _draw_button(canvas: Gen3Canvas, name: String) -> void:
	var at := Vector2i(int(buttons[name]), HEIGHTS[name])
	var lit: bool = cursor >= TEAM and _actions()[cursor - TEAM] == name
	for piece: Array in PIECES[name] + (LIT_PIECES[name] if lit else []):
		canvas.draw(_drawn(piece[0], 2 if String(piece[0]).ends_with("left") else 4), at + Vector2i(int(piece[1]), 0))
	if labels < HIDDEN and name in _actions():
		var words: PackedByteArray = text_of(name)
		var ink: int = Gen3FieldVram.rgba(Gen3Palette.blend_color(_art.bytes("text_palette").decode_u16(4), labels, _art.bytes("button_palette").decode_u16(LABEL_COLOR * 2)))
		font.draw(canvas.image, Vector2i(LABEL_RIGHT - font.width(words, Gen3Font.SMALL), at.y), words, PackedInt32Array([ink, 0]), Gen3Font.SMALL)
