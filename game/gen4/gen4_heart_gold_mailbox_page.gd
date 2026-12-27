class_name Gen4HeartGoldMailboxPage
extends Gen4Page
## HeartGold's PC mailbox (`ov103_021ED2D4`), on a page of its own for the pen and the pad.

const MENU_LAYER: int = 0
const MENU_AT := Vector2i(18, 5)
const SHORT_MENU_AT := Vector2i(18, 11) ## Without a party there is only READ and CANCEL.
const MENU_ROW: int = 12
const MENU_WIDTH: int = 88 ## Pixels, more than any of its texts.
const PROMPT := Vector2i(25, 10)
const CANCEL: int = Gen4HeartGoldMailboxView.PLACES
const LEAVES := Rect2i(192, 160, 64, 32)
const TURNS: Array[Rect2i] = [Rect2i(8, 160, 32, 32), Rect2i(40, 160, 32, 32)]
const LIT_STEPS: int = 4
const BLINK_STEPS: int = 6
const FADE: int = 6
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
const CHOSEN: StringName = &"SEQ_SE_DP_DECIDE"

enum Choice { READ, ERASE, GIVE, CANCEL }

var state: Gen4State
var party_how: Dictionary
var view: Gen4HeartGoldMailboxView
var turned: int = 0 ## The page of names.
var pace: int = 1 ## Of what is pressed.
var at: int = 0
var _doing := Callable() ## Given the pad on every step.
var _talk: Gen4MailTalk
var _menu: RefCounted ## [Gen4HeartGoldTouchList], or what does as much.
var _choices: Array[int] = []
var _from: int = 0 ## The place chosen last, where the cursor is when this page is seen again.
var _above: int = CANCEL - 1 ## Where the cursor goes back up to from CANCEL.
var _slot: int = 0


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void: ## [param how] is what the party page is told besides.
	super(game_data)
	state = game_state
	party_how = how
	_make()
	for screen: Gen4Surface in [top, bottom]:
		screen.brightness = DARK
	_start()
	_appear(_browse)


func _make() -> void:
	view = Gen4HeartGoldMailboxView.new(data, state, top, bottom)
	_talk = Gen4MailTalk.new(data, bottom, MENU_LAYER, state.options, PROMPT)


func _start() -> void: ## As when it is opened, on the page and the place it was left at.
	view.count()
	if turned > view.last_page():
		turned = view.last_page()
		_from = 0
	_talk.close()
	view.choose(-1)
	view.name_leave(Gen4HeartGoldMailboxView.Text.CANCEL)
	view.show_cursor(true)
	view.draw(turned)
	_point(_from)


func _appear(then: Callable) -> void:
	_doing = then
	fade(DARK, 0, FADE)


func _point(place: int) -> void:
	at = place
	view.point(at)


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if finished or fading():
		return
	if _talk.busy() or _talk.printing():
		_talk.step(pad)
		if _talk.heard != &"":
			sound(_talk.heard)
	elif _doing.is_valid():
		_doing.call(pad)


func _blink(light: Callable, then: Callable, heard: StringName = CHOSEN) -> void: ## [param light] is told whether what was pressed is lit.
	var clock: Array[int] = [0]
	sound(heard)
	_doing = func(_pad: Gen4Pad) -> void:
		if clock[0] == 0 or clock[0] == LIT_STEPS:
			light.call(clock[0] == 0)
		if clock[0] == BLINK_STEPS:
			then.call()
		clock[0] += pace


func _blink_part(part: Gen4HeartGoldMailboxView.Part, then: Callable, heard: StringName = CHOSEN) -> void:
	_blink(func(lit: bool) -> void: view.light_part(part, lit), then, heard)


# The names.


func _browse(pad: Gen4Pad) -> void:
	if _hear_bar(pad):
		return
	if pad.touched:
		_press(pad)
	elif pad.hit(PokeButton.A):
		_choose(at)
	elif pad.hit(PokeButton.B):
		_choose(CANCEL)
	else:
		_move(pad)


func _press(pad: Gen4Pad) -> void:
	for place: int in CANCEL:
		if pad.touched_in(Rect2i(8 if place % 2 == 0 else 136, place / 2 * 32, 111 if place % 2 == 0 else 108, 32)):
			_point(place)
			_choose(place)
			return


func _hear_bar(pad: Gen4Pad) -> bool:
	for way: int in TURNS.size():
		if pad.touched_in(TURNS[way]):
			_turn(way)
			return true
	if pad.touched_in(LEAVES):
		_point(CANCEL)
		_choose(CANCEL)
		return true
	return false


func _move(pad: Gen4Pad) -> void:
	var to: int = at
	if pad.hit(PokeButton.UP):
		to = _above if at == CANCEL else at - 2 if at >= 2 else at
	elif pad.hit(PokeButton.DOWN):
		to = mini(at + 2, CANCEL)
	elif at != CANCEL and (pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT)):
		to = at - at % 2 + int(pad.hit(PokeButton.RIGHT))
		if to == at:
			_turn(at % 2)
			return
	if to != at:
		if to == CANCEL:
			_above = at
		sound(MOVED)
		_point(to)


func _turn(way: int) -> void:
	var to: int = turned + (1 if way == 1 else -1)
	if to < 0 or to > view.last_page():
		return
	turned = to
	_blink_part(Gen4HeartGoldMailboxView.Part.ON if way == 1 else Gen4HeartGoldMailboxView.Part.BACK, func() -> void:
		view.draw(turned)
		_doing = _browse, MOVED)


func _choose(place: int) -> void:
	if place == CANCEL:
		_blink_part(Gen4HeartGoldMailboxView.Part.CANCEL, leave)
	elif view.slot_at(turned, place) >= 0:
		_from = place
		_slot = view.slot_at(turned, place)
		_blink(func(lit: bool) -> void: view.light_name(place, lit), _ask_what)


# What to do with one.


func _letter() -> Gen4Mail:
	return view.letter_in(_slot)


func _text(entry: Gen4HeartGoldMailboxView.Text) -> String:
	return Gen4Text.filled(view.texts[entry], {0: _letter().writer})


func _ask_what() -> void:
	view.show_cursor(false)
	view.choose(_slot)
	_talk.say(_text(Gen4HeartGoldMailboxView.Text.WHAT))
	_doing = func(_pad: Gen4Pad) -> void: _open_menu()


func _open_menu() -> void:
	_choices.assign([Choice.READ, Choice.CANCEL] if state.party.is_empty() else range(Choice.size()))
	_menu = _make_menu()
	_doing = _hear_menu


func _make_menu() -> RefCounted:
	var names := PackedStringArray()
	for choice: int in _choices:
		names.append(_padded(view.texts[Gen4HeartGoldMailboxView.Text.READ + choice]))
	var out := Gen4HeartGoldTouchList.new(bottom, data, MENU_LAYER, SHORT_MENU_AT if state.party.is_empty() else MENU_AT, MENU_ROW, names)
	sound(out.heard)
	return out


func _padded(text: String) -> String: ## As wide as the buttons are.
	var font: Gen4Font = Gen4Font.of(data, Gen4HeartGoldTouchList.FONT)
	var margin: String = " ".repeat(maxi(MENU_WIDTH - font.text_width(text), 0) / 2 / maxi(font.text_width(" "), 1))
	return margin + text + margin


func _hear_menu(pad: Gen4Pad) -> void:
	var pressed: int = _menu.step(pad)
	if _menu.heard != &"":
		sound(_menu.heard)
	if pressed == Gen4List.NOTHING:
		return
	_menu.close()
	_menu = null
	match Choice.CANCEL if pressed == Gen4List.CANCEL else _choices[pressed]:
		Choice.READ:
			_read()
		Choice.ERASE:
			_talk.ask(_text(Gen4HeartGoldMailboxView.Text.LOSE), func(erases: bool) -> void:
				if erases:
					_erase()
				else:
					_back())
		Choice.GIVE:
			_leave_for(_party.bind({"item": _letter().item(), "from_box": _slot}), func(_answer: Dictionary) -> void: _return())
		_:
			_back()


func _back() -> void: ## To the names.
	_talk.close()
	view.choose(-1)
	view.show_cursor(true)
	view.point(at)
	_doing = _browse


func _read() -> void:
	_talk.close()
	view.show_cursor(true)
	view.name_leave(Gen4HeartGoldMailboxView.Text.CLOSE)
	view.point(CANCEL)
	view.open_letter(_letter())
	_doing = _hear_reader


func _leaves() -> Rect2i:
	return LEAVES


func _hear_reader(pad: Gen4Pad) -> void:
	if pad.touched_in(_leaves()) or pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_blink_part(Gen4HeartGoldMailboxView.Part.CANCEL, func() -> void:
			view.close_letter()
			view.name_leave(Gen4HeartGoldMailboxView.Text.CANCEL)
			_back())


func _leave_for(made: Callable, then: Callable) -> void:
	_doing = Callable()
	fade(0, DARK, FADE, 1, func() -> void: open(made.call(), then))


func _return() -> void:
	_start()
	_appear(_browse)


func _party(how: Dictionary) -> Gen4Page:
	return Gen4PartyPage.for_game(data, state, party_how.merged({"mode": Gen4PartyPage.Mode.GIVE}, true).merged(how, true))


func _writer(how: Dictionary) -> Gen4Page:
	return Gen4MailPage.for_game(data, state, how)


# A letter that is erased leaves its paper, for the bag or for a new one.


func _erase() -> void:
	var paper: int = _letter().item()
	var fits: bool = Gen4Bag.add(data, state, paper)
	Gen4Mail.box(state)[_slot] = ""
	view.count()
	if turned > view.last_page():
		turned = view.last_page()
		_from = 0
	view.draw(turned)
	view.choose(-1)
	view.fade_names(true)
	_talk.tell(view.texts[Gen4HeartGoldMailboxView.Text.ERASED], func() -> void:
		_talk.ask(view.texts[Gen4HeartGoldMailboxView.Text.GIVE_IT], func(gives: bool) -> void:
			if gives:
				_give_paper(paper, fits)
			else:
				_say_where(fits)))


func _say_where(fits: bool) -> void: ## The paper went.
	_talk.tell(view.texts[Gen4HeartGoldMailboxView.Text.IN_BAG if fits else Gen4HeartGoldMailboxView.Text.BAG_FULL], _back)


func _give_paper(paper: int, fits: bool) -> void:
	_leave_for(_party.bind({"item": paper}), func(answer: Dictionary) -> void:
		if answer.get("action", &"") == &"write_mail":
			_write(paper, int(answer["slot"]), fits)
		else:
			_return_unwritten(fits))


func _write(paper: int, mon: int, fits: bool) -> void: ## Both this and the party page take a paper from the bag, as the cartridge's do.
	open(_writer({"item": paper, "slot": mon}), func(answer: Dictionary) -> void:
		if answer.has("letter"):
			Gen4Bag.remove(data, state, paper)
			open(_party({"item": paper, "at": mon, "letter": answer["letter"]}), func(_answer: Dictionary) -> void: _return())
		else:
			_return_unwritten(fits))


func _return_unwritten(fits: bool) -> void:
	_start()
	view.show_cursor(false)
	view.fade_names(true)
	_appear(func(_pad: Gen4Pad) -> void: _say_where(fits))
