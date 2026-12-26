class_name Gen4VoltorbFlipPage
extends Gen4Page

## Voltorb Flip, the game of the Game Corners of HeartGold and SoulSilver, from its menu to the last round played
## (`voltorb_flip.c` and `voltorb_flip_tasks.c`). What is won goes straight into the Coin Case.

signal stepped
enum Task { CHECK, ROUND, MENU, INFO, HOW, HINT, MEMO, BOARD, LISTEN, FLIP, WON, PAY, REVEAL, MARK_PEN, MARK_BUTTONS, QUIT, LEAVE }
enum Entry {
	FULL = 14, FIRST_PLAY, PLAY_AGAIN, PLAY, INFO, LEAVE, WHICH_INFO, HOW, HINT, MEMO, RETURN, HOW_TOLD, HINT_TOLD, MEMO_TOLD,
	TENSE = 29, FIRST_COINS, COINS, NO_COINS, CLEARED, ASK_QUIT, ASK_QUIT_EMPTY = 37, RECEIVED = 40, UP, MORE, DOWN,
}
const SCORE: int = 6 ## `SCORE_EVENT_VOLTORB_FLIP`
const SCENE: int = 70
const SCENE_AWARD: int = 64
const IRIS: int = 20 ## The upper screen's change to a lesson and back.
const IRIS_STEPS: int = 4
const BOX := Rect2i(2, 19, 27, 4)
const REMARK_BOX := Rect2i(2, 21, 27, 2)
const MENU_ROW: int = 11
const MENU_WIDE: int = 13
const MENU_END := Vector2i(17, 17) ## Where it stands on the text box.
const ANSWERS := Vector2i(25, 10)
const ANSWERS_TILE: int = 31
const ANSWERS_ROW: int = 9
const COINS_A_SOUND: int = 4
const DAY := Gen4VoltorbFlipView.Dark.ALL

var game: Gen4VoltorbFlip
var state: Gen4State
var _view: Gen4VoltorbFlipView
var _cursor: Gen4VoltorbFlipCursor
var _pad: Gen4Pad
var _box: Gen4Window
var _printer: Gen4Printer
var _played: bool = false
var _cheered: bool = false ## The first time a level was gained.
var _shown_payout: int = 0


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	game = Gen4VoltorbFlip.new(files.member(Gen4VoltorbFlip.TABLE))
	_view = Gen4VoltorbFlipView.new(data, top, bottom, state.player_name)
	_view.show_coins(Gen4VoltorbFlipView.Purse.OWN, state.coins)
	_view.show_lines(game)
	_cursor = Gen4VoltorbFlipCursor.new(_view.hand, _view.picker)
	_scene(SCENE)
	Gen4FieldRecords.score(state, Gen4Layout.family(data.id), SCORE)
	fade(DARK, 0, 6, 1, _run)


func step(pad: Gen4Pad) -> void:
	_pad = pad
	top.step_sprites()
	bottom.step_sprites()
	stepped.emit()
	if _printer != null and not _printer.done:
		_printer.step(pad)
	_view.step_shade()


func _run() -> void:
	var next: Task = Task.CHECK
	while next != Task.LEAVE:
		await stepped
		next = await _do(next)
		await stepped
	leave()


func _do(task: Task) -> Task:
	match task:
		Task.CHECK: return await _check()
		Task.ROUND: return await _begin_round()
		Task.MENU: return await _choose_task()
		Task.INFO: return await _choose_lesson()
		Task.HOW, Task.HINT, Task.MEMO: return await _teach(task - Task.HOW)
		Task.BOARD: return _show_board()
		Task.LISTEN: return await _listen()
		Task.FLIP: return await _flip(_cursor.at)
		Task.WON: return await _win()
		Task.PAY: return await _pay()
		Task.REVEAL: return await _reveal()
		Task.MARK_PEN, Task.MARK_BUTTONS: return await _mark(task == Task.MARK_BUTTONS)
	return await _ask_quit()


# --- Texts, menus and sounds -----------------------------------------------------------------------------------

func _scene(number: int) -> void:
	sounds.append({"kind": "scene", "scene": number})


func _fanfare(id: StringName) -> void:
	sounds.append({"kind": "fanfare", "id": id})


func _any_press() -> bool:
	return _pad.touched or not _pad.pressed.is_empty()


func _say(entry: Entry, slots: Dictionary = {}) -> void:
	_open_box(BOX)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(data.gen4_text(Gen4VoltorbFlipView.BANK)[entry], slots))
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]


func _said() -> void:
	while not _printer.done:
		await stepped


func _tell(entry: Entry, slots: Dictionary = {}) -> void:
	_view.darken(DAY)
	_say(entry, slots)
	await stepped
	await _said()


func _remark(entry: Entry, slots: Dictionary = {}) -> void: ## All at once, in the low box.
	_open_box(REMARK_BOX)
	_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(data.gen4_text(Gen4VoltorbFlipView.BANK)[entry], slots))


func _open_box(tiles: Rect2i) -> void:
	_close_box()
	_box = bottom.window(Gen4VoltorbFlipView.TALK, tiles, Gen4VoltorbFlipView.WORDS_ROW)
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)


func _close_box() -> void:
	if _box != null:
		_box.free()
		_box = null


func _choose(first: Entry, last: Entry) -> int: ## The row, or [constant Gen4List.CANCEL].
	var rows: PackedStringArray = data.gen4_text(Gen4VoltorbFlipView.BANK).slice(first, last + 1)
	var list := Gen4HeartGoldTouchList.new(bottom, data, Gen4VoltorbFlipView.TALK, MENU_END - Vector2i(0, rows.size() * Gen4HeartGoldTouchList.APART), MENU_ROW, rows, MENU_WIDE)
	sound(list.heard)
	var chosen: int = list.step(_pad)
	while chosen == Gen4List.NOTHING:
		if list.heard != &"":
			sound(list.heard)
		await stepped
		chosen = list.step(_pad)
	if list.heard != &"":
		sound(list.heard)
	list.close()
	return chosen


# --- Between two rounds ----------------------------------------------------------------------------------------

func _check() -> Task:
	if state.coins < Gen4VoltorbFlip.MOST_COINS:
		return Task.ROUND
	_say(Entry.FULL)
	await _said()
	return Task.LEAVE


func _begin_round() -> Task:
	game.deal(state.random)
	if _played:
		await _tell_level(game.gained())
	await stepped
	_close_box()
	_scene(SCENE)
	return Task.MENU


func _tell_level(gained: int) -> void:
	_view.show_level(game.level)
	_scene(SCENE_AWARD)
	if gained == 0:
		return
	_view.darken(DAY)
	_say(Entry.UP if gained > 0 else Entry.DOWN, {0: game.level})
	sound(&"SEQ_SE_GS_SLOT01" if gained > 0 else &"SEQ_SE_GS_SLOT03")
	await _said()
	if gained > 0 and not _cheered:
		_cheered = true
		await _tell(Entry.MORE)


func _choose_task() -> Task:
	await _tell(Entry.PLAY_AGAIN if _played else Entry.FIRST_PLAY, {0: game.level})
	await stepped
	match await _choose(Entry.PLAY, Entry.LEAVE):
		0:
			_view.lighten(DAY)
			return Task.BOARD
		1: return Task.INFO
	return Task.LEAVE


func _choose_lesson() -> Task:
	await _tell(Entry.WHICH_INFO)
	await stepped
	var chosen: int = await _choose(Entry.HOW, Entry.RETURN)
	return Task.HOW + chosen as Task if chosen >= 0 and chosen < Gen4VoltorbFlipView.LESSONS.size() else Task.MENU


func _teach(lesson: int) -> Task:
	await _change_top(_view.show_lesson.bind(lesson))
	await stepped
	await _tell(Entry.HOW_TOLD + lesson as Entry)
	await stepped
	await _change_top(_show_counts)
	return Task.INFO


func _change_top(change: Callable) -> void:
	for out: bool in [true, false]:
		wipe(out, IRIS, IRIS_STEPS, 1, false, Callable(), [top] as Array[Gen4Surface])
		await stepped
		while fading() and _fade_step + 1 < _fade_end:
			await stepped
		if out:
			change.call()


func _show_counts() -> void:
	_view.show_counts()
	_show_payout(game.payout)
	_view.show_coins(Gen4VoltorbFlipView.Purse.OWN, state.coins)


func _show_payout(coins: int) -> void:
	_shown_payout = coins
	_view.show_coins(Gen4VoltorbFlipView.Purse.ROUND, coins)


# --- The board -------------------------------------------------------------------------------------------------

func _show_board() -> Task:
	_close_box()
	_view.show_lines(game)
	_cursor.show(true)
	return Task.LISTEN


func _hear() -> Gen4VoltorbFlipCursor.Asked:
	var out: Gen4VoltorbFlipCursor.Asked = _cursor.hear(_pad)
	if _cursor.heard != &"":
		sound(_cursor.heard)
	return out


func _listen() -> Task:
	var next: Task = Task.LISTEN
	while next == Task.LISTEN:
		match _hear():
			Gen4VoltorbFlipCursor.Asked.CARD:
				if game.flipped[_cursor.at] == 0:
					next = Task.FLIP
				else:
					sound(&"SEQ_SE_DP_BOX03")
			Gen4VoltorbFlipCursor.Asked.MEMO:
				sound(&"SEQ_SE_DP_SELECT")
				_view.press_memo()
				next = Task.MARK_PEN if _cursor.by_pen else Task.MARK_BUTTONS
			Gen4VoltorbFlipCursor.Asked.QUIT, Gen4VoltorbFlipCursor.Asked.BACK:
				next = _press_quit()
		await stepped
	while _view.pressed():
		await stepped
	return next


func _press_quit() -> Task:
	sound(&"SEQ_SE_DP_DECIDE")
	_view.press_quit()
	return Task.QUIT


func _turn(how: Gen4VoltorbFlipView.Turn, card: int = 0) -> void: ## `VFCardFlipAnim_Play` until it is done.
	_view.turn(how, card)
	if how != Gen4VoltorbFlipView.Turn.CLEAR:
		sound(Gen4VoltorbFlipView.TURN_SOUND)
	if how != Gen4VoltorbFlipView.Turn.ONE:
		await stepped
	while not _view.step_turn(game):
		_hear_turn()
		await stepped
	_hear_turn()


func _hear_turn() -> void:
	if _view.heard != &"":
		sound(_view.heard)


func _flip(card: int) -> Task:
	if game.tense(card):
		_remark(Entry.TENSE)
		_fanfare(&"SEQ_ME_CARDGAME1")
	await stepped
	while playing(&"fanfare"):
		await stepped
	await stepped
	await _turn(Gen4VoltorbFlipView.Turn.ONE, card)
	await stepped
	var before: int = game.payout
	var lost: bool = game.cards[card] == Gen4VoltorbFlip.Card.VOLTORB
	game.flip(card)
	_view.burst(card, lost)
	if lost:
		await _lose()
	elif before == 0 or game.cards[card] != Gen4VoltorbFlip.Card.ONE:
		_remark(Entry.FIRST_COINS if before == 0 else Entry.COINS, {0: game.cards[card], 1: game.payout})
		await _count_up()
	_close_box()
	return Task.REVEAL if lost else Task.WON if game.cleared() else Task.LISTEN


func _quiet() -> void:
	await stepped
	while playing(&"effect"):
		await stepped
	await stepped


func _lose() -> void:
	sound(&"SEQ_SE_GS_COIN_HAZURE")
	await _quiet()
	_fanfare(&"SEQ_ME_CARDGAME2")
	_remark(Entry.NO_COINS)
	_show_payout(0)
	game.outcome = Gen4VoltorbFlip.Outcome.LOST
	await stepped
	while playing(&"fanfare"):
		await stepped


func _count_up() -> void: ## `VoltorbFlip_AddCoinsToPayout`, then a press.
	await _quiet()
	while _shown_payout < game.payout or _any_press():
		if _any_press():
			_show_payout(game.payout)
		else:
			if _shown_payout % COINS_A_SOUND == 0:
				sound(&"SEQ_SE_GS_OKOZUKAI")
			_show_payout(_shown_payout + 1)
		await stepped
	sound(&"SEQ_SE_GS_OKOZUKAI")
	await stepped
	while not _any_press():
		await stepped


func _win() -> Task:
	_say(Entry.CLEARED)
	_view.darken(DAY)
	_fanfare(&"SEQ_ME_MUSHITORI3")
	while playing(&"fanfare") or not _printer.done:
		await stepped
	game.outcome = Gen4VoltorbFlip.Outcome.WON
	return Task.PAY


func _pay() -> Task:
	_say(Entry.RECEIVED, {0: game.payout, 1: state.player_name})
	_view.darken(DAY)
	_scene(SCENE_AWARD)
	sound(&"SEQ_SE_GS_COIN_PAYOUT_ONE")
	while _pay_coins():
		await stepped
	sound(&"SEQ_SE_GS_COIN_PAYOUT_LAST")
	await stepped
	while playing(&"effect") or not _printer.done:
		await stepped
	_scene(SCENE)
	_close_box()
	_view.lighten(DAY)
	return Task.REVEAL


func _pay_coins() -> bool: ## One coin, or all there are at a press. Whether there may be more.
	var all: bool = _any_press() or state.coins >= Gen4VoltorbFlip.MOST_COINS
	if game.payout == 0 and not all:
		return false
	var coins: int = game.payout if all else 1
	if not all and game.payout % COINS_A_SOUND == 0:
		sound(&"SEQ_SE_GS_COIN_PAYOUT_ONE")
	game.payout -= coins
	state.coins = mini(state.coins + coins, Gen4VoltorbFlip.MOST_COINS)
	_show_payout(game.payout)
	_view.show_coins(Gen4VoltorbFlipView.Purse.OWN, state.coins)
	return not all


func _reveal() -> Task:
	await _turn(Gen4VoltorbFlipView.Turn.REVEAL)
	await stepped
	while not _any_press():
		await stepped
	await _turn(Gen4VoltorbFlipView.Turn.CLEAR)
	game.finish()
	_cursor.show(false)
	_show_payout(0)
	_view.show_coins(Gen4VoltorbFlipView.Purse.OWN, state.coins)
	_view.show_lines(game)
	_played = true
	return Task.CHECK


# --- The memo and the way out ----------------------------------------------------------------------------------

func _mark(with_buttons: bool) -> Task:
	if with_buttons:
		_view.darken(Gen4VoltorbFlipView.Dark.GROUND)
		_cursor.mark_with_buttons(true)
	if not _cursor.memo_open:
		_cursor.open_memo(true)
		_view.open_memo(true)
		sound(&"SEQ_SE_DP_CARD2")
		await stepped
		while _view.memo_moves():
			await stepped
	await stepped
	var next: Task = Task.MARK_BUTTONS if with_buttons else Task.MARK_PEN
	var now: Task = next
	while next == now:
		next = _hear_marks(now)
		await stepped
	_show_panel(with_buttons)
	while _view.pressed():
		await stepped
	if with_buttons:
		_cursor.mark_with_buttons(false)
		_view.lighten(Gen4VoltorbFlipView.Dark.GROUND)
	await stepped
	if next == Task.LISTEN or next == Task.QUIT:
		await _close_memo()
	return next


func _hear_marks(now: Task) -> Task: ## The next task, or [param now] to go on.
	match _hear():
		Gen4VoltorbFlipCursor.Asked.CARD:
			sound(&"SEQ_SE_DP_SELECT")
			return now if _cursor.by_pen else Task.MARK_BUTTONS
		Gen4VoltorbFlipCursor.Asked.MARK:
			_toggle(_cursor.at, _cursor.mark)
		Gen4VoltorbFlipCursor.Asked.BACK:
			if now == Task.MARK_BUTTONS:
				sound(&"SEQ_SE_DP_BUTTON3")
				_view.press_back()
				return Task.MARK_PEN
			return _press_memo()
		Gen4VoltorbFlipCursor.Asked.MEMO:
			return _press_memo()
		Gen4VoltorbFlipCursor.Asked.QUIT:
			return _press_quit()
		_:
			_show_panel(now == Task.MARK_BUTTONS)
	return now


func _press_memo() -> Task:
	sound(&"SEQ_SE_DP_SELECT")
	_view.press_memo()
	return Task.LISTEN


func _show_panel(with_buttons: bool) -> void:
	_view.show_panel_marks(game if _cursor.on_card() else null, _cursor.at, with_buttons)


func _toggle(card: int, mark: int) -> void:
	if game.flipped[card] != 0:
		sound(&"SEQ_SE_DP_BOX03")
		return
	sound(&"SEQ_SE_DP_BOX01")
	_view.show_mark(card, mark, game.toggle(card, mark))


func _close_memo() -> void:
	_cursor.open_memo(false)
	_view.open_memo(false)
	sound(&"SEQ_SE_DP_CARD2")
	await stepped
	while _view.memo_moves():
		await stepped
	_view.put_memo_away()


func _ask_quit() -> Task:
	await _tell(Entry.ASK_QUIT if game.payout > 0 else Entry.ASK_QUIT_EMPTY, {0: game.payout})
	await stepped
	var prompt := Gen4YesNoPrompt.new(bottom, data, Gen4VoltorbFlipView.TALK, ANSWERS, ANSWERS_TILE, ANSWERS_ROW)
	var said: int = prompt.step(_pad)
	while said == Gen4List.NOTHING:
		if prompt.heard != &"":
			sound(prompt.heard)
		await stepped
		said = prompt.step(_pad)
	prompt.close()
	if said == Gen4YesNoPrompt.YES:
		game.outcome = Gen4VoltorbFlip.Outcome.QUIT
		if game.payout > 0:
			return Task.PAY
	_close_box()
	_view.lighten(DAY)
	return Task.REVEAL if said == Gen4YesNoPrompt.YES else Task.LISTEN
