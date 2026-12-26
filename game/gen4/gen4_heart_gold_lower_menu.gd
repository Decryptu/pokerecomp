class_name Gen4HeartGoldLowerMenu
extends RefCounted

## What HeartGold's lower screen shows while walking (`overlay_27`): the START menu's board, closed or
## open, and the buttons beside it, all of which the pen presses. [Gen4HeartGoldStartMenu] takes the
## board over while the menu is open. Scripts turn it into the screen of [Gen4HeartGoldLowerMenuChoice],
## and SAVE into that of [Gen4HeartGoldLowerMenuSave]; the Dowsing Machine has one of its own.

enum Screen { BOARD, CHOICES, SAVE, DOWSING }

const SWITCH: int = 2 ## Steps the screen takes to go dark, and to come back as another.
const RESTING: Array[Gen4FieldPlayer.Arrival] = [Gen4FieldPlayer.Arrival.NONE, Gen4FieldPlayer.Arrival.END]

const BALLS: Dictionary = { ## The item shown in each kind of menu that counts balls, and where the field keeps how many.
	Gen4HeartGoldStartMenuRules.Kind.SAFARI: [5, "safari_balls"], Gen4HeartGoldStartMenuRules.Kind.CONTEST: [499, "sport_balls"],
	Gen4HeartGoldStartMenuRules.Kind.PARK: [500, "park_balls"],
}

var screen: Screen = Screen.BOARD
var panel: Gen4HeartGoldLowerMenuPanel
var buttons: Gen4HeartGoldLowerMenuButtons
var choice: Gen4HeartGoldLowerMenuChoice
var saver: Gen4HeartGoldLowerMenuSave
var dowser: Gen4HeartGoldDowsingMachine
var chosen: StringName = &"" ## Touched on the closed board: the menu opens on it and chooses it at once.
var _page_ref: WeakRef
var _shown: Array[StringName] = [] ## What the board was last filled with.
var _is_open: bool = false
var _clear: bool = false ## Stays as it is until the player may walk: a button was just used, or a page left by pen.
var _pressing: bool = false ## The pen came down on the A button.
var _wanted: Screen = Screen.BOARD
var _dark: int = 0 ## Up to [constant SWITCH].
var _question := Callable() ## Asked once the screen for it is there.
var _once_back := Callable() ## Called once the board is there again.
var _borrowed: bool = false ## A question the scripts did not turn the screen for: it goes back by itself.


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)
	_make()


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func _make() -> void: ## What is on the screen now shown.
	var page: Gen4FieldPage = _page()
	page.bottom.clear()
	_shown = []
	if screen == Screen.CHOICES:
		_clear = false
		choice = Gen4HeartGoldLowerMenuChoice.new(page)
		return
	if screen == Screen.SAVE:
		saver = Gen4HeartGoldLowerMenuSave.new(page, not page.saved)
		return
	if screen == Screen.DOWSING:
		dowser = Gen4HeartGoldDowsingMachine.new(page)
		return
	panel = Gen4HeartGoldLowerMenuPanel.new(page)
	buttons = Gen4HeartGoldLowerMenuButtons.new(page)
	_refresh()
	if _once_back.is_valid():
		_once_back.call()
		_once_back = Callable()


func step(pad: Gen4Pad) -> void: ## Before the menus and the field, which hear the pen's A as if it were the console's.
	_turn()
	if screen == Screen.BOARD:
		panel.ring(_page().field.rings.caller())
	if screen == Screen.CHOICES:
		_step_choices(pad)
	elif screen == Screen.SAVE:
		_step_saver(pad)
	elif screen == Screen.DOWSING:
		_step_dowser(pad)
	elif not _is_open:
		_step_board(pad)


func _turn() -> void: ## `ov01_021F69C0`
	if _dark == 0 and _wanted == screen:
		return
	if _wanted != screen:
		_dark += 1
		if _dark >= SWITCH:
			screen = _wanted
			_make()
	else:
		_dark -= 1
	if not _page().fading():
		_page().bottom.brightness = Gen4Page.DARK * _dark / SWITCH


func _step_choices(pad: Gen4Pad) -> void:
	if _dark > 0:
		return
	if _question.is_valid():
		_question.call()
		_question = Callable()
	elif choice.asking():
		choice.step(pad)
		pad.hush()
	elif pad.touched and PokeButton.A not in pad.pressed:
		pad.pressed = pad.pressed + ([PokeButton.A] as Array[int])
	elif _page().stands_free():
		_wanted = Screen.BOARD


func _step_saver(pad: Gen4Pad) -> void:
	if _dark == 0:
		saver.step(pad)
	if saver.over():
		_wanted = Screen.BOARD


func save() -> void: ## The save screen, for as long as [method saving].
	_wanted = Screen.SAVE


func saving() -> bool:
	return screen == Screen.SAVE or _wanted == Screen.SAVE


func _step_dowser(pad: Gen4Pad) -> void:
	dowser.step(pad)
	if dowser.leaving and _page().stands_free() and _page().field.player.arrival in RESTING:
		_wanted = Screen.BOARD


func dowse() -> void: ## The Dowsing Machine, until something else takes the screen; the field goes on once it is there.
	_wanted = Screen.DOWSING
	_page().until(func() -> Variant: return true if screen == Screen.DOWSING and _dark == 0 else null)


func turns_back(then: Callable) -> bool: ## Whether the board has to come back first; [param then] is called once it has.
	if screen != Screen.DOWSING:
		return false
	_wanted = Screen.BOARD
	_once_back = then
	return true


func leave() -> void: ## The field was taken down: the machine is off when it comes back.
	if Screen.DOWSING not in [screen, _wanted]:
		return
	_wanted = Screen.BOARD
	_dark = 0
	screen = Screen.BOARD
	_make()


func _step_board(pad: Gen4Pad) -> void:
	var page: Gen4FieldPage = _page()
	var free: bool = page.stands_free()
	_refresh()
	if free:
		_clear = false
		_take_touch(pad)
	_take_a(pad)
	buttons.say(Gen4HeartGoldStartMenuRules.says(page.field, page.talk.boxed(), free, buttons.said()))
	panel.rest(not (free or _clear))
	buttons.grey(not (free or _clear))


func _refresh() -> void: ## Whatever changed since the last step.
	var state: Gen4State = _page().state
	var field: Gen4Field = _page().field
	var now: Array[StringName] = Gen4HeartGoldStartMenuRules.places(state, field.map)
	if now != _shown:
		_shown = now
		panel.fill(state, now)
	var items: Array[int] = []
	for which: int in 2:
		items.append(Gen4HeartGoldStartMenuRules.registered(state, field.map, which))
	buttons.show_items(items)
	buttons.show(true)
	buttons.show_shoes(field.player.shoes and field.player.ride != Gen4FieldPlayer.Ride.BIKE, field.player.shoes_lock)
	var kind: Gen4HeartGoldStartMenuRules.Kind = Gen4HeartGoldStartMenuRules.kind(state, field.map)
	var balls: Array = BALLS.get(kind, [0, ""])
	buttons.show_balls(balls[0], int(field.memory.get(balls[1], 0)), kind == Gen4HeartGoldStartMenuRules.Kind.SAFARI)


func _take_touch(pad: Gen4Pad) -> void: ## `ov27_0225B4D8`: only of a player who stands still.
	var field: Gen4Field = _page().field
	if buttons.shoes_touched(pad):
		field.player.shoes_lock = not field.player.shoes_lock
	if field.player.arrival != Gen4FieldPlayer.Arrival.NONE or Gen4FieldPlayer.way_held(pad) != Vector2i(-1, -1):
		return
	var place: int = panel.touched(pad)
	var item: int = buttons.item_touched(pad)
	if place >= 0 or panel.title_touched(pad):
		chosen = panel.menu[place] if place >= 0 else &""
		_page().sound(&"SEQ_SE_DP_WIN_OPEN")
		field.open_menu()
	elif item >= 0:
		_use(item)
	elif pad.hit(PokeButton.Y):
		buttons.bounce(0)


func _use(which: int) -> void:
	_clear = true
	buttons.bounce(which)
	_page().field.rings.stop()
	_page().field.use_registered(which)


func _take_a(pad: Gen4Pad) -> void: ## `ov27_0225A530`
	var under: bool = buttons.a_under(pad)
	_pressing = under and (_pressing or pad.touched)
	buttons.press(_pressing)
	if not _pressing:
		return
	if pad.touched and PokeButton.A not in pad.pressed:
		pad.pressed = pad.pressed + ([PokeButton.A] as Array[int])
	if PokeButton.A not in pad.held:
		pad.held = pad.held + ([PokeButton.A] as Array[int])


func open(more: Array) -> void:
	_is_open = true
	_shown = Gen4HeartGoldStartMenuRules.places(_page().state, _page().field.map)
	panel.fill(_page().state, _shown, more)
	buttons.show(false)
	buttons.show_balls(0, 0, false)


func shut(by_pen: bool) -> void:
	_is_open = false
	_clear = by_pen
	_shown = []
	if screen == Screen.BOARD:
		_refresh()


func on_lower_menu(row: Dictionary) -> void:
	_borrowed = false
	_wanted = Screen.BOARD if row["on"] else Screen.CHOICES


func on_yes_no(_row: Dictionary) -> void:
	_ask(func() -> void: choice.yes_no())


func on_choose(row: Dictionary) -> void:
	if not row.get("touch", false) or not Gen4HeartGoldLowerMenuChoice.fits((row["rows"] as Array).size()):
		_page().words.on_choose(row)
		return
	_ask(func() -> void: choice.choose(row["rows"], row.get("cancel", true), _help.bind(row.get("helps", []))))


func _help(at: int, helps: Array) -> void: ## `ov01_021EEF9C`: what the script says of an answer.
	if at < helps.size() and helps[at] != "":
		_page().talk.say(helps[at], {"instant": true})


func _ask(question: Callable) -> void:
	_borrowed = _wanted != Screen.CHOICES
	_wanted = Screen.CHOICES
	_question = question
	_page().until(_answer)


func _answer() -> Variant:
	if _question.is_valid() or screen != Screen.CHOICES or choice.answer == null:
		return null
	var told: Variant = choice.answer
	choice.answer = null
	if _borrowed:
		_wanted = Screen.BOARD
	return told


func on_save_info(_row: Dictionary) -> void: ## Sinnoh's window beside the question.
	pass


func on_close_save_info(_row: Dictionary) -> void:
	pass


func close() -> void:
	_page().bottom.clear()
