class_name Gen5BoxPage
extends Gen4SequencePage
## Unova's PC boxes: [param how] has the `mode`, one of [enum Mode]. It answers `{"closed"}`, true for X.

enum Mode { DEPOSIT, WITHDRAW, MOVE, ITEMS, BATTLE_BOX }
enum Way { MENU, ONE, MANY } ## What the hand does: open a menu, lift someone at once, or, in the sequels, mark off many.
enum Beside { NOTHING, PARTY, LIST, MEMBERS } ## What is out besides the box: the party over it, or at its right the list of boxes or the party.
enum Line {
	SELECTED = 0, PARTY_FULL = 5, LAST, WHAT, JUMP, THEME, PAPER, GO_ON, BOX_FULL, BAG_FULL, TOOK, NOW_HOLDS,
	WHICH_BOX = 17, TAKE = 21, KEEPS_MAIL, HOLDS, PUT_AWAY, PUT_IN_BAG, CAN_HOLD, MAIL, TITLE = 37,
}
const Board := Gen5BoxPanels.Board
const Word := Gen5BoxPanels.Word
const Room := Gen5BoxPanels.Room
const Place := Gen5BoxGrid.Place
const Region := Gen5BoxGrid.Region
const NOBODY: int = Gen4HeartGoldStorageView.NOBODY
const FIRST_MEMBER: int = Gen4HeartGoldStorageView.FIRST_MEMBER
const BAR_ROW: int = 7
const TOUCH_ROW: int = 9
const SUMMARY: Array[int] = [64, 65, 66] ## The button's tiles, cells and sequences: plain, pressed, dead.
const SUMMARY_AT := Vector2i(112, 168)
const FINDER: Array[int] = [175, 174, 173] ## The same of the search, among what all screens share.
const FINDER_AT := Vector2i(168, 168)
const TABS: Dictionary[StringName, Array] = { ## Where each is, its sequence in every [enum Way], and where the pen finds it.
	Gen5Layout.FIRST: [[Vector2i(128, 6), [14, 13], Rect2i(120, 0, 16, 11)]],
	Gen5Layout.SECOND: [
		[Vector2i(32, 7), [19, 18, 18], Rect2i(8, 0, 52, 11)], [Vector2i(84, 7), [20, 21, 20], Rect2i(60, 0, 50, 11)], [Vector2i(136, 7), [22, 22, 23], Rect2i(110, 0, 50, 11)],
	],
}
const HANDS: Array[int] = [6, 10, 15] ## By [enum Way].
const FADE_STEPS: int = 6
const QUESTION := Vector2i(32, 18) ## The bottom right corner of YES and NO.
const QUESTION_WIDE: int = 8
const SCROLLERS: Array[Rect2i] = [Rect2i(168, 0, 28, 168), Rect2i(228, 0, 28, 168)] ## Beside the list's pictures.
const PULL: int = 3 ## Pixels in a step that count.
const SELECT: StringName = &"SEQ_SE_SELECT1"
const DECIDE: StringName = &"SEQ_SE_DECIDE1"
const CANCEL: StringName = &"SEQ_SE_CANCEL1"
const REFUSE: StringName = &"SEQ_SE_BEEP"
const SLIDE: StringName = &"SEQ_SE_SYS_42"
const LIFT: StringName = &"SEQ_SE_SYS_39"
const DROP: StringName = &"SEQ_SE_SYS_40"
const LOGIN: StringName = &"SEQ_SE_PC_LOGIN"
const LOGOFF: StringName = &"SEQ_SE_PC_LOGOFF"

var state: Gen5State
var mode: Mode
var storage: Gen5Storage
var panels: Gen5BoxPanels
var view: Gen5BoxView
var hand: Gen4HeartGoldStorageHand
var grid := Gen5BoxGrid.new()
var card: Gen5BoxCard
var list: Gen5BoxList
var bar: Gen5TouchBar
var beside: Beside = Beside.NOTHING
var menu: Array[Word] = [] ## The open one's.
var chosen: int = NOBODY ## Whose menu it is.
var way: Way = Way.MENU:
	set(value):
		way = value
		hand.first = HANDS[way]
		for index: int in _tabs.size():
			_tabs[index].play(_tab_rows()[index][1][way])
var item: Gen4Sprite ## The one that the chosen holds, while items are moved.
var search := Gen5BoxSearch.new()
var _summary: Gen4Sprite
var _finder: Gen4Sprite ## None in Black and White.
var _tabs: Array[Gen4Sprite] = []
var _texts: PackedStringArray
var _left: bool = false


func _init(game_data: GameData, game_state: Gen5State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	mode = int(how.get("mode", Mode.MOVE)) as Mode
	storage = Gen5Storage.new(data, state, mode == Mode.BATTLE_BOX)
	_texts = data.gen4_text(Gen5Storage.BOX_MESSAGES[Gen5Layout.family(data.id)])
	if mode == Mode.DEPOSIT or mode == Mode.BATTLE_BOX and not storage.party.is_empty():
		beside = Beside.PARTY
	_draw()
	_stand()
	settle(FIRST_MEMBER if beside == Beside.PARTY else 0)
	top.brightness = DARK
	bottom.brightness = DARK


func _draw() -> void:
	var words: PackedStringArray = storage.words()
	Gen5Common.load_bar(bottom, data, 0, BAR_ROW)
	panels = Gen5BoxPanels.new(bottom, data, clock, words, mode == Mode.BATTLE_BOX)
	view = Gen5BoxView.new(self, storage, panels)
	view.holders = mode == Mode.ITEMS
	list = Gen5BoxList.new(view, storage, panels)
	card = Gen5BoxCard.new(self, state, words, _texts[storage.line(Line.TITLE + mode)])
	hand = Gen4HeartGoldStorageHand.new(bottom, data.gen4_files(), clock, Gen5BoxView.ui_cells(data.gen4_files()))
	hand.sprite.row = Gen5BoxView.UI_ROW
	bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, {Gen5TouchBar.Round.RETURN: Vector2i(232, 168), Gen5TouchBar.Round.CLOSE: Vector2i(200, 168)})
	bar.apart = [Gen5TouchBar.Round.RETURN, Gen5TouchBar.Round.CLOSE]
	_summary = _tool(&"box", SUMMARY, SUMMARY_AT)
	_finder = _tool(Gen5Common.ARCHIVE, FINDER, FINDER_AT) if Gen5Layout.family(data.id) == Gen5Layout.SECOND else null
	_tabs = []
	for tab: Array in _tab_rows():
		_tabs.append(view.ui_sprite(tab[1][way], tab[0], 0, 100))
	grid.tabs.assign(_tab_rows().map(func(tab: Array) -> Rect2i: return tab[2]))
	way = way


func _tool(archive: StringName, members: Array[int], at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(Gen4Cells.open(data.gen4_files(), archive, members[0], members[1], members[2]), 0, at, 0, 64)
	out.row = TOUCH_ROW
	out.visible = false
	return out


func _tab_rows() -> Array: ## The third hand, for many at once, does not take items.
	var out: Array = TABS[Gen5Layout.family(data.id)] if moves() else []
	return out.slice(0, 2) if mode == Mode.ITEMS else out


func moves() -> bool: ## Whether it is a mode that goes everywhere.
	return mode >= Mode.MOVE


func carries() -> bool: ## Whether [Gen5BoxCarry] has the turn.
	return beside == Beside.LIST or beside == Beside.MEMBERS


func _stand() -> void: ## All that slides, at once where [member beside] and [member menu] have it.
	match beside:
		Beside.PARTY:
			panels.set_at(Board.PARTY, Gen5BoxPanels.LEFT)
		Beside.MEMBERS:
			panels.set_at(Board.PARTY, Gen5BoxPanels.RIGHT)
		Beside.LIST:
			list.open(list.scroll)
	if not menu.is_empty():
		panels.menu(menu)
		panels.slide_menu(true)
	while clock.moving():
		clock.step()
	view.follow()


func settle(place: int) -> void: ## What a change ends in: everything as [member beside] and [member menu] have it, the hand at [param place].
	view.shade(beside == Beside.PARTY, false)
	view.show_arrows(beside != Beside.PARTY)
	show_button()
	arrange(place)
	point()


func arrange(place: int) -> void:
	grid.arrange(_regions(), menu.size(), place)


func _regions() -> Array[Region]:
	var out: Array[Region] = [Region.PARTY_LEFT]
	if beside != Beside.PARTY:
		out = [Region.TRAY, Region.TITLE]
	if beside == Beside.LIST:
		out.append(Region.LIST)
	elif beside == Beside.MEMBERS:
		out.append(Region.PARTY_RIGHT)
	if moves():
		out.append(Region.TABS)
	if carries():
		out.append(Region.SUMMARY)
	if menu.is_empty():
		out.append(Region.BACK)
		if not carries():
			out.append(Region.CLOSE)
		if _button() != 0:
			out.append(Region.BUTTON)
		if finds():
			out.append(Region.SEARCH)
	return out


func _button() -> int: ## The word in the corner, 0 for none.
	if not moves() or mode != Mode.MOVE and carries():
		return 0
	if beside == Beside.PARTY or beside == Beside.MEMBERS:
		return Word.BOX_LIST
	return Word.BATTLE_BOX if mode == Mode.BATTLE_BOX else Word.PARTY


func finds() -> bool:
	return _finder != null and (mode == Mode.MOVE or mode == Mode.BATTLE_BOX)


func show_finder(live: bool = true) -> void: ## Unless something else is there.
	if _finder != null:
		_finder.visible = finds() and menu.is_empty() and panels.window == null
		_finder.play(0 if live else 2)


func show_button() -> void:
	show_finder()
	if panels.window == null and _button() != 0:
		panels.button(_button())
	else:
		panels.hide_button()


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	bar.step(buttons, false)
	view.follow_ring()
	if view.block != null:
		view.block.step()
	top.step_sprites()
	bottom.step_sprites()


func _live() -> void:
	sound(LOGIN)
	fade(DARK, 0, FADE_STEPS, 1)
	await clock.until(_still)
	while not _left:
		await clock.stepped
		await _hear()


func _hear() -> void:
	if menu.is_empty() and pad.hit(PokeButton.X):
		await _close()
		return
	if moves() and pad.hit(PokeButton.SELECT):
		await _use(Way.ONE)
		return
	if finds() and menu.is_empty() and pad.hit(PokeButton.START):
		await find()
		return
	if beside != Beside.PARTY and await turned():
		return
	if pad.touched:
		var under: int = slot_of(grid.touched(pad))
		if under != NOBODY:
			await Gen5BoxDrag.new(self).take(under)
			return
	var said: int = grid.step(pad)
	match said:
		Gen5BoxGrid.NOTHING:
			return
		Gen5BoxGrid.MOVED:
			moved()
		Gen5BoxGrid.WOKEN:
			sound(SELECT)
			point()
		Gen5BoxGrid.CANCEL:
			await _back()
		_:
			await _press(said)
	if not grid.awake and not _left:
		hand.hide()


func turned() -> bool: ## Whether L, R, or a side when the hand is on the box's name, went to the next box.
	var named: bool = grid.awake and grid.at == Place.TITLE
	if pad.again(PokeButton.L) or named and pad.again(PokeButton.LEFT):
		await turn(-1)
	elif pad.again(PokeButton.R) or named and pad.again(PokeButton.RIGHT):
		await turn(1)
	else:
		return false
	return true


func moved() -> void: ## The hand is on its way to where the grid has it.
	sound(SELECT)
	hand.glide(grid.spots[grid.at])
	_show_card()


func point() -> void: ## The hand where the grid has it, at once, and whoever is there on the upper screen.
	if grid.awake:
		hand.show_at(grid.spots[grid.at])
	else:
		hand.hide()
	show_tabs(true)
	_show_card()


func _show_card() -> void: ## Of who is under an idle hand.
	if menu.is_empty() and hand.held == null and view.block == null:
		card.show(view.mon(grid.slot()))


func show_tabs(shown: bool) -> void:
	for tab: Gen4Sprite in _tabs:
		tab.visible = shown


static func slot_of(place: int) -> int: ## [constant NOBODY] where no Pokémon can be.
	return place if place >= 0 and place < Place.TITLE else NOBODY


func _press(place: int) -> void:
	if slot_of(place) != NOBODY:
		if not view.mon(place).is_empty():
			sound(DECIDE)
			await choose(place)
		return
	if place >= Place.MENU and place < Place.ROW:
		await _enter(place - Place.MENU)
		return
	match place:
		Place.TITLE:
			sound(DECIDE)
			await Gen5BoxLists.new(self).boxes()
		Place.LEFT, Place.RIGHT:
			await turn(-1 if place == Place.LEFT else 1)
		Place.BUTTON:
			sound(DECIDE)
			await panels.press(Board.BUTTON)
			await show_party(beside == Beside.NOTHING)
		Place.SEARCH:
			await find()
		Place.CLOSE:
			await _close()
		Place.BACK:
			await _back()
		Place.TAB, Place.TAB + 1, Place.TAB + 2:
			if way_of(place) != way:
				await _use(way_of(place))


func _enter(row: int) -> void: ## The menu's button on row [param row] of six.
	var word: Word = menu[row - Gen5BoxPanels.MENU_ROWS + menu.size()]
	if word == Word.CANCEL:
		await _cancel()
		return
	sound(DECIDE)
	await panels.press(row)
	if mode == Mode.ITEMS or word == Word.HELD_ITEMS:
		await Gen5BoxItems.new(self).run(word)
	else:
		await Gen5BoxFlow.new(self).run(word)


func next_way() -> Way: ## With SELECT.
	return posmod(way + 1, maxi(_tabs.size(), 2)) as Way


func way_of(tab: int) -> Way: ## Black and White have one tab for both ways.
	return next_way() if _tabs.size() == 1 else (tab - Place.TAB) as Way


func _use(new: Way) -> void: ## With whoever's menu is open straight away.
	sound(DECIDE)
	way = new
	await carry().run(chosen if mode != Mode.ITEMS or chosen != NOBODY and int(view.mon(chosen)["item"]) != 0 else NOBODY)


func carry() -> Gen5BoxCarry:
	if way == Way.MANY:
		return Gen5BoxRange.new(self)
	return Gen5BoxItemCarry.new(self) if mode == Mode.ITEMS else Gen5BoxCarry.new(self)


func push(button: Gen5TouchBar.Round) -> void: ## Until its motion is over.
	sound(Gen5TouchBar.SOUNDS[button])
	bar.flash(button)
	while bar.flashing():
		await clock.stepped


func _close() -> void:
	await push(Gen5TouchBar.Round.CLOSE)
	_leave(true)


func _leave(closed: bool) -> void:
	sound(LOGOFF)
	_left = true
	leave({"closed": closed}, DARK, FADE_STEPS, 1)


func _back() -> void:
	if not menu.is_empty():
		await _cancel()
		return
	await push(Gen5TouchBar.Round.RETURN)
	if beside == Beside.PARTY and moves():
		await show_party(false)
		return
	hand.hide()
	view.show_arrows(false)
	view.shade(true, true)
	if await ask(Line.GO_ON):
		settle(grid.at)
	else:
		_leave(false)


func show_party(shown: bool) -> void: ## Over the box, or away again.
	hand.hide()
	card.show({})
	sound(SLIDE)
	if shown:
		view.show_arrows(false)
		view.shade(true, false)
		panels.set_at(Board.PARTY, Vector2i(Gen5BoxPanels.LEFT.x, Gen5BoxPanels.BELOW))
	await slide_party(Gen5BoxPanels.LEFT if shown else Vector2i(Gen5BoxPanels.LEFT.x, Gen5BoxPanels.BELOW))
	beside = Beside.PARTY if shown else Beside.NOTHING
	settle(FIRST_MEMBER if shown else Place.BUTTON)


func slide_party(to: Vector2i) -> void:
	panels.slide(Board.PARTY, to, view.follow)
	await clock.settled()


func scrolled() -> bool: ## Whether the list of boxes went on, by a button or by the pen.
	var first: bool = grid.awake and grid.at == Place.ROW and pad.again(PokeButton.UP)
	var last: bool = grid.awake and grid.at == Place.ROW + Gen5BoxGrid.ROWS - 1 and pad.again(PokeButton.DOWN)
	if first or pad.touched_in(grid.areas[Place.ROWS_UP]):
		await scroll(-1)
	elif last or pad.touched_in(grid.areas[Place.ROWS_DOWN]):
		await scroll(1)
	elif pad.touched and SCROLLERS.any(func(area: Rect2i) -> bool: return area.has_point(pad.touch)):
		await _pull_list()
	else:
		return false
	return true


func scroll(way: int) -> void:
	sound(SELECT)
	list.move(way)
	await clock.settled()
	var row: int = grid.at - Place.ROW
	list.name_row(row if grid.awake and row >= 0 and row < Gen5BoxGrid.ROWS else NOBODY)


func _pull_list() -> void: ## By the pen, beside its pictures.
	grid.awake = false
	hand.hide()
	list.name_row(NOBODY)
	var pen: Vector2i = pad.touch
	while pad.touch != Gen4Pad.NO_TOUCH:
		var by: int = pen.y - pad.touch.y
		pen = pad.touch
		for time: int in 1 + absi(by) / Nds2d.TILE if absi(by) >= PULL else 0:
			await scroll(signi(by))
		await clock.stepped
	for row: int in Gen5BoxGrid.ROWS:
		if grid.areas[Place.ROW + row].has_point(pen):
			list.name_row(row)


func turn(way: int) -> void: ## To the next box, the hand on its name.
	sound(SELECT)
	if not menu.is_empty():
		forget()
		show_button()
		panels.slide_menu(false)
	if hand.held == null:
		card.show({})
	arrange(Place.TITLE)
	list.name_row(NOBODY)
	view.press_arrow(int(way > 0))
	if grid.awake or hand.held != null:
		hand.show_at(grid.spots[grid.at])
	await change_box(way, posmod(storage.current + way, storage.total()))


func change_box(way: int, box: int) -> void: ## [param box] comes from the side that [param way] points to.
	storage.current = box
	view.turn(way)
	await clock.settled()
	list.redraw()


func choose(slot: int, lifted: bool = false) -> void: ## [param lifted] by the pen, it has no menu before it is dropped again.
	chosen = slot
	menu = entries()
	card.show(view.mon(slot))
	panels.menu(menu)
	if lifted:
		return
	ring()
	await open_menu()


func open_menu(row: int = 0) -> void: ## The chosen one's, the hand on [param row].
	panels.slide_menu(true)
	arrange(Place.MENU + Gen5BoxPanels.MENU_ROWS - menu.size() + row)
	if grid.awake:
		hand.glide(grid.spots[grid.at])
	await clock.settled()
	note()
	point()


func ring() -> void: ## Around the one chosen, or what it holds.
	drop_item()
	view.unring()
	if mode != Mode.ITEMS:
		view.ring(chosen)
	elif int(view.mon(chosen)["item"]) != 0:
		item = Gen5BoxItems.icon_of(self, chosen)
		Gen5BoxItems.grow(self, item)


func drop_item() -> void:
	if item != null:
		item.free()
	item = null


func forget() -> void: ## Nobody is chosen any more.
	chosen = NOBODY
	menu = []
	view.unring()
	drop_item()
	unsay()


func _cancel() -> void:
	var slot: int = chosen
	sound(CANCEL)
	hand.glide(grid.spots[slot])
	await panels.press(Gen5BoxPanels.MENU_ROWS - 1)
	await close_menu()


func close_menu() -> void: ## The hand goes back to who was chosen.
	var slot: int = chosen
	forget()
	show_button()
	panels.slide_menu(false)
	arrange(slot)
	await clock.settled()
	point()


func entries() -> Array[Word]:
	match mode:
		Mode.DEPOSIT, Mode.WITHDRAW:
			return [Word.DEPOSIT if mode == Mode.DEPOSIT else Word.WITHDRAW, Word.SUMMARY, Word.MARKING, Word.RELEASE, Word.CANCEL]
		Mode.ITEMS:
			if int(view.mon(chosen)["item"]) != 0:
				return [Word.MOVE_ITEM, Word.BAG, Word.CANCEL]
			return [Word.GIVE, Word.CANCEL]
		Mode.BATTLE_BOX:
			return [Word.MOVE, Word.SUMMARY, Word.HELD_ITEMS, Word.CANCEL]
	return [Word.MOVE, Word.SUMMARY, Word.HELD_ITEMS, Word.MARKING, Word.RELEASE, Word.CANCEL]


func say(line: int, name: String = "", room: Room = Room.LINE) -> void: ## In place of the bar and its buttons, but for the last one beside a narrow message.
	bar.visible = room >= Room.NARROW
	bar.show(Gen5TouchBar.Round.CLOSE, false)
	panels.hide_button()
	panels.say(Gen4Text.filled(_texts[storage.line(line)], {0: name}), room)
	show_finder()


func unsay() -> void:
	panels.unsay()
	bar.visible = true
	bar.show(Gen5TouchBar.Round.CLOSE, not carries())
	show_finder()


func note() -> void: ## About the one chosen.
	var row: Dictionary = view.mon(chosen)
	if mode != Mode.ITEMS:
		say(Line.SELECTED, Gen5SummaryView.name_of(data, row))
	elif int(row["item"]) != 0:
		say(Line.HOLDS, String(data.item(int(row["item"]))["name"]))
	else:
		say(Line.CAN_HOLD)


func tell(line: int, name: String = "", refused: bool = false) -> void: ## Until a button or the pen is pressed.
	if refused:
		sound(REFUSE)
	hand.hide()
	say(line, name)
	await clock.stepped
	while not (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		await clock.stepped
	grid.awake = not pad.touched
	unsay()


func ask(line: int, name: String = "", on_no: bool = false) -> bool:
	hand.hide()
	show_tabs(false)
	say(line, name)
	var words: PackedStringArray = panels.words
	var buttons := Gen5Buttons.new(bottom, data, 0, [[words[Word.YES], 1], [words[Word.NO], 0]], QUESTION, QUESTION_WIDE)
	buttons.by_pen = not grid.awake
	buttons.point(int(on_no))
	var said: int = Gen5Buttons.NOTHING
	while said == Gen5Buttons.NOTHING:
		await clock.stepped
		said = buttons.step(pad)
		if buttons.heard != &"":
			sound(buttons.heard)
	grid.awake = not buttons.by_pen
	buttons.close()
	unsay()
	return said == 1


func set_summary(shown: bool, live: bool = true) -> void:
	_summary.visible = shown
	_summary.play(0 if live else 2)


func press_summary() -> void:
	await _press_tool(_summary)


func _press_tool(tool: Gen4Sprite) -> void:
	sound(DECIDE)
	tool.play(1, true)
	await clock.steps(Gen5BoxPanels.PRESSED)
	tool.play(0)


func find() -> void: ## The boxes come back as the search has them.
	await look_for()
	redraw()
	await reveal()


func look_for() -> void:
	await _press_tool(_finder)
	await visit(Gen5BoxSearchPage.new(data, state, search, mode == Mode.BATTLE_BOX))


func visit(page: Gen4Page) -> Dictionary: ## Its answer. All is drawn anew behind it, and the screens are dark still.
	fade(0, DARK, FADE_STEPS, 1)
	await clock.until(_still)
	return await super(page)


func see(slot: int) -> int: ## The summary of the one in [param slot], and of all who stand with them; answers whose was seen last.
	var first: int = FIRST_MEMBER if slot >= FIRST_MEMBER else 0
	var slots: Array = range(first, first + (Gen4State.MOST_PARTY if first > 0 else FIRST_MEMBER)).filter(
			func(one: int) -> bool: return not view.mon(one).is_empty() or one == slot)
	var rows: Array = slots.map(func(one: int) -> Dictionary: return storage.mon(view.place_of(one)))
	var told: Dictionary = await visit(Gen5SummaryPage.new(data, state, {"list": rows, "at": slots.find(slot)}))
	return slots[clampi(int(told.get("at", 0)), 0, slots.size() - 1)]


func redraw() -> void: ## After [method visit], everything as it was; [method reveal] is still to come.
	var place: int = grid.at
	var row: int = list.scroll
	item = null
	top.clear()
	bottom.clear()
	_draw()
	list.scroll = row
	_stand()
	settle(place)
	if chosen != NOBODY:
		card.show(view.mon(chosen))
		ring()
		note()


func reveal() -> void:
	fade(DARK, 0, FADE_STEPS, 1)
	await clock.until(_still)
