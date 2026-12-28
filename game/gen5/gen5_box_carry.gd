class_name Gen5BoxCarry
extends RefCounted
## Moving a Pokémon by the hand on Unova's box screen, beside the list of boxes or the party.

const Beside := Gen5BoxPage.Beside
const Board := Gen5BoxPanels.Board
const Place := Gen5BoxGrid.Place
const Says := Gen4Storage.Says
const Way := Gen5BoxPage.Way
const NOBODY: int = Gen5BoxPage.NOBODY
const NOWHERE: Vector2i = Gen4HeartGoldStorageView.NOWHERE
const RIGHT_BELOW := Vector2i(Gen5BoxPanels.RIGHT.x, Gen5BoxPanels.BELOW)

var page: Gen5BoxPage
var over: bool = false
var _from_party: bool = false ## It began with the party over the box, and ends so.
var _next: Gen5BoxCarry ## Another hand's, that goes on where this one ends.


func _init(shown: Gen5BoxPage) -> void:
	page = shown


func run(slot: int) -> void: ## [param slot] is lifted straight away, if it is somebody's.
	_from_party = page.beside == Beside.PARTY
	var start: int = slot if slot != NOBODY else page.grid.slot()
	if start == NOBODY:
		start = Gen5BoxPage.FIRST_MEMBER if _from_party else 0
	await _begin(start)
	if slot != NOBODY:
		await lift(slot)
	await _go_on()


func resume(from_party: bool) -> void: ## After the pen dropped somebody, or another hand was chosen.
	_from_party = from_party
	over = page.way == Way.MENU
	await _go_on()


func _go_on() -> void:
	_show_buttons()
	while not over:
		await page.clock.stepped
		await _hear()
	if _next != null:
		await _next.resume(_from_party)
	elif page.carries():
		await _end()


func _change(way: Way) -> void: ## Of what the hand does.
	if way == page.way:
		return
	page.sound(Gen5BoxPage.DECIDE)
	over = true
	if way != Way.MENU:
		page.way = way
		_next = page.carry()


func _begin(start: int) -> void:
	page.hand.hide()
	if not page.menu.is_empty():
		page.panels.slide_menu(false)
		page.forget()
		page.show_button()
		await page.clock.settled()
	page.sound(Gen5BoxPage.SLIDE)
	await come(_from_party)
	page.settle(start)


func come(slides: bool = false) -> void: ## The party or the list of boxes, to the right; with [param slides] from where it covers the box.
	if slides or page.mode == Gen5BoxPage.Mode.BATTLE_BOX:
		if not slides:
			page.panels.set_at(Board.PARTY, RIGHT_BELOW)
		await page.slide_party(Gen5BoxPanels.RIGHT)
		page.beside = Beside.MEMBERS
	else:
		page.list.open()
		await page.clock.settled()
		page.beside = Beside.LIST


func _end() -> void:
	var place: int = page.grid.slot()
	page.hand.hide()
	page.set_summary(false)
	page.list.name_row(NOBODY)
	page.sound(Gen5BoxPage.SLIDE)
	if page.beside == Beside.LIST:
		page.list.close()
		await page.clock.settled()
		if _from_party:
			page.panels.set_at(Board.PARTY, RIGHT_BELOW)
			await page.slide_party(Gen5BoxPanels.RIGHT)
	if _from_party:
		page.view.shade(true, false)
		page.view.show_arrows(false)
		await page.slide_party(Gen5BoxPanels.LEFT)
	elif page.beside == Beside.MEMBERS:
		await page.slide_party(RIGHT_BELOW)
	page.beside = Beside.PARTY if _from_party else Beside.NOTHING
	page.way = Way.MENU
	page.bar.enable(Gen5TouchBar.Round.RETURN, true)
	page.unsay()
	if place == NOBODY or (place >= Gen5BoxPage.FIRST_MEMBER) != _from_party:
		place = Gen5BoxPage.FIRST_MEMBER if _from_party else 0
	page.settle(place)


func _show_buttons() -> void:
	var empty: bool = page.hand.held == null
	page.bar.show(Gen5TouchBar.Round.CLOSE, false)
	page.bar.enable(Gen5TouchBar.Round.RETURN, empty)
	page.set_summary(true, not empty or not page.view.mon(page.grid.slot()).is_empty())


func _hear() -> void:
	var pad: Gen4Pad = page.pad
	var empty: bool = page.hand.held == null
	if empty and pad.hit(PokeButton.SELECT):
		_change(page.next_way())
		return
	if pad.hit(PokeButton.Y):
		await _see()
		return
	if page.finds() and pad.hit(PokeButton.START):
		await _find()
		return
	if await page.turned() or page.beside == Beside.LIST and await page.scrolled():
		_show_buttons()
		return
	if empty and pad.touched and Gen5BoxPage.slot_of(page.grid.touched(pad)) != NOBODY:
		page.list.name_row(NOBODY)
		await _touch(page.grid.touched(pad))
		_show_buttons()
		return
	var said: int = page.grid.step(pad)
	match said:
		Gen5BoxGrid.NOTHING:
			return
		Gen5BoxGrid.MOVED:
			page.moved()
			_name()
		Gen5BoxGrid.WOKEN:
			page.sound(Gen5BoxPage.SELECT)
			page.point()
			_name()
		Gen5BoxGrid.CANCEL, Place.BACK:
			await _back()
		_:
			await _press(said, empty)
	if not page.grid.awake:
		page.hand.hide()
	if page.carries():
		_show_buttons()


func _touch(slot: int) -> void: ## By the pen, with an empty hand.
	await Gen5BoxDrag.new(page).take(slot)


func _name() -> void: ## Of the box under the hand.
	var row: int = page.grid.at - Place.ROW
	page.list.name_row(row if row >= 0 and row < Gen5BoxGrid.ROWS else NOBODY)


func _back() -> void:
	if page.hand.held == null:
		await page.push(Gen5TouchBar.Round.RETURN)
		over = true
	elif page.grid.awake:
		await _drop(NOBODY)


func _press(place: int, empty: bool) -> void:
	if Gen5BoxPage.slot_of(place) != NOBODY:
		if not empty:
			await _drop(place)
		elif not page.view.mon(place).is_empty():
			await lift(place)
		return
	if place >= Place.ROW and place < Place.ROW + Gen5BoxGrid.ROWS:
		_name()
		if not empty:
			await _drop(place)
		else:
			page.card.show({})
			await Gen5BoxLists.visit(page, place - Place.ROW)
		return
	match place:
		Place.TITLE:
			if empty:
				page.sound(Gen5BoxPage.DECIDE)
				await Gen5BoxLists.new(page).boxes()
				over = true
		Place.LEFT, Place.RIGHT:
			await page.turn(-1 if place == Place.LEFT else 1)
		Place.BUTTON:
			await _switch()
		Place.SUMMARY:
			await _see()
		Place.SEARCH:
			await _find()
		Place.TAB, Place.TAB + 1, Place.TAB + 2:
			if empty:
				_change(page.way_of(place))


func _switch() -> void: ## The list of boxes for the party, or back.
	page.sound(Gen5BoxPage.DECIDE)
	if page.hand.held == null:
		page.card.show({})
	await page.panels.press(Board.BUTTON)
	page.hand.hide()
	page.sound(Gen5BoxPage.SLIDE)
	if page.beside == Beside.LIST:
		await to_party()
		page.settle(Gen5BoxPage.FIRST_MEMBER)
	else:
		await page.slide_party(RIGHT_BELOW)
		page.sound(Gen5BoxPage.SLIDE)
		await come()
		page.settle(Place.BUTTON)


func to_party() -> void: ## From the list.
	page.list.close()
	await page.clock.settled()
	page.sound(Gen5BoxPage.SLIDE)
	page.panels.set_at(Board.PARTY, RIGHT_BELOW)
	await page.slide_party(Gen5BoxPanels.RIGHT)
	page.beside = Beside.MEMBERS


func _see() -> void: ## The summary of the one in the hand, or under it.
	var held: bool = page.hand.held != null
	if not held and page.view.mon(page.grid.slot()).is_empty():
		return
	var from: Vector2i = page.view.absent[0] if held else NOWHERE
	await page.press_summary()
	if held:
		await page.visit(Gen5SummaryPage.new(page.data, page.state, {"list": [page.storage.mon(from)]}))
	else:
		page.grid.put(await page.see(page.grid.slot()))
	await _come_back(from)


func _find() -> void:
	var from: Vector2i = page.view.absent[0] if page.hand.held != null else NOWHERE
	await page.look_for()
	await _come_back(from)


func _come_back(from: Vector2i) -> void: ## From another page, with the one of [param from] in the hand.
	page.redraw()
	if from != NOWHERE:
		_hold(from)
	_show_buttons()
	await page.reveal()


func _hold(from: Vector2i) -> void: ## At once, on a screen drawn anew.
	var view: Gen5BoxView = page.view
	var row: Dictionary = page.storage.mon(from)
	view.absent = [from]
	view.fill_in()
	page.hand.hold(view.loose(row))
	view.ring_around(page.hand.held)
	page.card.show(row)


func lift(slot: int) -> void:
	var picture: Gen4Sprite = raise(slot)
	page.clock.play(Gen4HeartGoldStorageHand.REACH_TICKS, func(tick: int) -> void:
		if tick == Gen4HeartGoldStorageHand.REACH_TICKS:
			page.sound(Gen5BoxPage.LIFT))
	await page.hand.take(picture, false)


func raise(slot: int) -> Gen4Sprite: ## Its picture leaves its slot, for the hand or the pen.
	var view: Gen5BoxView = page.view
	var picture: Gen4Sprite = view.lift(slot)
	view.pictures[slot] = null
	view.absent = [view.place_of(slot)]
	view.ring_around(picture)
	return picture


func _drop(place: int) -> void: ## On a slot or a row of the list; for [constant NOBODY] back to where it came from.
	var from: Vector2i = page.view.absent[0]
	if place >= Place.ROW and not takes_in(place - Place.ROW):
		page.sound(Gen5BoxPage.REFUSE)
		return
	var refused: Says = await settle_on(place)
	if refused != Says.NOTHING:
		page.grid.put(Gen5BoxView.slot_of(from))
		await page.tell(page.storage.refusal(refused, true), "", true)
	over = page.way == Way.MENU
	page.settle(page.grid.at)


func takes_in(row: int) -> bool: ## Whether the box on [param row] is another one, with room.
	var box: int = page.list.box_at(row)
	return box != page.storage.current and page.storage.free_slot(box) >= 0


func settle_on(place: int, held: Gen4Sprite = null) -> Says: ## Or back to its own place, if that is refused. The pen has it as [param held].
	var storage: Gen5Storage = page.storage
	var from: Vector2i = page.view.absent[0]
	var to: Vector2i = from
	var gone: Vector2i = NOWHERE
	var refused: Says = Says.NOTHING
	if place >= Place.ROW:
		to = Vector2i(page.list.box_at(place - Place.ROW), 0)
		refused = storage.refuses_sending(from, to.x)
		to.y = storage.free_slot(to.x)
		gone = page.list.spot(place - Place.ROW)
	elif place != NOBODY:
		to = page.view.place_of(place)
		refused = storage.refuses_move(from, to)
		if from.x >= 0 and from.x != storage.current:
			gone = Gen5BoxView.TURN_ARROWS[int(storage.current < from.x)]
	if refused != Says.NOTHING or to == from:
		to = from
		gone = NOWHERE
		await _come_home(from)
	await put(to, gone, held)
	page.list.redraw()
	return refused


func _come_home(from: Vector2i) -> void: ## Its place comes to view.
	if from.x == Gen4Storage.PARTY and page.beside == Beside.LIST:
		page.list.name_row(NOBODY)
		page.sound(Gen5BoxPage.SLIDE)
		await to_party()
		page.arrange(page.grid.at)
	elif from.x != Gen4Storage.PARTY and from.x != page.storage.current:
		await page.change_box(Gen5Storage.direction(page.storage.current, from.x, page.storage.total()), from.x)


func put(to: Vector2i, gone: Vector2i = NOWHERE, held: Gen4Sprite = null) -> void: ## Whoever leaves the box and the party in its stead flies to [param gone].
	var view: Gen5BoxView = page.view
	var from: Vector2i = view.absent[0]
	view.carried = [[page.storage.mon(from), held if held != null else page.hand.open()]]
	await view.rearrange(func() -> void:
		view.absent = []
		if to != from:
			page.storage.move(from, to), gone)
	view.unring()
	page.sound(Gen5BoxPage.DROP)
