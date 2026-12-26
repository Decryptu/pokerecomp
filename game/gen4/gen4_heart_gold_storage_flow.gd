class_name Gen4HeartGoldStorageFlow
extends RefCounted

## What the menu of one Pokémon does on Johto's box screen (pokeheartgold's overlay 14): storing,
## withdrawing, marking, releasing, its items and its summary.

const Board := Gen4HeartGoldStoragePanels.Board
const Word := Gen4HeartGoldStoragePanels.Word
const Part := Gen4HeartGoldStorageGrid.Part
const Layout := Gen4HeartGoldStorageGrid.Layout
const NOBODY: int = Gen4HeartGoldStorageView.NOBODY
const PARTY: int = Gen4Storage.PARTY
const HINT_MARK: int = 35 ## Among the messages.

var page: Gen4HeartGoldStoragePage
var storage: Gen4Storage
var view: Gen4HeartGoldStorageView
var panels: Gen4HeartGoldStoragePanels
var _entry: int = 0 ## Of the menu, where the hand comes back to.


func _init(shown: Gen4HeartGoldStoragePage) -> void:
	page = shown
	storage = page.storage
	view = page.view
	panels = page.panels


func _mon() -> Dictionary:
	return view.mon(page.chosen)


func run(entry: int) -> void:
	_entry = entry
	var words: Array[Word] = page.entries()
	var word: Word = words[entry]
	var full: bool = word == Word.WITHDRAW and storage.state.party.size() >= Gen4State.MOST_PARTY
	page.sound(Gen4HeartGoldStoragePage.SOUND_REFUSE if full else Gen4HeartGoldStoragePage.SOUND_CHOOSE)
	await panels.press((Board.MENU + Gen4HeartGoldStoragePanels.MENU_ROWS - words.size() + entry) as Board)
	page.hand.hide()
	match word:
		Word.DEPOSIT:
			await _store()
		Word.WITHDRAW:
			await _withdraw()
		Word.MOVE:
			await _move()
		Word.SUMMARY:
			await _summary()
		Word.MARKING:
			await _mark()
		Word.RELEASE:
			await _release()
		Word.HELD_ITEMS:
			await _held_item()
		Word.GIVE:
			await _give()
		Word.BAG:
			await _put_away()


func _refused(what: Gen4Storage.Says) -> bool:
	if what == Gen4Storage.Says.NOTHING:
		return false
	await page.tell(what, "", true)
	return true


func _again() -> void: ## The menu is back.
	view.shade(page.screen == Gen4HeartGoldStoragePage.Screen.PARTY, false)
	page.show_arrows(page.screen == Gen4HeartGoldStoragePage.Screen.BOX)
	page.note()
	page.open_menu(true)
	await page.clock.settled()
	page.grid.lay_out(page.layout())
	page.grid.put(page.grid.place_of(Part.MENU, _entry))
	page.point()


func _done(place: int, bare: bool) -> void: ## Without a menu: whoever was chosen is no longer there.
	page.chosen = NOBODY
	view.unring()
	page.show_feet(page.feet())
	await page.clock.settled()
	page.settle(place, bare)


func _move() -> void: ## The one entry that goes to the list, with the Pokémon already in hand if a button chose it.
	var slot: int = page.chosen
	var carried: bool = page.grid.awake
	page.chosen = NOBODY
	view.unring()
	page.open_menu(false)
	await page.go_to(Gen4HeartGoldStoragePage.Screen.LIST, slot)
	if carried:
		await Gen4HeartGoldStorageLists.new(page).carry(slot)


func _withdraw() -> void: ## `ov14_021F13B0`
	if storage.state.party.size() >= Gen4State.MOST_PARTY:
		panels.drop_menu()
		await page.tell(Gen4Storage.Says.PARTY_FULL)
		await _again()
		return
	var slot: int = page.chosen
	page.hush()
	view.unring()
	page.open_menu(false)
	page.card.slide_flap(false)
	await page.clock.settled()
	await show_party()
	page.sound(Gen4HeartGoldStoragePage.SOUND_PLACE)
	await view.rearrange(func() -> void: storage.move(Vector2i(storage.current, slot), Vector2i(PARTY, storage.state.party.size())))
	await hide_party()
	await _done(slot, true)


func show_party() -> void: ## Beside the box, for one who comes to it.
	panels.set_at(Board.PARTY, Vector2i(Gen4HeartGoldStoragePanels.RIGHT, panels.at(Board.PARTY).y))
	panels.slide(Board.PARTY, Vector2i(Gen4HeartGoldStoragePanels.RIGHT, 6), view.follow)
	await page.clock.settled()


func hide_party() -> void:
	panels.slide(Board.PARTY, Vector2i(panels.at(Board.PARTY).x, 24), view.follow)
	await page.clock.settled()


func _store() -> void: ## `ov14_021F1414`
	page.hush()
	page.open_menu(false)
	await page.clock.settled()
	if await _refused(storage.refuses_store(view.place_of(page.chosen))):
		await _again()
		return
	view.shade(true, true, page.chosen)
	var slot: int = page.chosen
	var box: int = await Gen4HeartGoldStorageLists.new(page).pick_box(storage.current)
	if box < 0:
		await _again()
		return
	view.shade(true, false)
	view.unring()
	var home: Vector2i = panels.at(Board.PARTY)
	panels.slide(Board.PARTY, Vector2i(Gen4HeartGoldStoragePanels.RIGHT, home.y), view.follow)
	await page.clock.settled()
	if box != storage.current:
		var way: int = 1 if box > storage.current else -1
		storage.current = box
		view.turn(way)
		await page.clock.settled()
	await view.rearrange(func() -> void: storage.store(view.place_of(slot), box))
	page.sound(Gen4HeartGoldStoragePage.SOUND_PLACE)
	panels.slide(Board.PARTY, home, view.follow)
	await page.clock.settled()
	await _done(0, false)


func _release() -> void: ## `ov14_021F0AAC`
	page.show_arrows(false)
	page.open_menu(false)
	await page.clock.settled()
	var place: Vector2i = view.place_of(page.chosen)
	view.shade(place.x != PARTY or page.screen == Gen4HeartGoldStoragePage.Screen.PARTY, true, page.chosen)
	if await _refused(storage.refuses_release(place)):
		await _again()
		return
	if not await page.ask(Gen4Storage.Says.RELEASE, "", true):
		await _again()
		return
	var name: String = _mon()["nickname"]
	var kept: bool = storage.comes_back(place)
	page.card.slide_flap(false)
	view.unring()
	await view.shrink(page.chosen, kept)
	await page.tell(Gen4Storage.Says.CAME_BACK if kept else Gen4Storage.Says.RELEASED, name)
	await page.tell(Gen4Storage.Says.WORRIED if kept else Gen4Storage.Says.GOODBYE, name)
	if kept:
		page.ring()
		page.card.slide_flap(true)
		await _again()
		return
	view.shade(page.screen == Gen4HeartGoldStoragePage.Screen.PARTY, false)
	page.card.show({})
	await view.rearrange(func() -> void: storage.release(place))
	await _done(place.y, true)


func _mark() -> void: ## `ov14_021EBDE8`
	var marks: int = int(_mon().get("markings", 0))
	page.open_menu(false)
	await page.clock.settled()
	page.hush()
	panels.marks(marks)
	view.shade(true, true, page.chosen)
	panels.go(Board.MARKS, true)
	await page.clock.settled()
	page.say(HINT_MARK, "", Gen4HeartGoldStoragePage.ABOVE)
	page.grid.lay_out(Layout.MARKS)
	page.point()
	var part := Vector2i.ZERO
	while part.x != Part.DO and part.x != Part.CLOSE:
		await page.clock.stepped
		part = heard()
		if part.x == Part.MARK:
			page.sound(Gen4HeartGoldStoragePage.SOUND_CHOOSE)
			marks ^= 1 << part.y
			panels.marks(marks)
	page.sound(Gen4HeartGoldStoragePage.SOUND_CHOOSE if part.x == Part.DO else Gen4HeartGoldStoragePage.SOUND_MOVE)
	await panels.press(Board.MARKS, Gen4HeartGoldStoragePanels.CONFIRM if part.x == Part.DO else Gen4HeartGoldStoragePanels.FOOT)
	if part.x == Part.DO:
		storage.mark(view.place_of(page.chosen), marks)
	page.hush()
	page.hand.hide()
	panels.go(Board.MARKS, false)
	await page.clock.settled()
	page.card.draw_marks()
	await _again()


func heard() -> Vector2i: ## The part of the layout that is chosen, [constant Part.CLOSE] for B; the hand moves meanwhile.
	var said: int = page.grid.step(page.pad)
	if said == Gen4HeartGoldStorageGrid.MOVED or said == Gen4HeartGoldStorageGrid.WOKEN:
		page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
		page.point()
	elif said >= 0:
		page.point()
		return page.grid.part(said)
	return Vector2i(Part.CLOSE, 0) if said == Gen4HeartGoldStorageGrid.CANCEL else Vector2i.ZERO


func _summary() -> void:
	page.chosen = await summary(page.chosen)
	await page.redraw()


func summary(slot: int) -> int: ## Of everyone in the same box or party. Answers who was looked at last.
	var first: int = Gen4HeartGoldStorageView.FIRST_MEMBER if slot >= Gen4HeartGoldStorageView.FIRST_MEMBER else 0
	var slots: Array = range(first, Gen4HeartGoldStorageView.SLOTS if first > 0 else Gen4HeartGoldStorageView.FIRST_MEMBER).filter(func(one: int) -> bool: return not view.mon(one).is_empty())
	var told: Dictionary = await page.visit(Gen4SummaryPage.open_for(page.data, page.state, {"list": slots.map(view.mon), "at": slots.find(slot)}))
	return slots[clampi(int(told.get("at", slots.find(slot))), 0, slots.size() - 1)]


# Items.


func _name(item: int) -> String:
	return page.data.gen4_names(&"item_names")[item]


func _held_item() -> void: ## `ov14_021F0910`
	var item: int = _mon()["item"]
	if not _mon()["egg"] and item == 0:
		await _give()
		return
	page.open_menu(false)
	await page.clock.settled()
	if _mon()["egg"] or Gen4Storage.is_mail(item):
		await _refused(Gen4Storage.Says.EGG_ITEM if _mon()["egg"] else Gen4Storage.Says.KEEPS_MAIL)
	elif await page.ask(Gen4Storage.Says.TAKE, _name(item)):
		var refused: Gen4Storage.Says = storage.to_bag(view.place_of(page.chosen))
		_changed()
		await page.tell(refused if refused != Gen4Storage.Says.NOTHING else Gen4Storage.Says.TOOK, _name(item), refused != Gen4Storage.Says.NOTHING)
	await _again()


func _changed() -> void: ## What the chosen one holds, and its form with it.
	view.refresh(page.chosen)
	page.ring()
	page.panels.menu(page.entries())
	page.card.refresh(_mon())


func _give() -> void: ## Out of the bag.
	if _mon()["egg"]:
		page.open_menu(false)
		await page.clock.settled()
		await _refused(Gen4Storage.Says.EGG_ITEM)
		await _again()
		return
	var told: Dictionary = await page.visit(Gen4BagPage.for_game(page.data, page.state, {"mode": Gen4BagRules.Mode.GIVE, "pockets": Gen4Storage.POCKETS}))
	var item: int = int(told.get("item", 0))
	var refused: Gen4Storage.Says = storage.give_from_bag(view.place_of(page.chosen), item) if item != 0 else Gen4Storage.Says.NOTHING
	await page.redraw(item == 0)
	view = page.view
	panels = page.panels
	if item != 0:
		await page.tell(refused if refused != Gen4Storage.Says.NOTHING else Gen4Storage.Says.NOW_HOLDS, _name(item), refused != Gen4Storage.Says.NOTHING)
	if view.holders:
		await page.let_go()
	elif item != 0:
		await _again()


func _put_away() -> void: ## `ov14_021F1EB8`
	var item: int = _mon()["item"]
	page.open_menu(false)
	await page.clock.settled()
	if Gen4Storage.is_mail(item):
		await _refused(Gen4Storage.Says.KEEPS_MAIL)
	elif await page.ask(Gen4Storage.Says.PUT_AWAY, _name(item)):
		var refused: Gen4Storage.Says = storage.to_bag(view.place_of(page.chosen))
		_changed()
		await page.tell(refused if refused != Gen4Storage.Says.NOTHING else Gen4Storage.Says.PUT_IN_BAG, _name(item), refused != Gen4Storage.Says.NOTHING)
	await page.let_go()
