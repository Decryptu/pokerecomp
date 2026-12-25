class_name Gen4HeartGoldStoragePage
extends Gen4Page

## Johto's PC boxes (pokeheartgold's overlay 14): the box and the party on the touch screen, moved by
## the pen or by a hand, and on the upper one who is looked at. What is chosen there is done by
## [Gen4HeartGoldStorageFlow], [Gen4HeartGoldStorageLists] and [Gen4HeartGoldStorageDrag].

enum Screen { BOX, PARTY, LIST } ## Alone, under the party's panel, or beside it with a list of boxes above.
const Board := Gen4HeartGoldStoragePanels.Board
const Word := Gen4HeartGoldStoragePanels.Word
const Part := Gen4HeartGoldStorageGrid.Part
const Layout := Gen4HeartGoldStorageGrid.Layout
const NOBODY: int = Gen4HeartGoldStorageView.NOBODY
const FIRST_MEMBER: int = Gen4HeartGoldStorageView.FIRST_MEMBER
const FEET: Array[Board] = [Board.SEE_PARTY, Board.SEE_LIST, Board.BACK, Board.CLOSE, Board.CHANGE, Board.SUMMARY]
const ARROWS: Array[Vector2i] = [Vector2i(12, 28), Vector2i(156, 28)]
const ARROW_FIRST: Array[int] = [Gen4HeartGoldStorageBand.Motion.LEFT, Gen4HeartGoldStorageBand.Motion.RIGHT]
const NOTE := Rect2i(2, 21, 19, 2)
const LINE := Rect2i(2, 21, 27, 2)
const ABOVE := Rect2i(2, 1, 27, 2)
const QUESTION := Vector2i(25, 12)
const QUESTION_ROW: int = 14
const SOUND_MOVE: int = 1500
const SOUND_CHOOSE: int = 1501
const SOUND_PLACE: int = 1514
const SOUND_LIFT: int = 1515
const SOUND_REFUSE: int = 1523
const SOUND_OPEN: int = 1548
const SOUND_CLOSE: int = 1549
const SOUND_SEE: int = 1586
const SOUND_BACK: int = 1587

var state: Gen4State
var mode: Gen4Storage.Mode
var pad := Gen4Pad.new()
var clock := Gen4StorageClock.new()
var storage: Gen4Storage
var grid: Gen4HeartGoldStorageGrid
var panels: Gen4HeartGoldStoragePanels
var view: Gen4HeartGoldStorageView
var card: Gen4HeartGoldStorageCard
var band: Gen4HeartGoldStorageBand
var hand: Gen4HeartGoldStorageHand
var screen: Screen = Screen.BOX
var chosen: int = NOBODY ## Whose menu is open.
var item: Gen4Sprite ## The one it holds, while items are moved.
var _arrows: Array[Gen4Sprite] = []
var _message: Gen4Window
var _begun: bool = false
var _left: bool = false
var _answer: Variant = null


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	mode = int(how.get("mode", Gen4Storage.Mode.MOVE)) as Gen4Storage.Mode
	storage = Gen4Storage.new(data, state)
	grid = Gen4HeartGoldStorageGrid.new(files.member(Gen4HeartGoldStorageGrid.TABLE))
	if mode == Gen4Storage.Mode.DEPOSIT:
		screen = Screen.PARTY
	_draw()
	arrange(0)
	top.brightness = DARK
	bottom.brightness = DARK


func _draw() -> void:
	panels = Gen4HeartGoldStoragePanels.new(bottom, data, clock)
	view = Gen4HeartGoldStorageView.new(self, storage, panels)
	card = Gen4HeartGoldStorageCard.new(self, state, mode, clock)
	band = Gen4HeartGoldStorageBand.new(storage, bottom)
	hand = Gen4HeartGoldStorageHand.new(bottom, files, clock)
	view.holders = mode == Gen4Storage.Mode.ITEMS
	_arrows = []
	for index: int in ARROWS.size():
		_arrows.append(bottom.sprite(hand.sprite.cells, ARROW_FIRST[index], ARROWS[index], 1, 0))
		_arrows[index].speed = Gen4Sprite.SPEED
	panels.button(Board.SEE_PARTY, Word.PARTY)
	panels.red(Board.SEE_LIST, Word.SORT_ITEMS if view.holders else Word.MOVE)
	if roams():
		panels.party_foot(Word.EXIT_LIST if screen == Screen.LIST else Word.SWITCH)


func roams() -> bool: ## Whether it is a mode that goes to all three screens.
	return mode == Gen4Storage.Mode.MOVE or mode == Gen4Storage.Mode.ITEMS


func layout() -> Layout:
	match mode:
		Gen4Storage.Mode.DEPOSIT:
			return Layout.DEPOSIT
		Gen4Storage.Mode.WITHDRAW:
			return Layout.WITHDRAW
	if screen == Screen.LIST:
		return Layout.LIST
	if mode == Gen4Storage.Mode.ITEMS:
		return Layout.ITEM_PARTY if screen == Screen.PARTY else Layout.ITEMS
	return Layout.PARTY if screen == Screen.PARTY else Layout.MOVE


func arrange(place: int) -> void: ## Everything at once where [member screen] has it, the hand at [param place].
	for panel: Board in FEET:
		panels.set_at(panel, Gen4HeartGoldStoragePanels.PLACES[panel][Gen4HeartGoldStoragePanels.SHOWN if panel in feet() else Gen4HeartGoldStoragePanels.AWAY])
	panels.set_at(Board.PARTY, _party_at())
	settle(place)


func settle(place: int, bare: bool = false) -> void: ## What a change of [member screen] ends in, and [param bare] what has taken somebody away: nobody is shown above.
	panels.button(Board.BACK, Word.EXIT_PARTY if roams() and screen == Screen.PARTY else Word.RETURN)
	view.follow()
	view.shade(screen == Screen.PARTY, false)
	show_arrows(screen == Screen.BOX)
	grid.lay_out(layout(), place)
	note()
	point()
	if bare:
		card.show({})


func _party_at() -> Vector2i:
	var place: Array = Gen4HeartGoldStoragePanels.PLACES[Board.PARTY]
	if screen == Screen.LIST:
		return Vector2i(Gen4HeartGoldStoragePanels.RIGHT, (place[Gen4HeartGoldStoragePanels.SHOWN] as Vector2i).y)
	return place[Gen4HeartGoldStoragePanels.SHOWN if screen == Screen.PARTY else Gen4HeartGoldStoragePanels.AWAY]


func feet() -> Array[Board]: ## The buttons at the bottom.
	if chosen != NOBODY:
		return [Board.CLOSE]
	if screen == Screen.LIST:
		return []
	if roams() and screen == Screen.BOX:
		return [Board.SEE_PARTY, Board.SEE_LIST, Board.BACK]
	return [Board.BACK]


func show_feet(wanted: Array[Board]) -> void:
	for panel: Board in FEET:
		panels.go(panel, panel in wanted)


func show_arrows(shown: bool) -> void:
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = shown


func step(buttons: Gen4Pad) -> void:
	pad = buttons
	if not _begun:
		_begun = true
		_live()
	clock.step()
	top.step_sprites()
	bottom.step_sprites()


func close() -> void:
	clock.stop()
	super()


func _live() -> void:
	sound(SOUND_OPEN)
	fade(DARK, 0)
	await clock.until(_still)
	while not _left:
		await clock.stepped
		if screen == Screen.LIST:
			await Gen4HeartGoldStorageLists.new(self).hear()
		else:
			await _hear()


func _still() -> bool:
	return not fading()


# Pen and buttons.


func _hear() -> void:
	if pad.touched:
		var under: int = slot_of(grid.touched(pad))
		if under != NOBODY:
			await Gen4HeartGoldStorageDrag.new(self).take(under)
			return
	var before: int = grid.at
	var said: int = _allowed(grid.step(pad), before)
	match said:
		Gen4HeartGoldStorageGrid.NOTHING:
			if grid.awake and grid.part(grid.at).x == Part.HEADER and (pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT)):
				await turn(-1 if pad.hit(PokeButton.LEFT) else 1)
		Gen4HeartGoldStorageGrid.MOVED, Gen4HeartGoldStorageGrid.WOKEN:
			sound(SOUND_MOVE)
			point()
		Gen4HeartGoldStorageGrid.CANCEL:
			await _back(false)
		_:
			if not grid.awake and chosen == NOBODY:
				card.show({})
			await _press(grid.part(said))
	if not grid.awake and not _left:
		hand.hide()


func _allowed(said: int, before: int) -> int: ## `ov14_021F6F94` and its likes: what is under the menu, or not out, is not heard.
	var part: int = grid.part(said).x if said >= 0 else Part.NONE
	if chosen == NOBODY:
		if part == Part.MENU or part == Part.CLOSE:
			grid.put(before)
			return Gen4HeartGoldStorageGrid.NOTHING
		return said
	if part == Part.SEE_PARTY or part == Part.SEE_LIST:
		grid.put(before)
		return Gen4HeartGoldStorageGrid.NOTHING
	return grid.place_of(Part.CLOSE) if part == Part.BACK or said == Gen4HeartGoldStorageGrid.CANCEL else said


func slot_of(place: int) -> int: ## Of a place of the grid, [constant NOBODY] where no Pokémon can be.
	var part: Vector2i = grid.part(place) if place >= 0 else Vector2i.ZERO
	match part.x:
		Part.BOX:
			return part.y
		Part.PARTY:
			return FIRST_MEMBER + part.y
	return NOBODY


func place_of(slot: int) -> int:
	return grid.place_of(Part.PARTY, slot - FIRST_MEMBER) if slot >= FIRST_MEMBER else grid.place_of(Part.BOX, slot)


func point() -> void: ## The hand to where the grid has it, and whoever is there on the upper screen.
	var part: int = grid.part(grid.at).x
	if grid.awake:
		hand.show_at(grid.spots[grid.at], part in [Part.BOXES, Part.PAPER])
	else:
		hand.hide()
	if chosen == NOBODY:
		card.show(view.mon(slot_of(grid.at)))


func _press(part: Vector2i) -> void:
	match part.x:
		Part.BOX, Part.PARTY:
			var slot: int = slot_of(grid.at)
			if not view.mon(slot).is_empty():
				sound(SOUND_CHOOSE)
				await choose(slot)
		Part.HEADER:
			sound(SOUND_CHOOSE)
			await Gen4HeartGoldStorageLists.new(self).boxes()
		Part.TURN:
			await turn(-1 if part.y == 0 else 1)
		Part.SEE_PARTY:
			sound(SOUND_SEE)
			await panels.press(Board.SEE_PARTY)
			await go_to(Screen.PARTY)
		Part.SEE_LIST:
			await _see_list()
		Part.BACK:
			await _back(true)
		Part.MENU:
			await Gen4HeartGoldStorageFlow.new(self).run(part.y)
		Part.CLOSE:
			sound(SOUND_MOVE)
			await panels.press(Board.CLOSE)
			await let_go()


func _see_list() -> void:
	if screen == Screen.PARTY:
		sound(SOUND_CHOOSE)
		await panels.press(Board.PARTY, Gen4HeartGoldStoragePanels.FOOT)
	else:
		sound(SOUND_SEE)
		await panels.press(Board.SEE_LIST)
	await go_to(Screen.LIST)


func _back(pressed: bool) -> void:
	if roams() and screen == Screen.PARTY:
		sound(SOUND_BACK)
		await panels.press(Board.BACK)
		await go_to(Screen.BOX)
		return
	sound(SOUND_CHOOSE)
	if pressed:
		await panels.press(Board.BACK)
	hand.hide()
	view.shade(true, true)
	var yes: bool = await ask(Gen4Storage.Says.EXIT if pressed else Gen4Storage.Says.GO_ON)
	if yes == pressed:
		sound(SOUND_CLOSE)
		_left = true
		leave({})
		return
	view.shade(screen == Screen.PARTY, false)
	note()
	point()


# From one screen to another.


func go_to(next: Screen, place: int = 0) -> void:
	hand.hide()
	show_arrows(false)
	card.show({})
	show_feet([])
	await clock.settled()
	if screen == Screen.LIST:
		await Gen4HeartGoldStorageLists.new(self).put_away_band()
	var from: Screen = screen
	screen = next
	if next == Screen.LIST and from == Screen.BOX:
		panels.set_at(Board.PARTY, Vector2i(Gen4HeartGoldStoragePanels.RIGHT, panels.at(Board.PARTY).y))
	if next != Screen.BOX:
		panels.party_foot(Word.EXIT_LIST if next == Screen.LIST else Word.SWITCH)
	view.shade(next == Screen.PARTY, false)
	var to: Vector2i = _party_at()
	panels.slide(Board.PARTY, Vector2i(panels.at(Board.PARTY).x, to.y) if next == Screen.BOX else to, view.follow)
	if next == Screen.LIST:
		Gen4HeartGoldStorageLists.new(self).bring_band(false, storage.current)
	await clock.settled()
	if next == Screen.BOX:
		panels.set_at(Board.PARTY, to)
		grid.lay_out(layout())
		place = grid.place_of(Part.SEE_LIST if from == Screen.LIST else Part.SEE_PARTY)
	settle(place, next == Screen.BOX)
	show_feet(feet())
	await clock.settled()
	if next == Screen.LIST:
		await Gen4HeartGoldStorageLists.new(self).offer()


func turn(way: int) -> void: ## To the next box.
	sound(SOUND_MOVE)
	if chosen != NOBODY:
		await let_go()
	storage.current += way
	hand.hide()
	card.show({})
	_arrows[int(way > 0)].play(ARROW_FIRST[int(way > 0)] + 1, true)
	view.turn(way)
	await clock.settled()
	grid.put(grid.place_of(Part.HEADER))
	point()


# The menu of one Pokémon.


func choose(slot: int, glides: bool = true) -> void:
	chosen = slot
	grid.put(place_of(slot))
	card.show(view.mon(slot))
	ring()
	panels.menu(entries())
	note()
	open_menu(true)
	card.slide_flap(true)
	grid.put(grid.place_of(Part.MENU))
	if glides and grid.awake:
		hand.glide(grid.spots[grid.at])
	await clock.settled()
	point()


func open_menu(shown: bool) -> void: ## Its buttons, and those below.
	panels.slide_menu(shown)
	if shown:
		show_feet(feet())
	else:
		show_feet([])


func ring() -> void: ## Around the one chosen, or what it holds.
	drop_item()
	view.unring()
	if not view.holders:
		view.ring(chosen)
	elif int(view.mon(chosen)["item"]) != 0:
		item = Gen4HeartGoldStorageView.item_sprite(bottom, data, view.mon(chosen)["item"], Gen4HeartGoldStorageView.ITEM_ROW, view.spot(chosen) + Vector2i(8, 8), 0, 24)
		view.ring_around(item)


func drop_item() -> void:
	if item != null:
		item.free()
	item = null


func let_go() -> void: ## Nobody is chosen any more; the hand goes back to who was.
	var slot: int = chosen
	chosen = NOBODY
	view.unring()
	drop_item()
	open_menu(false)
	card.slide_flap(false)
	show_feet(feet())
	grid.put(place_of(slot))
	if grid.awake:
		hand.glide(grid.spots[grid.at])
	await clock.settled()
	view.shade(screen == Screen.PARTY, false)
	note()
	point()


func entries() -> Array[Word]:
	match mode:
		Gen4Storage.Mode.DEPOSIT:
			return [Word.DEPOSIT, Word.SUMMARY, Word.MARKING, Word.RELEASE]
		Gen4Storage.Mode.WITHDRAW:
			return [Word.WITHDRAW, Word.SUMMARY, Word.MARKING, Word.RELEASE]
		Gen4Storage.Mode.ITEMS:
			return [Word.BAG if int(view.mon(chosen)["item"]) != 0 else Word.GIVE]
	return [Word.MOVE, Word.SUMMARY, Word.HELD_ITEMS, Word.MARKING, Word.RELEASE]


# Messages.


func hush() -> void:
	if _message != null:
		_message.free()
	_message = null


func say(what: int, name: String = "", area: Rect2i = LINE) -> void: ## An entry of the boxes' messages.
	hush()
	_message = bottom.window(0, area, Gen4HeartGoldStorageView.FONT_ROW)
	_message.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_message.fill(_message.paper)
	_message.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(data.gen4_text(Gen4Storage.MESSAGES[&"heartgold"])[what], {0: name}))


func note() -> void: ## What stands there while nothing is asked.
	hush()
	if roams():
		return
	if chosen == NOBODY:
		say(Gen4Storage.Says.WHICH, "", NOTE)
	else:
		say(Gen4Storage.Says.SELECTED, view.mon(chosen)["nickname"], NOTE)


func tell(what: int, name: String = "", refused: bool = false) -> void: ## Until a button or the pen is pressed.
	if refused:
		sound(SOUND_REFUSE)
	say(what, name)
	await clock.stepped
	while not (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		await clock.stepped
	sound(SOUND_CHOOSE)
	hush()


func ask(what: int, name: String = "", on_no: bool = false) -> bool:
	say(what, name)
	var prompt := Gen4YesNoPrompt.new(bottom, data, 0, QUESTION, 1, QUESTION_ROW, false, on_no)
	var said: int = Gen4List.NOTHING
	while said == Gen4List.NOTHING:
		await clock.stepped
		said = prompt.step(pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	hush()
	return said == Gen4YesNoPrompt.YES


# Other pages.


func visit(page: Gen4Page) -> Dictionary: ## Its answer. All is drawn anew behind it, and the screens are dark still.
	fade(0, DARK)
	await clock.until(_still)
	_answer = null
	open(page, func(told: Dictionary) -> void: _answer = told)
	await clock.until(func() -> bool: return _answer != null)
	return _answer


func redraw(menu: bool = true) -> void: ## After [method visit], as [member screen] and [member chosen] have it, but for the chosen one's [param menu].
	var place: int = grid.at
	_message = null
	item = null
	top.clear()
	bottom.clear()
	_draw()
	arrange(0)
	if screen == Screen.LIST:
		Gen4HeartGoldStorageLists.new(self).bring_band(false, storage.current)
		panels.go(Board.SUMMARY, not view.mon(slot_of(place)).is_empty())
	if chosen != NOBODY:
		card.show(view.mon(chosen))
		ring()
		panels.menu(entries())
		open_menu(menu)
		card.slide_flap(true)
	while clock.moving():
		clock.step()
	grid.put(place)
	if menu:
		point()
	else:
		hand.hide()
		hush()
	fade(DARK, 0)
	await clock.until(_still)
