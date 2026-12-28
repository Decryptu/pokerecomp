class_name Gen5MedalBoxPage
extends Gen5StoryPage
## The Medal Box of the sequels (`medalbox.c`). It answers `{}`, or `{"action": &"closed"}` for X.

enum Text { REGISTERED = 5, REMOVED, NO_HINT, QUESTION, WITHOUT_NAMES, WITH_NAMES, FIRST_ORDER, BACK = 17, MANUAL = 21 }
enum Ask { VIEW = 100, BACK }

const LAST: String = "medal_cursor" ## In [member Gen4State.extra]
const NOTICE := Rect2i(2, 18, 28, 4)
const QUESTION := Rect2i(1, 19, 17, 4)
const MENU_AREA := Rect2i(0, 168, 24, 24)
const SLIDER_AREA := Rect2i(60, 168, 112, 24)
const NAMES := Vector2i(120, 24)
const MARK := Vector2i(16, 16) ## Half of what the pen finds.
const MEDAL := Vector2i(24, 16)
const DRAG: int = 20
const PACE := Vector2i(7, 9) ## Dots at each blank: by a column, and the least after the slider,
const FAST: int = 20 ## for L and R,
const FASTEST: int = 32 ## and the most.
const FAR: int = 5
const COVER_PACE: int = 8 ## In a step.
const COVER_WAY: int = 212
const CASE_PACE: int = 10
const CASE_WAY: int = 160
const PANEL_PACE: float = 17.6
const REST: int = 7
const BLINK: int = 8 ## Vertical blanks at which the mark goes on while a notice is read.
const SLID: StringName = &"SEQ_SE_MD_02"
const MOVED: StringName = &"SEQ_SE_MD_03"

var state: Gen4State
var view: Gen5MedalBoxView
var case: Gen5MedalCase
var _at: int = 0 ## The cursor's place, from the first of the column at the left edge.
var _lit: bool = false
var _by_pen: bool = false
var _drag := Vector2i(-1, 0) ## Where the pen was, and how far it has come.


func _init(game_data: GameData, game_state: Gen4State, by_pen: bool = false) -> void:
	super(game_data)
	state = game_state
	_by_pen = by_pen
	view = Gen5MedalBoxView.new(data, state, top, bottom)
	case = view.case
	view.column = case.place_of(int(state.extra.get(LAST, Gen5Medals.NO_MEDAL))) / Gen5MedalCase.COLUMN
	view.draw()
	view.tell_of(Gen5Medals.NO_MEDAL)
	view.lower_case(CASE_WAY)
	view.uncover(0)


func _tell() -> void:
	shade(DARK, 0, 0)
	await shaded()
	sound(&"SEQ_SE_MD_01")
	for way: int in range(COVER_PACE, COVER_WAY + 1, COVER_PACE):
		await stepped
		view.uncover(way)
		view.lower_case(maxi(CASE_WAY - way * CASE_PACE / COVER_PACE, 0))
		view.shine()
	if int(state.extra.get(Gen5Medals.EXPLAINED, 0)) == 0:
		await _notice(Text.MANUAL)
		state.extra[Gen5Medals.EXPLAINED] = 1
	if not _by_pen:
		_point(case.place_of(int(state.extra.get(LAST, Gen5Medals.NO_MEDAL))) % Gen5MedalCase.COLUMN)
	var leaves: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while leaves == Gen5TouchBar.Round.NONE:
		await stepped
		leaves = view.bar.step(pad)
		if view.bar.heard != &"":
			sound(view.bar.heard)
		if not view.bar.pushing() and leaves == Gen5TouchBar.Round.NONE:
			await _hear()
		view.shine()
		view.sparkle()
		view.pulse()
	shade(0, DARK, 0)
	await shaded()
	finish({"action": &"closed"} if leaves == Gen5TouchBar.Round.CLOSE else {})


func _hear() -> void:
	if pad.touch != Gen4Pad.NO_TOUCH:
		await _hear_pen()
	elif pad.hit(PokeButton.START):
		await _choose_order(false)
	else:
		_drag.x = -1
		await _hear_keys()


func _hear_pen() -> void:
	if not pad.touched:
		await _pull()
		return
	_drag = Vector2i(pad.touch.x if view.wide or pad.touch.x < Gen5MedalBoxView.APART else -1, 0)
	var arrow: Gen5TouchBar.Round = _touched_arrow()
	if arrow != Gen5TouchBar.Round.NONE:
		await _scroll(1 if arrow == Gen5TouchBar.Round.RIGHT else -1, PACE.x, 1, true)
	elif MENU_AREA.has_point(pad.touch):
		await _choose_order(true)
	elif SLIDER_AREA.has_point(pad.touch):
		await _follow_slider()
	else:
		await _touch_medal()


func _touched_arrow() -> Gen5TouchBar.Round:
	for round: Gen5TouchBar.Round in [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT] as Array[Gen5TouchBar.Round]:
		if view.bar.touched(pad, round):
			return round
	return Gen5TouchBar.Round.NONE


func _pull() -> void: ## The pen drags the medals along.
	if _drag.x < 0:
		return
	_drag = Vector2i(pad.touch.x, _drag.y + _drag.x - pad.touch.x)
	if absi(_drag.y) > DRAG:
		var way: int = signi(_drag.y)
		_drag.y = 0
		await _scroll(way, PACE.x, 1, true)
	elif not view.wide and pad.touch.x > Gen5MedalBoxView.APART:
		_drag.x = -1


func _touch_medal() -> void:
	for slot: int in Gen5MedalCase.COLUMN if not view.wide else 0:
		if Rect2i(Gen5MedalBoxView.MARK_AT[slot] - MARK, MARK * 2).has_point(pad.touch) and case.at(view.column, slot) != Gen5Medals.NO_MEDAL:
			_by_pen = true
			_point(slot)
			await _mark(case.at(view.column, slot))
			return
		if Rect2i(Gen5MedalBoxView.NAME_AT[slot], NAMES).has_point(pad.touch):
			_by_pen = true
			_point(slot)
			return
	for place: int in _places():
		var middle: Vector2i = Gen5MedalBoxView.MEDAL_AT[place % Gen5MedalCase.COLUMN] + Vector2i(place / Gen5MedalCase.COLUMN * Gen5MedalBoxView.APART, 0)
		if Rect2i(middle - MEDAL, MEDAL * 2).has_point(pad.touch):
			_by_pen = true
			_point(place)


func _places() -> int: ## For the cursor.
	return Gen5MedalCase.COLUMN * (Gen5MedalBoxView.WITH_NAMES if view.wide else 1)


func _hear_keys() -> void:
	var way: int = int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT))
	var down: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	var far: int = int(pad.again(PokeButton.R)) - int(pad.again(PokeButton.L))
	if not _lit:
		if way != 0 or down != 0 or far != 0 or pad.hit(PokeButton.A):
			_by_pen = false
			_point(_at)
	elif down != 0 and (_at + down < 0 or _at + down >= _places()):
		await _scroll(down, PACE.x)
		_point((_at / Gen5MedalCase.COLUMN) * Gen5MedalCase.COLUMN + (0 if down > 0 else Gen5MedalCase.COLUMN - 1))
	elif down != 0:
		_point(_at + down)
	elif way != 0 and (_at + way * Gen5MedalCase.COLUMN < 0 or _at + way * Gen5MedalCase.COLUMN >= _places()):
		await _scroll(way, PACE.x)
		_point(_at)
	elif way != 0:
		_point(_at + way * Gen5MedalCase.COLUMN)
	elif far != 0:
		await _scroll(far, FAST, 3)
		_point(_at)
	elif pad.hit(PokeButton.A) and _medal() != Gen5Medals.NO_MEDAL:
		await _mark(_medal())


func _medal() -> int: ## Under the cursor.
	return case.at(view.column + _at / Gen5MedalCase.COLUMN, _at % Gen5MedalCase.COLUMN)


func _point(at: int) -> void:
	if _lit and at == _at:
		return
	_at = at
	_lit = true
	view.place_cursor(_at)
	view.cursor.visible = true
	view.tell_of(_medal())
	state.extra[LAST] = _medal()
	sound(MOVED)


func _unlight() -> void:
	_lit = false
	view.cursor.visible = false
	state.extra[LAST] = Gen5Medals.NO_MEDAL


func _scroll(way: int, pace: int, columns: int = 1, by_pen: bool = false) -> void: ## Leaves the cursor unlit.
	_by_pen = by_pen
	view.clear_names()
	_unlight()
	view.bar.flash(Gen5TouchBar.Round.RIGHT if way > 0 else Gen5TouchBar.Round.LEFT)
	for index: int in columns:
		sound(SLID)
		while not _slide(way * pace):
			await stepped
			view.bar.step(Gen4Pad.new())
			view.shine()
		await stepped
	view.draw()
	if by_pen:
		view.tell_of(Gen5Medals.NO_MEDAL)


func _slide(pace: int) -> bool: ## Whether another column stands at the left edge now.
	for blank: int in FRAMES:
		view.moved += pace
		if absi(view.moved) >= Gen5MedalBoxView.APART:
			view.column = posmod(view.column + signi(pace), case.columns())
			view.moved = 0
			view.draw(false)
			return true
	return false


func _follow_slider() -> void:
	_by_pen = true
	view.clear_names()
	_unlight()
	var pace: float = PACE.y
	var at: int = 0
	while pad.touch != Gen4Pad.NO_TOUCH or view.column != _column_at(at):
		if pad.touch != Gen4Pad.NO_TOUCH:
			at = clampi(pad.touch.x - SLIDER_AREA.position.x, 0, SLIDER_AREA.size.x)
		var far: int = _column_at(at) - view.column
		if far != 0:
			pace = clampf(pace + (4.0 if absi(far) > FAR else -2.6), PACE.y, FASTEST)
			if _slide(signi(far) * int(pace)):
				sound(SLID)
				if pace == FASTEST:
					view.column += far / 3
		view.show_slider(at)
		view.shine()
		await stepped
	view.moved = 0
	view.draw()
	view.show_slider(at)
	view.tell_of(Gen5Medals.NO_MEDAL)


func _column_at(at: int) -> int:
	return (case.columns() - 1) * at / SLIDER_AREA.size.x


func _mark(medal: int) -> void: ## The favourite medal, which other players would see.
	if not case.has(medal):
		await _notice(Text.NO_HINT, &"SEQ_SE_BEEP")
		return
	var is_marked: bool = medal == Gen5Medals.favorite(state)
	state.extra[Gen5Medals.FAVORITE] = Gen5Medals.NO_MEDAL if is_marked else medal
	view.draw(false)
	await _notice(Text.REMOVED if is_marked else Text.REGISTERED, &"SEQ_SE_SAVE")


func _notice(text: Text, heard: StringName = &"") -> void:
	view.hide_shine()
	if heard != &"":
		sound(heard)
	var window: Gen5Window = _box(NOTICE)
	var pulses := func() -> void: view.pulse(BLINK)
	stepped.connect(pulses)
	await read_out(window, view.texts[text] + "\r", int(state.options.get("text_speed", 1)))
	stepped.disconnect(pulses)
	Gen4Talk.drop(window)


func _box(area: Rect2i) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(bottom, data, Gen5MedalBoxView.Layer.MENU, area)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	out.fill(Gen4Font.PAPER)
	return out


func _choose_order(by_pen: bool) -> void:
	_by_pen = by_pen
	sound(&"SEQ_SE_DECIDE1")
	view.push_menu()
	var here: int = view.column + _at / Gen5MedalCase.COLUMN if _lit and _medal() != Gen5Medals.NO_MEDAL else 0
	_unlight()
	view.tell_of(Gen5Medals.NO_MEDAL)
	while not view.menu_pushed():
		await stepped
	view.hide_shine()
	dim_half(bottom, true)
	var window: Gen5Window = _box(QUESTION)
	window.write(Gen5Font.of(data), view.texts[Text.QUESTION])
	var menu := Gen5Buttons.new(bottom, data, Gen5MedalBoxView.Layer.MENU, _rows())
	menu.by_pen = by_pen
	menu.point(0)
	var chosen: int = await ask(menu)
	_by_pen = menu.by_pen
	Gen4Talk.drop(window)
	dim_half(bottom, false)
	view.rest_menu()
	if chosen == Ask.VIEW:
		await _change(func() -> void:
			view.wide = not view.wide
			view.column = here % case.columns())
	elif chosen != Ask.BACK:
		_at = 0
		await _change(func() -> void:
			case.order = chosen as Gen5MedalCase.Order
			view.column = 0)
	if not _by_pen:
		_point(_at % _places())


func _rows() -> Array:
	var out: Array = [[view.texts[Text.WITH_NAMES if view.wide else Text.WITHOUT_NAMES], Ask.VIEW]]
	for index: int in Gen5MedalCase.Order.size():
		var order: int = (index + 1) % Gen5MedalCase.Order.size()
		if order != case.order:
			out.append([view.texts[Text.FIRST_ORDER + index], order])
	return out + [[view.texts[Text.BACK], Ask.BACK, Gen5Buttons.INK, true]]


func _change(what: Callable) -> void: ## Behind the cover.
	sound(&"SEQ_SE_MD_04")
	view.clear_names()
	await _move_cover(-1)
	what.call()
	view.draw(false)
	for blank: int in range(0, REST, FRAMES):
		await stepped
	await _move_cover(1)
	view.draw()


func _move_cover(way: int) -> void: ## 1 off the medals; without names the panel makes room too.
	var from_wide: bool = view.wide
	for along: int in range(COVER_PACE, (COVER_WAY if way > 0 else Gen5MedalBoxView.APART) + COVER_PACE, COVER_PACE):
		await stepped
		view.shine()
		view.uncover(along if way > 0 else Gen5MedalBoxView.APART - along)
		if from_wide:
			var aside: float = minf(along / float(COVER_PACE) * PANEL_PACE, Gen5MedalBoxView.ASIDE)
			view.push_aside(aside if way > 0 else Gen5MedalBoxView.ASIDE - aside)
