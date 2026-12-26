class_name Gen4WordsPage
extends Gen4Page
## The easy chat screen (`applications/easy_chat/main.c`), where a word, two or a whole sentence are put together from
## lists. [param how] is `{"many": int}` and the answer `{"words": Array}`, or both are `{"sentence": Gen4Sentence}`;
## it is `{}` for a player who changed nothing.

enum Part { ENTRY, BUTTONS, KINDS, WORDS }
enum Member { ENTRY, ENTRY_TILES, KINDS, KINDS_TILES, BUTTONS, BUTTONS_TILES, COLOURS, CELLS, SEQUENCES, SPRITES, SPRITE_COLOURS }
enum Choice { CONFIRM, CANCEL }

const ARCHIVES: Dictionary[StringName, StringName] = {&"diamond": &"pmsi", &"platinum": &"pmsi", &"heartgold": &"a/0/7/6"}
const COLOUR_ROWS: int = 14
const FADE: int = 5
const TICKS: int = 2 ## Of what moves, a step.
const QUESTION := Vector2i(23, 15)
const QUESTION_WIDE: int = 8
const QUESTION_X: int = 14
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
const TURNED: StringName = &"SEQ_SE_DP_BUTTON9"
const EMPTY: StringName = &"SEQ_SE_DP_CUSTOM06"

var state: Gen4State
var stage: Gen4Surface ## The screen all is chosen on.
var part: Part = Part.ENTRY
var entry: Gen4WordsEntry
var buttons: Gen4WordsButtons
var groups: Gen4WordsGroups
var list: Gen4WordsList
var panel: Gen4WordsPanel
var _menu: Gen4Menu
var _agreed := Callable() ## Follows a YES.
var _reads: bool = false ## The box says something until a press.
var _moves: Array = [] ## `[ticks, func(tick)]`, one after another; no button is heard meanwhile.
var _tick: int = 0


static func for_game(game_data: GameData, game_state: Gen4State, how: Dictionary) -> Gen4WordsPage:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldWordsPage.new(game_data, game_state, how)
	return Gen4WordsPage.new(game_data, game_state, how)


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary) -> void:
	super(game_data)
	state = game_state
	stage = top
	_build(how)
	for screen: Gen4Surface in [top, bottom]:
		screen.brightness = DARK
		for sprite: Node in screen.get_children().filter(func(child: Node) -> bool: return child is Gen4Sprite):
			(sprite as Gen4Sprite).speed = TICKS
	fade(DARK, 0, FADE)


func _build(how: Dictionary) -> void:
	var cells: Gen4Cells = _cells()
	entry = Gen4WordsEntry.new(data, stage, cells, how, int(state.options.get("frame", 0)))
	buttons = Gen4WordsButtons.new(data, stage, cells)
	groups = Gen4WordsGroups.new(data, stage, cells, Gen4Words.new(data, state))
	list = Gen4WordsList.new(data, stage, cells)
	panel = Gen4WordsPanel.new(data, bottom, entry.texts)


func _cells() -> Gen4Cells: ## The main screen's sprites, whose colours are put with the backgrounds'.
	var archive: StringName = ARCHIVES[Gen4Layout.family(data.id)]
	stage.colours.load(files, archive, Member.COLOURS, 0, COLOUR_ROWS)
	stage.sprite_colours.load(files, archive, Member.SPRITE_COLOURS)
	return Gen4Cells.open(files, archive, Member.SPRITES, Member.CELLS, Member.SEQUENCES)


func step(pad: Gen4Pad) -> void:
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()
	_feel(pad)
	if finished or fading():
		return
	if not _moves.is_empty():
		_go_on()
	elif _agreed.is_valid():
		_hear_answer(pad)
	elif _reads:
		_read(pad)
	else:
		_hear(pad)


func _feel(pad: Gen4Pad) -> void: ## What the pen does whatever else goes on.
	panel.step(pad)


func _hear(pad: Gen4Pad) -> void:
	if _turns(pad):
		_turn_over()
		return
	match part:
		Part.ENTRY:
			_hear_entry(pad)
		Part.BUTTONS:
			_hear_buttons(pad)
		Part.KINDS:
			_hear_kinds(pad)
		Part.WORDS:
			_hear_words(pad)


func _play(moves: Array, then: Callable = Callable()) -> void:
	_tick = 0
	_moves = moves + [[0, func(_tick_of: int) -> void:
		if then.is_valid():
			then.call()]]


func _go_on() -> void:
	var move: Array = _moves[0]
	_tick = mini(_tick + TICKS, move[0])
	if _tick == move[0]:
		_moves.pop_front()
		_tick = 0
		move[1].call(move[0])
	else:
		move[1].call(_tick)


func close() -> void:
	_moves = []
	_agreed = Callable()
	super()


# The two ways to look a word up.


func _turns(pad: Gen4Pad) -> bool:
	return pad.hit(PokeButton.SELECT) or panel.held == 1 - groups.mode


func _turn_over() -> void:
	sound(TURNED)
	groups.turn_over()
	_show_mode()
	if part == Part.WORDS:
		_close_words(func(_ticks: int) -> void: groups.slide(16))
		return
	groups.leave()
	_play([[TICKS, _wait], [16, groups.slide]], groups.point if part == Part.KINDS else Callable())


func _show_mode() -> void:
	panel.press(groups.mode)


func _wait(_ticks: int) -> void:
	pass


# What is said.


func _hear_entry(pad: Gen4Pad) -> void:
	if entry.sentence != null:
		_hear_sentence(pad)
	elif pad.hit(PokeButton.DOWN) or pad.hit(PokeButton.START):
		_go_to_buttons()
	elif pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		_go_to_slot(int(pad.hit(PokeButton.RIGHT)))
	else:
		_hear_choice(pad)


func _hear_sentence(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.UP):
		_go_to_slot(entry.slot - 1)
	elif pad.hit(PokeButton.DOWN) and entry.slot + 1 < entry.places.size():
		_go_to_slot(entry.slot + 1)
	elif pad.hit(PokeButton.DOWN) or pad.hit(PokeButton.START) or pad.hit(PokeButton.A) and entry.places.is_empty():
		_go_to_buttons()
	elif pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		sound(MOVED)
		entry.turn(1 if pad.again(PokeButton.RIGHT) else -1)
		_play([])
	else:
		_hear_choice(pad)


func _hear_choice(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.B):
		sound(MOVED)
		_ask_quit()
	elif pad.hit(PokeButton.A):
		sound(MOVED)
		_open_kinds()


func _go_to_slot(slot: int) -> void:
	if slot >= 0 and slot < entry.places.size() and slot != entry.slot:
		sound(MOVED)
		entry.set_slot(slot)


func _go_to_buttons() -> void:
	sound(MOVED)
	entry.show_cursor(false)
	entry.show_arrows(false)
	buttons.point(Choice.CONFIRM)
	part = Part.BUTTONS
	_play([])


func _hear_buttons(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		sound(MOVED)
		buttons.point(1 - buttons.at)
	elif pad.hit(PokeButton.START):
		sound(MOVED)
		buttons.point(Choice.CONFIRM)
	elif pad.hit(PokeButton.UP):
		sound(MOVED)
		buttons.leave()
		_back_to_entry()
	elif pad.hit(PokeButton.A) and buttons.at == Choice.CONFIRM:
		sound(MOVED)
		_confirm()
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		sound(MOVED)
		_ask_quit()


func _back_to_entry() -> void:
	part = Part.ENTRY
	entry.show_arrows(true)
	entry.show_cursor(true)
	_play([])


# The questions.


func _confirm() -> void:
	if not entry.changed():
		_ask_quit()
	elif entry.complete():
		_ask(Gen4WordsEntry.Text.ANSWER, true, func() -> void: leave(entry.answer(), DARK, FADE))
	else:
		entry.say(Gen4WordsEntry.Text.INCOMPLETE)
		_reads = true


func _read(pad: Gen4Pad) -> void:
	if _goes_on(pad):
		_reads = false
		entry.say(Gen4WordsEntry.Text.CHOOSE)
		_play([])


func _goes_on(pad: Gen4Pad) -> bool:
	return pad.pressed.any(func(button: int) -> bool: return button in PokeButton.DIRECTIONS or button in [PokeButton.A, PokeButton.B])


func _ask_quit() -> void:
	_ask(Gen4WordsEntry.Text.QUIT, false, leave.bind({}, DARK, FADE))


func _ask(text: Gen4WordsEntry.Text, first_yes: bool, agreed: Callable) -> void:
	entry.say(text)
	_stir(false)
	_open_question(first_yes)
	_agreed = agreed
	_play([])


func _open_question(first_yes: bool) -> void:
	_menu = Gen4Menu.open(stage, data, 0, [[entry.texts[Gen4WordsEntry.Text.YES], 1], [entry.texts[Gen4WordsEntry.Text.NO], 0]], QUESTION, QUESTION_WIDE)
	_menu.window.palette = stage.colours
	_menu.window.row = Gen4WordsEntry.BOX_ROW
	_menu.window.colours(1, 2, Gen4WordsEntry.BOX_PAPER)
	_menu.text_x = QUESTION_X
	_menu.at = int(not first_yes)
	_menu.draw()


func _hear_answer(pad: Gen4Pad) -> void:
	var answer: int = _menu.step(pad)
	if _menu.heard:
		sound(MOVED)
	if answer != Gen4Menu.NOTHING:
		_answer(answer == 1)


func _answer(yes: bool) -> void: ## The question stays on a screen that gets dark.
	var agreed: Callable = _agreed
	_agreed = Callable()
	if yes:
		agreed.call()
		return
	_close_question()
	entry.say(Gen4WordsEntry.Text.CHOOSE)
	_stir(true)
	_play([])


func _close_question() -> void:
	_menu.close()


func _stir(moves: bool) -> void: ## The cursor of what a question is asked about.
	if part == Part.BUTTONS:
		buttons.stir(moves)
	else:
		entry.stir(moves)


# The kinds of words.


func _open_kinds() -> void:
	entry.stir(false)
	entry.show_arrows(false)
	groups.at = 0
	part = Part.KINDS
	_play([[16, groups.light_up], [6, groups.rise]], func() -> void:
		buttons.make_way(true)
		groups.point())


func _close_kinds() -> void:
	sound(MOVED)
	buttons.make_way(false)
	groups.leave()
	_play([[6, groups.sink], [16, groups.darken]], _back_to_entry)


func _hear_kinds(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.B) or pad.hit(PokeButton.A) and groups.at == Gen4WordsGroups.CANCEL:
		_close_kinds()
	elif pad.hit(PokeButton.A):
		_choose_kind()
	elif groups.move(pad):
		sound(MOVED)
		groups.point()


func _choose_kind() -> void:
	var words: PackedInt32Array = groups.words()
	if words.is_empty():
		sound(EMPTY)
		return
	sound(MOVED)
	part = Part.WORDS
	groups.leave()
	list.open(words)
	_play([[12, groups.fade_out], [12, list.fade_in]], _point_at_words)


# The words of one.


func _hear_words(pad: Gen4Pad) -> void:
	var way: int = _page_turned()
	var done: Gen4WordsList.Step = list.move(pad) if way == 0 else list.turn_page(way)
	if done == Gen4WordsList.Step.MOVED:
		sound(MOVED)
		list.point()
	elif done == Gen4WordsList.Step.SCROLLED:
		_scroll_words()
	elif pad.hit(PokeButton.B):
		sound(MOVED)
		_show_mode()
		_close_words(_wait)
	elif pad.hit(PokeButton.A):
		_choose_word()


func _page_turned() -> int: ## 1 or -1 for a page the pen turns.
	return {Gen4WordsPanel.Press.UP: -1, Gen4WordsPanel.Press.DOWN: 1}.get(panel.held, 0)


func _point_at_words() -> void:
	list.point()
	panel.show_pages(list.above(), list.below())


func _scroll_words() -> void:
	sound(MOVED)
	_play([[list.slide_ticks(), list.slide]], _point_at_words)


func _leave_words() -> void:
	list.leave()
	panel.show_pages(false, false)


func _close_words(hidden: Callable) -> void: ## Back to the kinds; [param hidden] is called with a tick, while neither are seen.
	part = Part.KINDS
	_leave_words()
	_play([[TICKS, _wait], [12, list.fade_out], [TICKS, hidden], [12, groups.fade_in]], groups.point)


func _choose_word() -> void:
	sound(MOVED)
	entry.put(list.word())
	buttons.make_way(false)
	_leave_words()
	_play([[12, list.fade_out], [TICKS, func(_ticks: int) -> void: groups.sink(6)], [12, groups.fade_in], [16, groups.darken]], func() -> void:
		entry.draw()
		_back_to_entry())
