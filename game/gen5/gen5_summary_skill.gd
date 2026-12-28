class_name Gen5SummarySkill
extends RefCounted

## The second page of Unova's summary (`p_sta_skill.c`): the moves as plates on the touch screen, which can be
## looked at and change places, under the Pokémon's stats and Ability or what is known of a move. When a new
## move wants a place it has the plate at the bottom, and one of the others is given up for it.

enum Entry { HP = 110, ABILITY = 116, SLASH, PP = 135, NO_PP = 153, POWER = 147, ACCURACY, CATEGORY, NONE = 154, HIDDEN = 156, FORGET = 193 }
enum Look { NORMAL, CHOSEN, HELD }
enum Shown { STATS, MOVE }
const PLATES: Array[Vector2i] = [Vector2i(8, 16), Vector2i(8, 48), Vector2i(8, 80), Vector2i(8, 112), Vector2i(8, 160)]
const PLATE := Vector2i(136, 32)
const NEW: int = 4
const LOOKS: int = 5 ## Sequences from a look to the next.
const PROMPT: int = 15
const TYPE_AT := Vector2i(26, 9)
const TEXT_TILES := Vector2i(11, 4)
const TEXT_AT := Vector2i(84, 16) ## The middle of the letters on a plate.
const NAME_AT := Vector2i(3, 2)
const PP_AT := Vector2i(13, 17)
const PP_NOW: int = -57 ## A right end,
const PP_MOST: int = 61
const DIGITS: int = 3
const NO_PP_AT := Vector2i(49, 17)
const PROMPT_TILES := Vector2i(13, 3)
const PROMPT_AT := Vector2i(76, 180)
const CENTRED: String = "{ALN_CENTER}"
enum Cursor { BETWEEN = 2, FIRST, LAST, HELD }
const HP_LABEL := Vector2i(89, 33)
const HP_Y: int = 33
const HP_NOW: int = 153
const HP_SLASH: int = 157
const HP_MOST: int = 185
const BAR_TOP: int = 3
const HP_MARK := Vector2i(159, 52)
const HP_COLOURS: Array[int] = [7, 9, 5] ## Of the red, the yellow and the green bar's first row.
const STAT_AT := Vector2i(65, 57)
const STAT_RIGHT: int = 169
const LINE: int = 16
const ABILITY := [Vector2i(53, 145), Vector2i(113, 145), Vector2i(53, 161)]
const CATEGORY_AT := Vector2i(172, 56)
const DETAILS: Array[int] = [Entry.CATEGORY, Entry.POWER, Entry.ACCURACY]
const DETAIL_AT := Vector2i(81, 49)
const NUMBER_X: int = 161
const NONE_X: int = 167
const ABOUT_AT := Vector2i(9, 105)
const HIDDEN_AT := Vector2i(33, 161)
const UNDECIDED: int = -2
const DRAG: int = 8
const SURE_TICKS: int = 16

var locked: bool = false ## The moves can only be looked at.
var forgets: bool = false ## It asks which move to give up.
var wanted: int = 0 ## The new move, 0 where one is only to be deleted.
var looking: bool = false ## At a move, rather than at the stats.
var chosen: int = UNDECIDED ## In the end the move given up, -1 for none.
var _view: Gen5SummaryView
var _page: Gen4Page
var _mon: Dictionary
var _plates: Array[Gen4Sprite] = []
var _dressing: Array[Array] = [[], [], [], [], []] ## The type and the letters on each plate.
var _frame: Gen4Sprite ## Round the move that is held,
var _arrows: Gen4Sprite ## and beside the one the pen may carry off.
var _prompt: Gen4Sprite
var _upper: Array[Gen4Sprite] = []
var _at: int = 0
var _held: int = -1
var _carried: int = -1
var _drag_from: int = -1 ## Where the pen came down, while it is there.
var _by_pen: bool = false
var _sure: int = -1


func _init(view: Gen5SummaryView, page: Gen4Page) -> void:
	_view = view
	_page = page
	var plates: Gen4Cells = view.cells(Gen5SummaryView.Member.PLATE_TILES, Gen5SummaryView.Member.PLATE_CELLS)
	for slot: int in PLATES.size():
		_plates.append(Gen5SummaryView.put(view.bottom, plates, slot, PLATES[slot], Gen5SummaryView.Row.PLATES, 0, 10))
	var cursors: Gen4Cells = view.cells(Gen5SummaryView.Member.CURSOR_TILES, Gen5SummaryView.Member.CURSOR_CELLS)
	_frame = Gen5SummaryView.put(view.bottom, cursors, Cursor.HELD, Vector2i.ZERO, Gen5SummaryView.Row.CURSORS, 0, 9)
	_arrows = Gen5SummaryView.put(view.bottom, cursors, Cursor.BETWEEN, Vector2i.ZERO, Gen5SummaryView.Row.CURSORS, 0, 4)
	_hide()


func _hide() -> void:
	for plate: Gen4Sprite in _plates:
		plate.visible = false
	_frame.visible = false
	_arrows.visible = false


func open(mon: Dictionary) -> void:
	_mon = mon
	looking = forgets
	_at = NEW if forgets and wanted != 0 else 0
	_held = -1
	_view.show_backgrounds(Gen5SummaryView.Member.PLAIN_LOWER, Gen5SummaryView.Member.MOVE_UPPER if forgets else Gen5SummaryView.Member.STATS_UPPER,
			Gen5SummaryView.Member.MOVE_HEADER if forgets else Gen5SummaryView.Member.STATS_HEADER)
	for slot: int in PLATES.size():
		_dress(slot)
	_mark_plates()
	_show_upper()


func close() -> void:
	_drop(_upper)
	for slot: int in PLATES.size():
		_undress(slot)
	_drop_prompt()
	_let_go()
	_view.hide_types()
	_hide()
	looking = false


static func _drop(sprites: Array[Gen4Sprite]) -> void:
	for sprite: Gen4Sprite in sprites:
		Gen4Talk.drop(sprite)
	sprites.clear()


# --- The plates -----------------------------------------------------------------------------------------------

func _move_in(slot: int) -> int:
	return wanted if slot == NEW else int(_mon["moves"][slot]) if slot < (_mon["moves"] as Array).size() else 0


func _undress(slot: int) -> void:
	for sprite: Gen4Sprite in _dressing[slot]:
		Gen4Talk.drop(sprite)
	_dressing[slot] = []


func _dress(slot: int) -> void:
	_undress(slot)
	var move: int = _move_in(slot)
	_plates[slot].visible = slot < NEW or forgets and wanted != 0
	if not _plates[slot].visible:
		return
	var name: String = _view.data.gen4_names(&"move_names")[move]
	var lines: Array = [[name, NAME_AT.x, NAME_AT.y], [_view.texts[Entry.NO_PP], NO_PP_AT.x, NO_PP_AT.y]]
	if move != 0:
		var most: int = Gen4Mon.max_pp(_view.data, move, 0) if slot == NEW else Gen4Mon.slot_max_pp(_view.data, _mon, slot)
		var now: int = most if slot == NEW else int(_mon["pp"][slot])
		lines = [
			[name, NAME_AT.x, NAME_AT.y], [_view.texts[Entry.PP], PP_AT.x, PP_AT.y], [str(now), PP_NOW, PP_AT.y],
			[_view.texts[Entry.SLASH], -PP_NOW, PP_AT.y], [str(most).lpad(DIGITS), PP_MOST, PP_AT.y],
		]
		_dressing[slot].append(_view.type_icon(_view.bottom, int(_view.data.move(move)["type"]), PLATES[slot] + TYPE_AT, Gen5SummaryView.Row.TYPES, 0, 8))
	var letters: Gen4Cells = Gen5Common.text_cells(_view.font, TEXT_TILES, lines, Gen5SummaryView.INK)
	_dressing[slot].append(Gen5SummaryView.put(_view.bottom, letters, 0, PLATES[slot] + TEXT_AT, Gen5SummaryView.Row.PLATE_TEXT, 0, 6))


func _mark_plates() -> void:
	for slot: int in PLATES.size():
		var look: Look = Look.CHOSEN if looking and slot == _at else Look.HELD if slot == _held else Look.NORMAL
		_plates[slot].play(slot + LOOKS * look)


# --- The upper screen -----------------------------------------------------------------------------------------

func _show_upper() -> void:
	_drop(_upper)
	var view: Gen5SummaryView = _view
	view.show_upper(Gen5SummaryView.Member.MOVE_UPPER if looking else Gen5SummaryView.Member.STATS_UPPER,
			Gen5SummaryView.Member.MOVE_HEADER if looking else Gen5SummaryView.Member.STATS_HEADER)
	if looking:
		view.show_types(_mon, true)
		_show_move(_move_in(_at))
	else:
		view.hide_types()
		_show_stats()


func _show_stats() -> void:
	var stats: Array = _mon["stats"]
	var hp: int = int(_mon["hp"])
	_view.write(_view.above, _view.texts[Entry.HP], HP_LABEL, Gen5SummaryView.LABEL)
	_view.write_right(_view.above, str(hp), HP_NOW, HP_Y)
	_view.write(_view.above, _view.texts[Entry.SLASH], Vector2i(HP_SLASH, HP_Y))
	_view.write_right(_view.above, str(int(stats[0])), HP_MOST, HP_Y)
	_show_bar(hp, int(stats[0]))
	for index: int in Gen4SummaryText.STATS.size():
		var stat: int = Gen4SummaryText.STATS[index]
		var change: int = Gen4Mon.nature_effect(int(_mon["nature"]), stat)
		var shadow: int = Gen5SummaryView.RAISED if change > 0 else Gen5SummaryView.LOWERED if change < 0 else Gen5SummaryView.LABEL.y
		_view.write(_view.above, _view.texts[Entry.HP + 1 + index], STAT_AT + Vector2i(0, index * LINE), Vector2i(Gen5SummaryView.LABEL.x, shadow))
		_view.write_right(_view.above, str(int(stats[stat])), STAT_RIGHT, STAT_AT.y + index * LINE)
	var ability: int = int(_mon["ability"])
	_view.write(_view.above, _view.texts[Entry.ABILITY], ABILITY[0], Gen5SummaryView.LABEL)
	_view.write(_view.above, _view.data.gen4_names(&"ability_names")[ability], ABILITY[1])
	_view.write(_view.above, _view.data.gen4_names(&"ability_descriptions")[ability], ABILITY[2])


func _show_bar(hp: int, most: int) -> void:
	_upper.append(Gen5SummaryView.put(_view.top, Gen5Common.cells(_view.data, Gen5Common.Icons.HP), 0, HP_MARK, Gen5SummaryView.UpperRow.HP, 1))
	var wide: int = Gen4PartyPanels.filled(hp, most, Gen5SummaryView.HP_BAR.size.x * Nds2d.TILE)
	var colour: int = HP_COLOURS[2 if hp * 2 > most else 1 if hp * 5 > most else 0]
	for row: int in 2:
		_view.hp_bar.fill_rect(Rect2i(0, BAR_TOP + row, wide, 1), colour + row)


func _show_move(move: int) -> void:
	for index: int in DETAILS.size():
		_view.write(_view.above, _view.texts[DETAILS[index]], DETAIL_AT + Vector2i(0, index * LINE), Gen5SummaryView.LABEL)
	if move == 0:
		return
	var record: Dictionary = _view.data.move(move)
	_upper.append(_view.type_icon(_view.top, Gen5Common.FIRST_CLASS + int(record["class"]), CATEGORY_AT, Gen5SummaryView.UpperRow.TYPES, 1))
	for row: Array in [[int(record["power"]), 1, 1], [int(record["accuracy"]), 0, 2]]:
		var known: bool = int(row[0]) > int(row[1]) and int(row[0]) <= 100 + int(row[2] == 1) * 900
		var at := Vector2i(NUMBER_X if known else NONE_X, DETAIL_AT.y + int(row[2]) * LINE)
		_view.write(_view.above, str(int(row[0])).lpad(DIGITS) if known else _view.texts[Entry.NONE], at)
	_view.write(_view.above, _view.data.gen4_names(&"move_descriptions")[move], ABOUT_AT)


func _refuse() -> void:
	_page.sound(&"SEQ_SE_BEEP")
	_view.write(_view.above, _view.texts[Entry.HIDDEN], HIDDEN_AT, Gen5SummaryView.LABEL)


# --- What the player does -------------------------------------------------------------------------------------

func step(pad: Gen4Pad, back: bool) -> void: ## `PokemonStatusSkill_HandleInput`; [param back] when the pen is on the way back.
	if _sure >= 0:
		_sure += 2
		if _sure > SURE_TICKS:
			chosen = _held
	elif forgets:
		_step_forget(pad, back)
	elif not looking:
		if pad.hit(PokeButton.A):
			_by_pen = false
			_begin(0)
		elif _under(pad) >= 0:
			_take(_under(pad), pad.touch.y)
	elif not _step_drag(pad):
		_step_look(pad, back)


func _under(pad: Gen4Pad, held: bool = false) -> int:
	for slot: int in PLATES.size():
		var area := Rect2i(PLATES[slot], PLATE)
		if _plates[slot].visible and _move_in(slot) != 0 and (area.has_point(pad.touch) if held else pad.touched_in(area)):
			return slot
	return -1


func _begin(slot: int) -> void:
	looking = true
	_page.sound(&"SEQ_SE_DECIDE1")
	_choose(slot)


func _choose(slot: int) -> void:
	_at = slot
	_mark_plates()
	_show_upper()


func _take(slot: int, y: int) -> void: ## The pen on a plate: it is looked at, and can be carried off.
	_by_pen = true
	if not locked:
		_drag_from = y
		if _held < 0:
			_carried = slot
			_arrows.position = Vector2(PLATES[slot])
			_arrows.play(Cursor.FIRST if slot == 0 else Cursor.LAST if slot == NEW - 1 else Cursor.BETWEEN, true)
			_arrows.visible = true
	_begin(slot)
	_show_frame(slot if not locked else -1)


func _show_frame(slot: int) -> void:
	_frame.visible = slot >= 0
	if slot >= 0:
		_frame.position = Vector2(PLATES[slot])
		_frame.play(Cursor.HELD, true)


func _step_drag(pad: Gen4Pad) -> bool: ## Whether the pen carries a plate.
	if _drag_from < 0:
		return false
	var under: int = _under(pad, true)
	if pad.touch == Gen4Pad.NO_TOUCH:
		if _held >= 0 and _held != _at:
			_swap(_held, _at)
		_let_go()
	elif under < 0:
		_let_go()
	elif _held < 0 and absi(pad.touch.y - _drag_from) > DRAG:
		_held = _carried
		_arrows.visible = false
		_mark_plates()
	elif _held >= 0 and under != _at:
		_choose(under)
	return true


func _let_go() -> void:
	_drag_from = -1
	_held = -1
	_arrows.visible = false
	_show_frame(-1)
	_mark_plates()


func _step_look(pad: Gen4Pad, back: bool) -> void:
	var by: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	if back or pad.hit(PokeButton.B):
		_page.sound(&"SEQ_SE_CANCEL1")
		_by_pen = back
		looking = _held >= 0 and not back
		_let_go()
		if not looking:
			_show_upper()
	elif _under(pad) >= 0:
		_take(_under(pad), pad.touch.y)
	elif _by_pen and (by != 0 or pad.hit(PokeButton.A)):
		_by_pen = false
		_page.sound(&"SEQ_SE_SELECT1")
	elif pad.hit(PokeButton.A) and not locked:
		_press()
	elif by != 0:
		_go(by)


func _go(by: int) -> void:
	var last: int = NEW if forgets and wanted != 0 else NEW - 1
	var to: int = posmod(_at + by, last + 1)
	while _move_in(to) == 0:
		to = posmod(to + by, last + 1)
	_page.sound(&"SEQ_SE_SELECT1")
	_choose(to)


func _press() -> void:
	if _held < 0:
		_page.sound(&"SEQ_SE_DECIDE1")
		_held = _at
		_show_frame(_at)
		_mark_plates()
	elif _held == _at:
		_page.sound(&"SEQ_SE_DECIDE1")
		_let_go()
	else:
		_swap(_held, _at)
		_let_go()


func _swap(one: int, other: int) -> void:
	_page.sound(&"SEQ_SE_DECIDE2")
	for list: String in ["moves", "pp", "pp_ups"]:
		var kept: Variant = _mon[list][one]
		_mon[list][one] = _mon[list][other]
		_mon[list][other] = kept
	_dress(one)
	_dress(other)
	_show_upper()


# --- Which move to give up ------------------------------------------------------------------------------------

func _step_forget(pad: Gen4Pad, back: bool) -> void:
	var by: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	var under: int = _under(pad)
	if back or pad.hit(PokeButton.B):
		_page.sound(&"SEQ_SE_CANCEL1")
		if _prompt == null:
			chosen = -1
		else:
			_take_back(back)
	elif _prompt != null:
		if pad.hit(PokeButton.A) or under == NEW:
			_page.sound(&"SEQ_SE_DECIDE1")
			_plates[NEW].play(PROMPT)
			_sure = 0
	elif under >= 0 or pad.hit(PokeButton.A):
		if under >= 0:
			_choose(under)
		_give_up()
	elif by != 0:
		_go(by)


func _give_up() -> void:
	if _at != NEW and not Gen4SummaryRules.can_forget(_view.data, _move_in(_at), wanted):
		_page.sound(&"SEQ_SE_BEEP")
		_view.write(_view.above, _view.texts[Entry.HIDDEN], HIDDEN_AT, Gen5SummaryView.LABEL)
		return
	_page.sound(&"SEQ_SE_DECIDE1")
	if _at == NEW or wanted == 0:
		_held = -1 if _at == NEW else _at
		_sure = 0
		return
	_held = _at
	_show_frame(_at)
	_at = NEW
	_mark_plates()
	_undress(NEW)
	_plates[NEW].play(PROMPT + 1)
	var text: String = _view.texts[Entry.FORGET].trim_prefix(CENTRED)
	var line: Array = [text, (PROMPT_TILES.x * Nds2d.TILE - _view.font.text_width(text)) / 2, 1]
	var letters: Gen4Cells = Gen5Common.text_cells(_view.font, PROMPT_TILES, [line], Gen5SummaryView.INK)
	_prompt = Gen5SummaryView.put(_view.bottom, letters, 0, PROMPT_AT, Gen5SummaryView.Row.PLATE_TEXT)


func _take_back(by_pen: bool) -> void:
	_drop_prompt()
	_dress(NEW)
	var old: int = _held
	_held = -1
	_show_frame(-1)
	_choose(NEW if by_pen else old)


func _drop_prompt() -> void:
	if _prompt != null:
		Gen4Talk.drop(_prompt)
		_prompt = null
