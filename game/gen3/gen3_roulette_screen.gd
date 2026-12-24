class_name Gen3RouletteScreen
extends Gen3CornerGame # Mauville's roulette, roulette.c on Ruby, Sapphire and Emerald: bets, throws, payouts and the board's rounds of six.

const FADE: int = 17 # `BeginHardwarePaletteFade`'s sixteen steps and its last.
const SLIDE: int = 32
const START_X: int = -60 # The wheel's place while the grid is up.
const FREEZE_X: int = 104 # Past here the multiplier stays behind.
const BETTING_DELAY: int = 2
const BLINK: Array[int] = [30, 60]
const HIT_WAIT: int = 60
const FLASHES: Array[int] = [61, 121] # After a loss and a win.
const FLASH_HALF: int = 8
const RESULT_WAIT: int = 30
const LEAVE_WAIT: int = 60
const COIN_FRAMES: int = 3
const LOSS_FRAMES: int = 21 # `SE_FAILURE`'s length, which `IsSEPlaying` waits out.
const STAT_WINS: int = 29 # `GAME_STAT_CONSECUTIVE_ROULETTE_WINS`.
const OUTER_EDGES: int = 1 << 12
const ICON_FLASH: int = 13
const ICON_FLASHES: int = 7 << ICON_FLASH
const FLASH_KINDS: int = 13
const FOREVER: int = -1
const DIRECTIONS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const YES_NO := Vector2i(21, 9)

var board: Gen3RouletteBoard
var wheel: Gen3RouletteWheel
var view: Gen3RouletteView
var coins: int
var _assets: Gen3Assets
var _flash: Gen3PaletteFlash
var _selection: int = 0
var _in_round: int = 0 # Balls thrown since the board was cleared, and since the player sat down.
var _thrown: int = 0
var _pays: int = 0
var _won: bool = false
var _streak: int = 0
var _square: int = 0
var _owed: int = 0
var _spinning: bool = true
var _text: String = "controls"
var _menu: Gen3SceneMenu
var _next: StringName # What [method _hold] waits for.
var _delay: int = FOREVER
var _by_key: bool = false


func _init(game_data: GameData, event_data: Gen3EventData, options: Dictionary = {}) -> void:
	super(game_data, event_data, options)
	_assets = data.gen3_assets(&"roulette")
	board = Gen3RouletteBoard.new(_assets, events.var_get(Gen3ScriptHost.VAR_0X8004))
	board.hour = int(options.get("hour", Gen3Clock.local(events)["hours"]))
	board.friends = Gen3RouletteBoard.friends_in(events.party)
	wheel = Gen3RouletteWheel.new(board, _assets.bytes("sines"), events.random)
	wheel.offset.x = START_X
	view = Gen3RouletteView.new(self, _assets, board, wheel)
	_flash = view.flash()
	for kind: int in FLASH_KINDS:
		_flash.add(kind, _assets.bytes("slot_flashes").slice(kind * Gen3PaletteFlash.ROW_BYTES))
	coins = events.bag.coins
	view.credit = coins
	shade = 16
	_to(&"_open")


func _step() -> void: # `CB2_Roulette`.
	call(_step_now)
	if _spinning:
		wheel.spin()
	wheel.step()
	sounds.append_array(wheel.sounds)
	wheel.sounds.clear()
	_flash.step()


func _open() -> void: # `Task_StartPlaying`.
	_wait += 1
	shade = maxi(16 - _wait, 0)
	if _wait > FADE:
		_clear_board()
		_after(&"_continue")


func _after(step: StringName, frames: int = FOREVER, by_key: bool = true) -> void: # `StartTaskAfterDelayOrInput`.
	_next = step
	_delay = frames
	_by_key = by_key
	_to(&"_hold")


func _hold() -> void:
	if _delay == 0 or (_by_key and _confirmed()):
		if _by_key:
			sound("select")
		_to(_next)
	elif _delay > 0:
		_delay -= 1


func _confirmed() -> bool:
	return hit(PokeButton.A) or hit(PokeButton.B)


func _clear_board() -> void:
	_in_round = 0
	wheel.settle()
	board.bet = 0
	board.clear()
	view.show_balls()
	wheel.clear()
	view.light(0)
	view.balls_left = Gen3RouletteBoard.BALLS
	view.hidden_slots.clear()


func _continue() -> void:
	_text = ""
	_to(&"_choose_first")


func _choose_first() -> void:
	_selection = board.first_empty()
	wheel.settle()
	board.bet = 0
	_point()
	_flash_selection()
	_to(&"_take_bets")


func _point() -> void:
	view.light(_selection)
	view.pay_row = board.pay_row(_selection)


func _take_bets() -> void: # `Task_StartHandleBetGridInput`.
	view.outlined = _selection
	wheel.pace(BETTING_DELAY)
	_to(&"_bet")


func _bet() -> void: # `Task_HandleBetGridInput`.
	if _moved():
		_point()
		view.outlined = _selection
		_wait = 0
		sound("select")
		_stop_flashes()
		_flash_selection()
		view.header = _selection if _selection <= Gen3RouletteBoard.LAST_COLUMN and not board.taken(_selection) else 0
	if _wait == 0:
		view.outlined = _selection
	elif _wait == BLINK[0]:
		view.outlined = 0
	_wait = (_wait + 1) % BLINK[1]
	if hit(PokeButton.A):
		if board.taken(_selection):
			effect("refuse")
		else:
			effect("bet")
			_to(&"_place")


func _moved() -> bool: # Every direction pressed must lead somewhere.
	var moved: bool = false
	for direction: int in DIRECTIONS.size():
		if hit(DIRECTIONS[direction]):
			var to: int = Gen3RouletteBoard.moved(_selection, direction)
			if to == _selection:
				return false
			_selection = to
			moved = true
	return moved


func _place() -> void: # `Task_PlaceBet`.
	board.bet = _selection
	_pays = board.pays(_selection)
	view.pay_row = board.pay_row(_selection)
	_hold_coins(coins - board.wager)
	_to(&"_start_spin")


func _hold_coins(amount: int) -> void:
	coins = clampi(amount, 0, Gen3Bag.MAX_COINS)
	view.credit = coins


func _start_spin() -> void:
	count_use("roulette")
	view.outlined = 0
	wheel.pace(1 if board.wager == 1 else 0)
	_to(&"_slide_off")


func _slide_off() -> void: # `Task_SlideGridOffscreen`.
	if _wait == SLIDE:
		view.hide_icons()
		view.covered.clear()
		_to(&"_aim")
		return
	_slide(1)
	if view.grid_x < FREEZE_X:
		view.multiplier_x = view.grid_x


func _slide(way: int) -> void:
	_wait += 1
	if _wait < SLIDE - 2:
		wheel.offset.x += 2 * way
	view.grid_x += 4 * way


func _aim() -> void:
	wheel.aim(_in_round, _thrown)
	_to(&"_roll")


func _roll() -> void:
	wheel.roll()
	_in_round += 1
	_thrown += 1
	view.balls_left = Gen3RouletteBoard.BALLS - _in_round
	_to(&"_watch")


func _watch() -> void: # `Task_RecordBallHit`.
	if wheel.state == Gen3RouletteWheel.Ball.ROLLING:
		return
	if wheel.stuck:
		if wheel.freed:
			wheel.settle()
		return
	if _wait == 0:
		_square = board.record(wheel.slot)
		_won = board.wins(_square)
		if _won:
			_flash.start(OUTER_EDGES)
	if _wait <= HIT_WAIT:
		_wait = HIT_WAIT + 1 if hit(PokeButton.A) else _wait + 1
		return
	view.light(board.bet)
	_cover_square(true)
	_to(&"_slide_on")


func _cover_square(open: bool) -> void: # The square just hit, before its ball lies on it or after.
	view.show_icons(_square if open else 0)
	view.show_balls(_in_round - 1 if open else -1)


func _slide_on() -> void: # `Task_SlideGridOnscreen`.
	if _wait == SLIDE:
		view.cursor = _square
		_to(&"_flash_ball")
		_wait = FLASHES[int(_won)]
		return
	_slide(-1)
	if view.grid_x <= FREEZE_X:
		view.multiplier_x = view.grid_x


func _flash_ball() -> void: # `Task_FlashBallOnWinningSquare`.
	_wait -= 1
	if _wait <= 0:
		_after(&"_tell", RESULT_WAIT, false)
	elif _wait % FLASH_HALF == 0:
		_cover_square(_wait % (FLASH_HALF * 2) == 0)


func _tell() -> void: # `Task_PrintSpinResult`.
	if not _won:
		_text = "nothing"
		effect("lose")
	else:
		var jackpot: bool = _pays == Gen3RouletteBoard.JACKPOT
		_text = "jackpot" if jackpot else "hit"
		jingle(_text if jackpot else "win")
	_to(&"_heard")


func _heard() -> void: # `Task_TryIncrementWins`.
	_wait += 1
	if _won and not ringing():
		_streak += 1
		events.stats[STAT_WINS] = maxi(int(events.stats.get(STAT_WINS, 0)), _streak)
		_after(&"_tell_winnings")
	elif not _won and _wait > LOSS_FRAMES:
		_streak = 0
		_after(&"_end_turn")


func _tell_winnings() -> void: # `Task_PrintPayout`.
	_text = "winnings"
	_owed = board.wager * _pays
	_to(&"_pay")


func _pay() -> void: # `Task_GivePayout`: a coin every four frames, as many as the case takes.
	if _wait == 0:
		_hold_coins(coins + 1)
		effect("coin")
		_owed = 0 if coins >= Gen3Bag.MAX_COINS else _owed - 1
	elif _wait == COIN_FRAMES:
		sounds.append({"kind": "stop", "id": SONGS[engine]["coin"]})
	_wait = (_wait + 1) % (COIN_FRAMES + 1)
	if _owed == 0:
		_after(&"_end_turn")


func _end_turn() -> void:
	_stop_flashes()
	view.hidden_slots.append(board.slot_of(_square))
	_to(&"_ask_next")


func _ask_next() -> void: # `Task_TryPrintEndTurnMsg`.
	board.bet = 0
	view.light(0)
	view.cursor = 0
	view.header = 0
	if coins < board.wager:
		_text = "no_coins"
		_after(&"_stop", LEAVE_WAIT)
	elif _in_round == Gen3RouletteBoard.BALLS:
		_text = "cleared"
		_after(&"_new_round")
	else:
		_offer_more()


func _new_round() -> void:
	_clear_board()
	_offer_more()


func _offer_more() -> void:
	if coins == Gen3Bag.MAX_COINS:
		_text = "full"
		_after(&"_ask")
	else:
		_to(&"_ask")


func _ask() -> void: # `Task_AskKeepPlaying`.
	_text = "again"
	_menu = Gen3SceneMenu.yes_no(self, YES_NO, {"frame": _frame_index})
	_to(&"_answer")


func _answer() -> void:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return
	_menu = null
	if choice == 0:
		_continue()
	else:
		if choice == Gen3SceneMenu.CANCEL:
			sound("select")
		_stop()


func _stop() -> void: # `ExitRoulette`.
	_spinning = false
	_stop_flashes()
	events.bag.coins = coins
	events.var_set(Gen3ScriptHost.VAR_0X8004, int(coins < board.wager))
	_to(&"_leave")


func _leave() -> void:
	_wait += 1
	shade = mini(_wait, 16)
	if _wait > FADE:
		finish()


func _stop_flashes() -> void:
	_flash.stop()
	for kind: int in Gen3RouletteBoard.COLORS:
		_flash.drop(ICON_FLASH + kind)


func _flash_selection() -> void: # `FlashSelectionOnWheel`: a square's slot and icon, a column's icons, or a row's slots.
	var row: int = _selection / Gen3RouletteBoard.ROW
	if _selection % Gen3RouletteBoard.ROW == 0:
		var flags: int = 0
		for square: int in range(_selection + 1, _selection + Gen3RouletteBoard.ROW):
			flags |= 0 if board.taken(square) else board.flashes(square)
		_flash.start(flags & ~(1 << ICON_FLASH))
	elif row > 0:
		if not board.taken(_selection):
			_flash_icon(0, row - 1)
			_flash.start(board.flashes(_selection))
	else:
		_flash_column()


func _flash_column() -> void: # Its last open square alone lights its slot too.
	var open: Array = range(_selection + Gen3RouletteBoard.ROW, Gen3RouletteBoard.LAST_ROW + _selection + 1, Gen3RouletteBoard.ROW).filter(func(square: int) -> bool: return not board.taken(square))
	for square: int in open:
		var row: int = square / Gen3RouletteBoard.ROW - 1
		_flash_icon(row, row)
	_flash.start(board.flashes(_selection) | (board.flashes(open[0]) if open.size() == 1 else 0))


func _flash_icon(kind: int, row: int) -> void:
	var settings: PackedByteArray = _assets.bytes("icon_flashes").slice(row * Gen3PaletteFlash.ROW_BYTES)
	_flash.add(ICON_FLASH + kind, settings, Gen3RouletteView.icon_colors(_selection) - Gen3RouletteView.SPRITE_COLORS)


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_flash.shown[0]))
	view.draw(canvas)
	if not _text.is_empty():
		var codes: PackedByteArray = _assets.bytes(_text)
		notice(canvas, filled(codes, {STR_VAR_1: str(board.wager * _pays)}) if _text == "winnings" else codes, NOTICES[engine])
	if _menu != null:
		_menu.draw(canvas)
	return shaded(canvas)
