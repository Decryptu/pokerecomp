class_name Gen4CirclePushBoard
extends RefCounted

## The screen over Circle Push (`ov96_021F45F4`). While they push it tells who has fallen from the stage, and until
## somebody does it shows two of the twelve or a picture of its own; between the rounds the names and the player's score.

enum View { NONE, RESULTS, FALLEN, PAIR, TITLE }
enum Back { NAMES, FRAME, BACK, FRONT } ## Its backgrounds.
const LASTS: Array[int] = [0, 0, 70, 50, 80] ## Steps of each view,
const TURNS: Array[View] = [View.TITLE, View.PAIR, View.PAIR] ## which of them come one after the other,
const BACKS: Array[int] = [0, 18, 20, 19, 17] ## and their maps.
const FRONTS: Dictionary[View, int] = {View.TITLE: 23, View.PAIR: 24}
const SHEET: Array[int] = [32, 31, 30, 29] ## Characters, cells, sequences, colours.
enum Part { LABEL, ROUND, LIGHTS = 11, RUNNER = 13, FLAG, POINTS = 18 } ## Its sequences: one of each for a round, a team and a kind.
const COLOURS: int = 21
const FRAME_COLOURS: int = 11
const BACK_COLOURS: int = 14
const FIGURES: int = 16
const SCORE_AT := Vector2i(3, 7) ## In tiles.
const PLACES: Array[Vector2i] = [Vector2i(32, 136), Vector2i(152, 72), Vector2i(152, 104), Vector2i(152, 136)] ## Of the flags,
const NAMES: Array[Rect2i] = [Rect2i(6, 16, 10, 2), Rect2i(21, 8, 10, 2), Rect2i(21, 12, 10, 2), Rect2i(21, 16, 10, 2)] ## and the names.
const ROUNDS := Rect2i(18, 20, 14, 2)
const ROUNDS_LINE: int = 152
const RUNNER := Vector2i(56, 144)
const RUNS: int = 144

const FALL_X: int = 128
const FALLS: Array[Vector2i] = [Vector2i(0, -40), Vector2i(15, 120), Vector2i(60, 120), Vector2i(70, 296)] ## By which step the fallen one is in which row.
const PATHS: Array[Array] = [[Vector2i(296, 24), Vector2i(168, 120), Vector2i(176, 112), Vector2i(104, -24)], [Vector2i(40, 232), Vector2i(104, 136), Vector2i(96, 136), Vector2i(168, 272)]] ## Those of a pair are there
const PAIR_STEPS: Array[int] = [0, 5, 45, 50] ## at these steps.
const FLASH: Vector2i = Vector2i(15, 4) ## Steps of a pair until its picture goes, and in how many.
const SHOWN_FROM: int = 5
const GROWS: int = 40 ## Steps until the title has its size,
const TITLE_FADES := Vector2i(60, 20) ## until it goes, and in how many.
const HALF := Vector2(0.5, 0.5)
const SCROLLS: int = 32
const TRIES: int = 10

var points: int = 0 ## Of the player's team, as it is told.
var _event: Gen4CirclePushPage
var _screen: Gen4Surface
var _view: View = View.NONE ## Whose sprites are there,
var _for: int = 0 ## and its steps.
var _turn: int = 0
var _shown: int = -1 ## The points that are on it.
var _round: int = 0
var _number: Gen4Sprite
var _runner: Gen4Sprite
var _lights: Array[Gen4Sprite] = []
var _flags: Array[Gen4Sprite] = []
var _points: Array[Gen4Sprite] = []
var _mons: Array[Gen4Sprite] = []
var _text: Gen4Window


func _init(event: Gen4CirclePushPage) -> void:
	_event = event
	_screen = event.top
	event.lay([[_screen, Back.FRAME, 1, 12, 13], [_screen, Back.BACK, 3, 15, BACKS[View.RESULTS]], [_screen, Back.FRONT, 2, 22, FRONTS[View.TITLE]]])
	_screen.colours.load(event.files, event.graphics, COLOURS)
	event.paint_layer(_screen.layer(Back.FRAME), FRAME_COLOURS)
	event.paint_layer(_screen.layer(Back.BACK), BACK_COLOURS)
	event.keep_digits(event.graphics, FIGURES)
	event.part(_screen, SHEET, Part.LABEL, 4, Vector2i(128, 32), 0, true)
	_number = event.part(_screen, SHEET, Part.ROUND, 3, Vector2i(152, 32), 0, true)
	_runner = event.part(_screen, SHEET, Part.RUNNER, 5, RUNNER)
	for side: int in 2:
		_lights.append(event.part(_screen, SHEET, Part.LIGHTS + side, 6, Vector2i(48 + 160 * side, 24), 0))
		_mons.append(_screen.sprite(null, 0, Vector2i.ZERO, 3, 2))
		_mons[side].playing = false
	for team: int in Gen4AthleticsRun.TEAMS:
		_flags.append(event.part(_screen, SHEET, Part.FLAG + team, 8, PLACES[team]))
		_points.append(event.part(_screen, SHEET, Part.POINTS, 7, PLACES[team]))
		event.write_name(_screen, Back.NAMES, NAMES[team], team)
	_text = event.text_window(_screen, Back.NAMES, ROUNDS)
	_text.colours(Gen4AthleticsEvent.NAME_INK.x, Gen4AthleticsEvent.NAME_INK.y, 0)
	tell_round(1)
	_show(View.RESULTS)
	_show_points()
	lay(true, -1)
	_view = View.NONE


func tell_round(number: int) -> void:
	if number == _round:
		return
	_round = number
	_number.play(Part.ROUND + number - 1)
	_text.fill(0)
	_text.write(Gen4Font.of(_event.data), Gen4Text.filled(_event.data.gen4_text(Gen4AthleticsEvent.TEXTS)[ROUNDS_LINE], {0: str(number)}))


func tell(team: int, kind: int) -> void: ## Points of a kind of circle.
	_points[team].visible = true
	_points[team].play(Part.POINTS + kind, true)


func step(over: bool, fallen: int) -> void: ## [param fallen] has just left the stage, -1 if nobody has.
	var next: View = _next(over, fallen)
	if next != _view:
		if _is_through(over):
			_turn = (_turn + 1) % TURNS.size()
		_show(next)
		if next == View.PAIR:
			_draw_lots()
		elif next == View.FALLEN:
			_dress(0, fallen)
			_event.sound(0x89E)
	_for += 1
	if _view == View.RESULTS:
		_show_points()
	elif _for > LASTS[_view]:
		_show(View.NONE)
	elif _view == View.FALLEN:
		_mons[0].position = Vector2i(FALL_X, _along(FALLS.map(func(at: Vector2i) -> int: return at.x), FALLS.map(func(at: Vector2i) -> int: return at.y)))
	elif _view == View.PAIR:
		for place: int in _mons.size():
			_mons[place].position = Vector2i(_along(PAIR_STEPS, PATHS[place].map(func(at: Vector2i) -> int: return at.x)), _along(PAIR_STEPS, PATHS[place].map(func(at: Vector2i) -> int: return at.y)))
	elif _view == View.TITLE:
		_runner.visible = _for > GROWS and _for <= TITLE_FADES.x
		_runner.position = RUNNER + Vector2i((_for - GROWS) * RUNS / (TITLE_FADES.x - GROWS), 0)


func _next(over: bool, fallen: int) -> View: ## The view of the step that begins so.
	if _is_through(over):
		return TURNS[_turn]
	if over:
		return View.RESULTS
	return View.FALLEN if fallen >= 0 else _view


func _is_through(over: bool) -> bool: ## The next in turn comes then.
	return _view == View.NONE or _view == View.RESULTS and not over


func _show(view: View) -> void: ## Nothing of the one before stays.
	_view = view
	_for = 0
	for one: Gen4Sprite in _lights + _flags:
		one.visible = view == View.RESULTS
	for one: Gen4Sprite in _points + _mons + [_runner]:
		one.visible = false
	if view != View.NONE:
		_screen.layer(Back.BACK).load_map(_event.files, _event.graphics, BACKS[view])
		_shown = -1
	if FRONTS.has(view):
		_screen.layer(Back.FRONT).load_map(_event.files, _event.graphics, FRONTS[view])


func lay(over: bool, fallen: int) -> void: ## What needs no sprite and no map is seen a step before: how it will be in a step that begins so.
	var view: View = _next(over, fallen)
	var ahead: int = _for + 1 if view == _view else 1
	var is_through: bool = view != View.RESULTS and ahead > LASTS[view]
	_screen.layer(Back.NAMES).visible = view == View.RESULTS
	_screen.layer(Back.BACK).scroll.y = ahead * SCROLLS if view == View.FALLEN and not is_through else 0
	var front: Gen4Layer = _screen.layer(Back.FRONT)
	front.visible = not is_through and (view == View.TITLE or view == View.PAIR and ahead >= SHOWN_FROM)
	var fades: Vector2i = TITLE_FADES if view == View.TITLE else FLASH
	var gone: int = clampi((ahead - fades.x) * Gen4Layer.WHOLE / fades.y, 0, Gen4Layer.WHOLE)
	front.add_up(Gen4Layer.WHOLE - gone, gone)
	var step: int = (mini(ahead, GROWS) if view == View.TITLE else GROWS) * Gen4Fixed.ONE / GROWS ## `G2_SetBG3Affine` keeps it to 256ths of a pixel, but where it begins it reckons from the whole.
	var corner: Vector2 = Vector2(Gen4Surface.SIZE / 2 * (Gen4Fixed.ONE - step) / 16) + HALF
	front.transform = Transform2D(0.0, Vector2.ONE * 256.0 / (step >> 4), 0.0, HALF - corner / (step >> 4))


func _show_points() -> void:
	if _shown != points:
		_shown = points
		_event.show_score(_screen.layer(Back.BACK), SCORE_AT, points)


func _draw_lots() -> void: ## `ov96_021F4CAC`: of two teams, or of the next if luck never leaves the first.
	var random: Gen3Random = _event.run.random
	var one: int = random.next() % Gen4AthleticsRun.TEAMS
	var other: int = one
	for time: int in TRIES:
		other = random.next() % Gen4AthleticsRun.TEAMS
		if other != one:
			break
	if other == one:
		other = (one + 1) % Gen4AthleticsRun.TEAMS
	var which: int = random.next() % Gen4Athletics.TEAM
	_dress(0, one * Gen4Athletics.TEAM + which)
	_dress(1, other * Gen4Athletics.TEAM + random.next() % Gen4Athletics.TEAM)


func _dress(place: int, index: int) -> void:
	_event.portray(_mons[place], index)
	_mons[place].visible = true


func _along(steps: Array, places: Array) -> int:
	var leg: int = 0
	while leg < steps.size() - 2 and _for > steps[leg + 1]:
		leg += 1
	return places[leg] + floori((places[leg + 1] - places[leg]) * (_for - steps[leg]) / float(steps[leg + 1] - steps[leg]))
