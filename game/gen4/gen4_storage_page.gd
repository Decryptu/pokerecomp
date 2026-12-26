class_name Gen4StoragePage
extends Gen4Page

## Sinnoh's PC boxes (`applications/pc_boxes`): the box on the upper screen, a hand that moves over
## it and over the party, and on the lower one the dials, or two Pokémon compared. What the hand
## does is told by [Gen4StorageFlow] and its two siblings, one sequence at a time.

const PALETTE: int = 5
const PALETTE_ROWS: int = 7
const TILES: Array[int] = [0, 4, 1] ## Of backgrounds 1 and 2.
const PREVIEW: int = 0
const PRIORITIES: Array[int] = [1, 0, 1, 3]
const HOLDERS: int = 1 ## [member Gen4StorageIcons.mask] while items are moved.
const LOGIN_STEPS: int = 8
const HOLD_BUTTON: int = 6
const CHOSEN: int = 2 ## Between a menu's answer and what comes of it.
const TURN_WAIT: int = 3 ## The cartridge takes that long to read a wallpaper.
const SOUND_MOVE: int = 1500 ## `SE_CONFIRM`
const SOUND_CHOOSE: String = "SEQ_SE_DP_DECIDE"
const SOUND_LIFT: String = "SEQ_SE_DP_BOX02"
const SOUND_PLACE: String = "SEQ_SE_DP_BOX01"
const SOUND_REFUSE: String = "SEQ_SE_DP_BOX03"

var state: Gen4State
var mode: Gen4Storage.Mode
var pad := Gen4Pad.new()
var clock := Gen4StorageClock.new()
var storage: Gen4Storage
var cursor: Gen4StorageCursor
var icons: Gen4StorageIcons
var view: Gen4StorageView
var party: Gen4StorageParty
var hand: Gen4StorageHand
var items: Gen4StorageItems ## Only while they are moved.
var menu: Gen4StorageMenu
var popup: Gen4StoragePopup
var preview: Gen4StoragePreview ## Not when comparing.
var dial: Gen4StorageDial ## Nor this.
var compare: Gen4StorageCompare
var deposit_box: int = 0 ## The one last chosen to store in.
var _begun: bool = false
var _left: bool = false
var _answer: Variant = null


## [param how]: `mode`, a [enum Gen4Storage.Mode] as the scripts number them.
static func for_game(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> Gen4Page:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldStoragePage.new(game_data, game_state, how)
	return Gen4StoragePage.new(game_data, game_state, how)


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	mode = int(how.get("mode", Gen4Storage.Mode.MOVE)) as Gen4Storage.Mode
	storage = Gen4Storage.new(data, state)
	cursor = Gen4StorageCursor.new(storage, mode)
	_draw(HOLDERS if mode == Gen4Storage.Mode.ITEMS else 0)
	top.brightness = DARK
	bottom.brightness = DARK


func _draw(mask: int) -> void: ## `BoxGraphics_ShowBoxScreen`
	var comparing: bool = mode == Gen4Storage.Mode.COMPARE
	top.colours.load(files, Gen4StorageView.ARCHIVE, PALETTE, 0, PALETTE_ROWS)
	for number: int in Gen4Surface.LAYERS:
		top.set_priority(number, PRIORITIES[number])
	for number: int in range(1, TILES.size()):
		top.layer(number).put_tiles(Nds2d.characters(files.unpacked(Gen4StorageView.ARCHIVE, TILES[number]))["pixels"])
	if not comparing:
		top.layer(2).load_map(files, Gen4StorageView.ARCHIVE, PREVIEW)
	icons = Gen4StorageIcons.new(storage, top.sprite_colours)
	icons.mask = mask
	view = Gen4StorageView.new(icons, top, clock, comparing)
	party = Gen4StorageParty.new(view, cursor.at == Gen4StorageCursor.At.PARTY)
	hand = Gen4StorageHand.new(cursor, view, party)
	items = Gen4StorageItems.new(hand) if mode == Gen4Storage.Mode.ITEMS else null
	menu = Gen4StorageMenu.new(top, data, state)
	popup = Gen4StoragePopup.new(top, icons, clock)
	if comparing:
		compare = Gen4StorageCompare.new(bottom, top, icons)
	else:
		preview = Gen4StoragePreview.new(top, data, state)
		dial = Gen4StorageDial.new(bottom, icons, clock, items != null)
	show_mon()


func step(buttons: Gen4Pad) -> void:
	pad = buttons
	if not _begun:
		_begun = true
		_live()
	clock.step()
	if preview != null:
		preview.step()
	if compare != null:
		compare.step(pad)
	top.step_sprites()
	bottom.step_sprites()


func close() -> void:
	clock.stop()
	super()


func _live() -> void:
	sound("SEQ_SE_DP_PC_LOGIN")
	fade(DARK, 0, LOGIN_STEPS)
	await clock.until(_still)
	while not _left:
		await clock.stepped
		await _hear()


func _still() -> bool:
	return not fading()


func _hear() -> void: ## The buttons, while nothing else goes on (`CursorInBoxInputHandler` and its likes).
	var side: int = side()
	var at_party: bool = cursor.at == Gen4StorageCursor.At.PARTY
	if pad.hit(PokeButton.Y):
		cursor.fast = not cursor.fast
		hand.paint()
	elif pad.hit(PokeButton.A):
		await _press()
	elif at_party and (pad.hit(PokeButton.B) or pad.hit(PokeButton.RIGHT) and (cursor.slot & 1 != 0 or cursor.slot == Gen4StorageCursor.LEAVE)):
		await leave_party()
	elif pad.hit(PokeButton.B):
		await _go_on()
	elif side != 0 and not at_party:
		await turn_to(posmod(storage.current + side, Gen4State.BOXES))
	elif way() != Vector2i.ZERO and cursor.move(way()):
		await point()
	else:
		await _hear_touch()


func way() -> Vector2i: ## The direction held, as the games look for one.
	for button: int in [PokeButton.LEFT, PokeButton.RIGHT, PokeButton.UP, PokeButton.DOWN]:
		if pad.down(button):
			return PokeButton.vector(button)
	return Vector2i.ZERO


func side() -> int: ## The box next to this one that is asked for: -1, 1, or 0 for none.
	var on_header: bool = cursor.at == Gen4StorageCursor.At.HEADER
	if pad.down(PokeButton.L) or on_header and pad.down(PokeButton.LEFT):
		return -1
	return int(pad.down(PokeButton.R) or on_header and pad.down(PokeButton.RIGHT))


func _press() -> void:
	match cursor.at:
		Gen4StorageCursor.At.HEADER:
			await Gen4StorageBoxFlow.new(self).header()
		Gen4StorageCursor.At.PARTY_BUTTON:
			await _press_party()
		Gen4StorageCursor.At.CLOSE:
			await _press_close()
		_:
			if cursor.at == Gen4StorageCursor.At.PARTY and cursor.slot == Gen4StorageCursor.LEAVE:
				await leave_party()
			elif not cursor.shown().is_empty() and items != null:
				await Gen4StorageItemFlow.new(self).items_menu()
			elif not cursor.shown().is_empty():
				await Gen4StorageFlow.new(self).mon_menu()


func _press_party() -> void:
	if mode == Gen4Storage.Mode.WITHDRAW:
		await tell(Gen4Storage.Says.WHICH)
		menu.close()
		return
	await _press_button(Gen4StorageView.Pressed.PARTY)
	await open_party()
	cursor.to_party()
	await point()


func _press_button(button: Gen4StorageView.Pressed) -> void:
	sound(SOUND_CHOOSE)
	await hand.press()
	view.press(button)
	await clock.steps(HOLD_BUTTON)
	view.press(Gen4StorageView.Pressed.NONE)
	await hand.unpress()


func _refuses_end() -> bool: ## With something in hand; it is told, or put away.
	if storage.hand_item != 0:
		await Gen4StorageItemFlow.new(self).put_away()
		return true
	if storage.hand.is_empty():
		return false
	await tell(Gen4Storage.Says.HOLDING)
	menu.close()
	return true


func _press_close() -> void: ## `CloseBoxAction`
	if await _refuses_end():
		return
	await _press_button(Gen4StorageView.Pressed.CLOSE)
	sound(SOUND_CHOOSE)
	menu.say(Gen4Storage.Says.EXIT)
	if await choose(Gen4StorageMenu.YES_NO, 1) == Gen4StorageMenu.Item.YES:
		_log_off()
	else:
		menu.close()


func _go_on() -> void: ## `ContinueBoxOperationsAction`
	if await _refuses_end():
		return
	sound(SOUND_CHOOSE)
	menu.say(Gen4Storage.Says.GO_ON)
	if await choose(Gen4StorageMenu.YES_NO) == Gen4StorageMenu.Item.YES:
		menu.close()
	else:
		_log_off()


func _log_off() -> void:
	_left = true
	sound("SEQ_SE_DP_PC_LOGOFF")
	leave({"used": storage.used})


func _hear_touch() -> void:
	if compare != null:
		_touch_compare()
		return
	var tab: Gen4StorageDial.Shows = Gen4StorageDial.tab_at(pad)
	if tab == Gen4StorageDial.Shows.MARKS and items != null:
		sound(SOUND_REFUSE)
	elif tab != Gen4StorageDial.Shows.NOTHING:
		await Gen4StorageBoxFlow.new(self).turn_dial(tab)


func _touch_compare() -> void:
	var on: Gen4StorageCompare.Touched = compare.touched(pad)
	if on == Gen4StorageCompare.Touched.NOTHING:
		return
	if on == Gen4StorageCompare.Touched.BUTTON:
		sound(SOUND_CHOOSE)
		compare.turn_page((compare.page + 1) % Gen4StorageCompare.Page.size() as Gen4StorageCompare.Page)
	elif on == Gen4StorageCompare.Touched.LEFT + compare.side and not cursor.under().is_empty():
		sound(SOUND_CHOOSE)
		compare.switch(true)
		show_mon()
	else:
		sound(SOUND_REFUSE)


func show_mon() -> void: ## What the screens tell is about [method Gen4StorageCursor.shown].
	if compare != null:
		compare.show(cursor.shown())
	else:
		preview.show(cursor.shown())


func point() -> void: ## The hand goes to where the cursor is now.
	sound(SOUND_MOVE)
	hand.move()
	if items != null:
		items.refresh()
	if storage.hand.is_empty() and storage.group.is_empty():
		show_mon()
	await clock.settled()
	await _items_still()


func _items_still() -> void:
	while items != null and items.busy():
		await clock.stepped


func _hide_items() -> void:
	if items != null:
		items.hide()
		await _items_still()


func turn_to(box: int) -> void: ## `BoxGraphics_ChangeToNewBox`
	await _hide_items()
	var way: int = Gen4Storage.direction(storage.current, box)
	storage.current = box
	sound(SOUND_MOVE)
	await clock.steps(TURN_WAIT)
	view.turn_to(box, way)
	await clock.settled()
	if items != null:
		items.refresh()
		await _items_still()
	if cursor.at == Gen4StorageCursor.At.BOX and storage.hand.is_empty() and storage.group.is_empty():
		show_mon()


func open_party() -> void:
	sound("SEQ_SE_DP_OPEN7")
	hand.raise(true)
	await party.open()


func close_party() -> void:
	await _hide_items()
	sound("SEQ_SE_DP_CLOSE7")
	await party.close()
	hand.raise(false)


func leave_party() -> void:
	if mode == Gen4Storage.Mode.DEPOSIT:
		await _go_on()
		return
	var refused: Gen4Storage.Says = storage.refuses_leaving_party()
	if refused != Gen4Storage.Says.NOTHING:
		await tell(refused)
		menu.close()
		return
	await close_party()
	cursor.to_box()
	await point()


func confirmed() -> void: ## Until A or B.
	await clock.stepped
	while not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		await clock.stepped


func tell(what: Gen4Storage.Says, name: String = "", refused: bool = true) -> void: ## The message stays, for whoever asked to close it.
	if refused:
		sound(SOUND_REFUSE)
	menu.close_menu()
	menu.say(what, name)
	await confirmed()


func choose(entries: Array[int], at: int = 0) -> int: ## One of them, or [constant Gen4StorageMenu.BACK].
	menu.ask(entries, at)
	return await answer()


func answer() -> int: ## To the menu that is open.
	while true:
		await clock.stepped
		var said: int = menu.step(pad)
		if said == Gen4StorageMenu.MOVED:
			sound(SOUND_MOVE)
		elif said != Gen4StorageMenu.NOTHING:
			sound(SOUND_CHOOSE)
			await clock.steps(CHOSEN)
			return said
	return Gen4StorageMenu.BACK


func pick_box(first: int, what: Gen4Storage.Says, accepts: Callable) -> int: ## `TrySelectBoxFromPopup`: one [param accepts] says yes to, or -1. The band is left open.
	await popup.open(first)
	menu.say(what)
	while true:
		await clock.stepped
		var way: int = int(pad.hit(PokeButton.RIGHT) or pad.hit(PokeButton.R)) - int(pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.L))
		if pad.hit(PokeButton.B):
			sound(SOUND_CHOOSE)
			return -1
		if way != 0:
			sound(SOUND_CHOOSE)
			popup.turn(way)
		elif pad.hit(PokeButton.A):
			sound(SOUND_CHOOSE)
			if accepts.call(popup.box):
				return popup.box
			await tell(Gen4Storage.Says.BOX_FULL)
			menu.say(what)
	return -1


func darken() -> void: ## Before another page.
	fade(0, DARK)
	await clock.until(_still)


func visit(page: Gen4Page) -> Dictionary: ## Its answer, once it closed; the screens are dark still.
	_answer = null
	open(page, func(told: Dictionary) -> void: _answer = told)
	await clock.until(func() -> bool: return _answer != null)
	return _answer


func light_up() -> void: ## All is drawn anew.
	var mask: int = icons.mask
	top.clear()
	bottom.clear()
	_draw(mask)
	fade(DARK, 0)
	await clock.until(_still)
