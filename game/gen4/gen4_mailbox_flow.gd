class_name Gen4MailboxFlow
extends RefCounted
## The letters in Sinnoh's PC (`unk_020722AC.c`), over the page whose field the PC is in. That page calls
## [method step] until [member done]. HeartGold's are on a page of their own, which [method open] opens.

enum Text { TITLE, READ, ERASE, GIVE, CANCEL, WHAT = 6, LOSE, ERASED, IN_BAG, BAG_FULL, STOPPED }
enum Choice { READ, ERASE, GIVE, CANCEL }

const BANKS: Dictionary[StringName, int] = {&"diamond": 360, &"platinum": 408}
const LAYER: int = 3
const FADE: int = 6
const LIST := Rect2i(19, 1, 12, 16)
const TITLE := Rect2i(1, 1, 9, 2)
const TITLE_X: int = 2
const MENU := Rect2i(1, 1, 14, 8)
const SHOWN: int = 7
const LIST_Y: int = 6
const TEXT_X: int = 10
const CURSOR_X: int = 1
const LINE: int = Gen4Font.HEIGHT + 1
const INKS: Array[Vector2i] = [Vector2i(7, 8), Vector2i(3, 4)] ## A name's and its shadow's, by its owner's gender.
const ARROWS: StringName = &"fld_comact"
const ARROWS_AT: Array[Vector2i] = [Vector2i(200, 10), Vector2i(200, 138)]
const MOVED: StringName = &"SEQ_SE_DP_SELECT"

var page: Gen4Page
var state: Gen4State
var party_how: Dictionary ## What the party page is told besides, as in [method Gen4PartyPage.for_game].
var done: bool = false
var _doing := Callable() ## Given the pad on every step.
var _talk: Gen4Talk
var _texts: PackedStringArray
var _list: Gen4List ## Of the letters or, once one is chosen, of what to do with it.
var _title: Gen4Window
var _arrows: Array[Gen4Sprite] = []
var _place := Vector2i.ZERO ## The first letter shown and the cursor's place.
var _slot: int = 0


static func open(over: Gen4Page, game_state: Gen4State, how: Dictionary = {}) -> Gen4MailboxFlow: ## [param how] is [member party_how].
	var out := Gen4MailboxFlow.new(over, game_state, how)
	if Gen4Layout.family(over.data.id) == &"heartgold":
		over.open(Gen4HeartGoldMailboxPage.new(over.data, game_state, how), func(_answer: Dictionary) -> void: out.done = true)
	else:
		out._open()
	return out


func _init(over: Gen4Page, game_state: Gen4State, how: Dictionary) -> void:
	page = over
	state = game_state
	party_how = how


func _open() -> void:
	_talk = Gen4Talk.new(page, state.options)
	_talk.colours = Gen4Font.battle_colours(page.data)
	_texts = page.data.gen4_text(BANKS[Gen4Layout.family(page.data.id)])
	_show_letters()


func step(pad: Gen4Pad) -> void:
	for arrow: Gen4Sprite in _arrows:
		arrow.step()
	if done or page.fading() or not _doing.is_valid():
		return
	if _talk.printing():
		_talk.step(pad)
	else:
		_doing.call(pad)


func close() -> void: ## Takes away whatever is still shown.
	_doing = Callable()
	_close_list()
	if _talk != null:
		_talk.close()


# The letters.


func _show_letters() -> void:
	_title = page.text_window(page.top, LAYER, TITLE)
	_title.fill(Gen4Font.PAPER)
	_title.frame(page.data, Gen4Window.Frame.SYSTEM)
	_title.write(Gen4Font.of(page.data), _texts[Text.TITLE], TITLE_X)
	var rows: Array = []
	for slot: int in Gen4Mail.SLOTS:
		var letter: Gen4Mail = Gen4Mail.in_box(state, slot)
		if letter.valid():
			rows.append([letter.writer, slot])
	rows.append([_texts[Text.CANCEL], Gen4List.CANCEL])
	_list = _listed(LIST, rows, SHOWN, _place)
	_list.first_y = LIST_Y
	_list.pager = Gen4List.Pager.PAD
	_list.drawn = _colour_name
	_make_arrows()
	_draw_letters()
	_doing = _browse


func _listed(area: Rect2i, rows: Array, shown: int, from: Vector2i) -> Gen4List:
	var window: Gen4Window = page.text_window(page.top, LAYER, area)
	window.fill(Gen4Font.PAPER)
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	var out := Gen4List.new(window, Gen4Font.of(page.data), rows, shown, from)
	out.text_x = TEXT_X
	out.cursor_x = CURSOR_X
	out.line = LINE
	return out


func _colour_name(value: int, _y: int) -> void:
	var ink := Vector2i(Gen4Font.INK, Gen4Font.SHADOW) if value == Gen4List.CANCEL else INKS[mini(Gen4Mail.in_box(state, value).gender, 1)]
	_list.window.colours(ink.x, ink.y, Gen4Font.PAPER)


func _make_arrows() -> void:
	var colours := Gen4Palette.new()
	colours.load(page.data.gen4_files(), ARROWS, 0)
	for way: int in ARROWS_AT.size():
		var arrow: Gen4Sprite = page.top.sprite(Gen4Cells.open(page.data.gen4_files(), ARROWS, 1, 2, 3), way, ARROWS_AT[way])
		arrow.palette = colours
		arrow.speed = 1.0
		_arrows.append(arrow)


func _draw_letters() -> void: ## The cursor has a colour of its own.
	_list.cursor = ""
	_list.draw()
	_point()


func _point() -> void:
	_list.window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	_list.window.write(_list.font, Gen4List.CURSOR, CURSOR_X, LIST_Y + _list.at * LINE)
	_arrows[0].visible = _list.top > 0
	_arrows[1].visible = _list.top + _list.shown < _list.rows.size()


func _browse(pad: Gen4Pad) -> void:
	var chosen: int = _list.step(pad)
	if _list.moved:
		page.sound(MOVED)
		_point()
	if chosen == Gen4List.NOTHING:
		return
	page.sound(MOVED)
	_place = Vector2i(_list.top, _list.at)
	_close_list()
	if chosen == Gen4List.CANCEL:
		_doing = Callable()
		done = true
	else:
		_slot = chosen
		_show_choices(Choice.READ)
		_talk.say(Gen4Text.filled(_texts[Text.WHAT], {0: _letter().writer}))
		_doing = _choose


func _letter() -> Gen4Mail:
	return Gen4Mail.in_box(state, _slot)


func _close_list() -> void:
	if _list != null:
		Gen4MartFlow.drop(_list.window)
	_list = null
	Gen4MartFlow.drop(_title)
	_title = null
	for arrow: Gen4Sprite in _arrows:
		Gen4MartFlow.drop(arrow)
	_arrows.clear()


func _back() -> void: ## To the letters.
	_close_list()
	_talk.close_box()
	_show_letters()


func _gone() -> void: ## The letter is no more in its place, and the list is shorter.
	Gen4Mail.box(state)[_slot] = ""
	var rows: int = Gen4Mail.count(state) + 1
	if _place.x > 0 and _place.x + SHOWN >= rows:
		_place.x -= 1
	elif _place.x == 0 and _place.y >= rows - 1:
		_place.y = maxi(_place.y - 1, 0)


# What to do with one.


func _show_choices(at: Choice) -> void:
	var rows: Array = []
	for choice: int in Choice.size():
		rows.append([_texts[Text.READ + choice], choice])
	_list = _listed(MENU, rows, rows.size(), Vector2i(0, at))
	_list.draw()


func _choose(pad: Gen4Pad) -> void:
	var chosen: int = _list.step(pad)
	if _list.moved or chosen != Gen4List.NOTHING:
		page.sound(MOVED)
	match chosen:
		Choice.READ:
			_leave_for(func() -> Gen4Page: return Gen4MailPage.for_game(page.data, state, {"letter": _letter().kept()}), func(_answer: Dictionary) -> void: _return(_show_letters))
		Choice.ERASE:
			_talk.say(_texts[Text.LOSE])
			_doing = _ask.bind(_erase, _back)
		Choice.GIVE:
			_leave_for(_party.bind({"item": _letter().item(), "from_box": _slot}), _given)
		Choice.CANCEL, Gen4List.CANCEL:
			_back()


func _leave_for(made: Callable, then: Callable) -> void: ## In the dark, where all that was over the field goes.
	_doing = Callable()
	page.fade(0, Gen4Page.DARK, FADE, 1, func() -> void:
		_close_list()
		_talk.close_box()
		page.open(made.call(), then))


func _return(then: Callable) -> void:
	page.fade(Gen4Page.DARK, 0, FADE, 1, then)


func _party(how: Dictionary) -> Gen4Page:
	return Gen4PartyPage.for_game(page.data, state, party_how.merged({"mode": Gen4PartyPage.Mode.GIVE}, true).merged(how, true))


func _given(answer: Dictionary) -> void:
	if answer.get("action", &"") == &"given":
		_gone()
		_return(_show_letters)
	else:
		_return(func() -> void:
			_show_choices(Choice.GIVE)
			_tell(Text.STOPPED))


func _tell(entry: Text) -> void:
	_talk.say(_texts[entry])
	_doing = _once_pressed


func _once_pressed(pad: Gen4Pad) -> void:
	if Gen4MartFlow.pressed(pad):
		_back()


func _ask(_pad: Gen4Pad, agreed: Callable, refused: Callable) -> void: ## Once the question is all there.
	_talk.yes_no()
	_doing = _hear_answer.bind(agreed, refused)


func _hear_answer(pad: Gen4Pad, agreed: Callable, refused: Callable) -> void:
	_talk.step(pad)
	if _talk.answer != Gen4List.NOTHING:
		(agreed if _talk.answer == 1 else refused).call()


# A letter that is erased leaves its paper, for the bag or for a new one.


func _erase() -> void:
	_talk.say(_texts[Text.ERASED])
	_doing = _ask.bind(_give_paper, _put_away)


func _put_away() -> void:
	var fits: bool = Gen4Bag.add(page.data, state, _letter().item())
	_gone()
	_tell(Text.IN_BAG if fits else Text.BAG_FULL)


func _put_away_again() -> void: ## After a page that led to no letter.
	_return(func() -> void:
		_show_choices(Choice.ERASE)
		_put_away())


func _give_paper() -> void:
	var paper: int = _letter().item()
	_leave_for(_party.bind({"item": paper}), func(answer: Dictionary) -> void:
		if answer.get("action", &"") == &"write_mail":
			_write(paper, int(answer["slot"]))
		else:
			_put_away_again())


func _write(paper: int, mon: int) -> void:
	page.open(Gen4MailPage.for_game(page.data, state, {"item": paper, "slot": mon}), func(answer: Dictionary) -> void:
		if answer.has("letter"):
			_hold(paper, mon, answer["letter"])
		else:
			_put_away_again())


func _hold(paper: int, mon: int, letter: String) -> void: ## The party page takes the paper from the bag, where it never was.
	var had: bool = Gen4Bag.count(page.data, state, paper) > 0
	page.open(_party({"item": paper, "at": mon, "letter": letter}), func(_answer: Dictionary) -> void:
		if had:
			Gen4Bag.add(page.data, state, paper)
		_gone()
		_return(_show_letters))
