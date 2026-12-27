class_name Gen5BoxFlow
extends RefCounted

## What the menu of one Pokémon does on Unova's box screen, but for its item ([Gen5BoxItems]): its
## summary, its markings, letting it go, and the ways of storing and withdrawing it.

const Board := Gen5BoxPanels.Board
const Word := Gen5BoxPanels.Word
const Place := Gen5BoxGrid.Place
const Region := Gen5BoxGrid.Region
const Line := Gen5BoxPage.Line
const MARKS: int = 6
const MARKS_ROW: int = 14
const MARK_AT := Vector2i(31, 8) ## Of the first on its panel.
const MARK_STEP := Vector2i(32, 24)
enum Said { RELEASE = 2, RELEASED, GOODBYE, MARK = 32 }

var page: Gen5BoxPage
var _marks: Array[Gen4Sprite] = []


func _init(shown: Gen5BoxPage) -> void:
	page = shown


func run(word: Word) -> void:
	match word:
		Word.MOVE:
			await page.carry().run(page.chosen)
		Word.SUMMARY:
			page.chosen = await page.see(page.chosen)
			page.redraw()
			await page.reveal()
		Word.MARKING:
			await _mark()
		Word.RELEASE:
			await _release()
		Word.WITHDRAW:
			await _withdraw()
		Word.DEPOSIT:
			await _deposit()


func shut() -> void: ## The menu slides away, for something else to happen to the one chosen.
	page.hand.hide()
	page.unsay()
	page.panels.slide_menu(false)
	await page.clock.settled()


func reopen(word: Word) -> void: ## With the hand on [param word].
	page.view.shade(page.beside == Gen5BoxPage.Beside.PARTY, false)
	page.view.show_arrows(page.beside != Gen5BoxPage.Beside.PARTY)
	await page.open_menu(maxi(page.menu.find(word), 0))


func refuse(line: int, word: Word) -> void:
	await page.tell(line, "", true)
	await reopen(word)


func _alone() -> void: ## All the others are dim.
	page.view.show_arrows(false)
	page.view.shade(true, true, page.chosen)
	page.show_tabs(false)


func _done(slot: int) -> void: ## Nobody is chosen any more, the hand on [param slot].
	page.forget()
	page.settle(slot)


# The markings.


func _mark() -> void:
	await shut()
	var place: Vector2i = page.view.place_of(page.chosen)
	var marks: int = int(page.storage.mon(place)["markings"])
	Gen5Common.load_colours(page.data, page.bottom.sprite_colours, Gen5Common.Icons.MARKS, MARKS_ROW)
	for mark: int in MARKS:
		_marks.append(page.bottom.sprite(Gen5Common.cells(page.data, Gen5Common.Icons.MARKS), 0, Vector2i.ZERO, 1, 10))
		_marks[mark].row = MARKS_ROW
	_show_marks(marks)
	page.sound(Gen5BoxPage.SLIDE)
	page.panels.go(Board.MARKS, true, _follow)
	await page.clock.settled()
	page.grid.arrange([Region.MARKS], 0, Place.MARK)
	page.point()
	_alone()
	page.say(Said.MARK)
	var chosen: int = await _toggle(marks)
	if chosen >= 0:
		page.storage.mark(place, chosen)
		page.card.show(page.storage.mon(place))
	page.sound(Gen5BoxPage.DECIDE if chosen >= 0 else Gen5BoxPage.CANCEL)
	await page.panels.press(Board.MARKS, Gen5BoxPanels.CONFIRM if chosen >= 0 else Gen5BoxPanels.DISMISS)
	page.hand.hide()
	page.unsay()
	page.sound(Gen5BoxPage.SLIDE)
	page.panels.go(Board.MARKS, false, _follow)
	await page.clock.settled()
	for sprite: Gen4Sprite in _marks:
		sprite.free()
	_marks.clear()
	await reopen(Word.MARKING)


func _toggle(marks: int) -> int: ## The markings once they are confirmed, or -1.
	while true:
		await page.clock.stepped
		var said: int = page.grid.step(page.pad)
		match said:
			Gen5BoxGrid.NOTHING:
				continue
			Gen5BoxGrid.MOVED:
				page.moved()
			Gen5BoxGrid.WOKEN:
				page.sound(Gen5BoxPage.SELECT)
				page.point()
			Gen5BoxGrid.CANCEL, Place.DISMISS:
				return -1
			Place.CONFIRM:
				return marks
			_:
				page.sound(Gen5BoxPage.DECIDE)
				marks ^= 1 << said - Place.MARK
				_show_marks(marks)
		if not page.grid.awake:
			page.hand.hide()
	return -1


func _show_marks(marks: int) -> void:
	for mark: int in MARKS:
		_marks[mark].play(mark * 2 + (marks >> mark & 1))
	_follow()


func _follow() -> void:
	for mark: int in _marks.size():
		_marks[mark].position = page.panels.at(Board.MARKS) * Nds2d.TILE + MARK_AT - Vector2i(8, 0) + Vector2i(mark % 2, mark / 2) * MARK_STEP


# Letting go.


func _release() -> void:
	await shut()
	var view: Gen5BoxView = page.view
	var slot: int = page.chosen
	var place: Vector2i = view.place_of(slot)
	var name: String = Gen5SummaryView.name_of(page.data, page.storage.mon(place))
	_alone()
	var refused: Gen4Storage.Says = page.storage.refuses_release(place)
	if refused != Gen4Storage.Says.NOTHING:
		await refuse(page.storage.refusal(refused), Word.RELEASE)
		return
	if not await page.ask(Said.RELEASE, "", true):
		await reopen(Word.RELEASE)
		return
	view.unring()
	await view.shrink(slot, false)
	await page.tell(Said.RELEASED, name)
	await page.tell(Said.GOODBYE, name)
	view.shade(page.beside == Gen5BoxPage.Beside.PARTY, false)
	await view.rearrange(func() -> void: page.storage.release(place))
	_done(slot)


# From the box to the party and back.


func _withdraw() -> void:
	await shut()
	var slot: int = page.chosen
	var place: Vector2i = page.view.place_of(slot)
	if page.storage.party.size() >= Gen4State.MOST_PARTY:
		await refuse(Line.PARTY_FULL, Word.WITHDRAW)
		return
	page.sound(Gen5BoxPage.SLIDE)
	page.panels.set_at(Board.PARTY, Vector2i(Gen5BoxPanels.RIGHT.x, Gen5BoxPanels.BELOW))
	await page.slide_party(Gen5BoxPanels.RIGHT)
	page.view.unring()
	await page.view.rearrange(func() -> void: page.storage.move(place, Vector2i(Gen4Storage.PARTY, page.storage.party.size())))
	page.sound(Gen5BoxPage.DROP)
	page.card.show({})
	page.sound(Gen5BoxPage.SLIDE)
	await page.slide_party(Vector2i(Gen5BoxPanels.RIGHT.x, Gen5BoxPanels.BELOW))
	_done(slot)


func _deposit() -> void:
	await shut()
	var slot: int = page.chosen
	var place: Vector2i = page.view.place_of(slot)
	var refused: Gen4Storage.Says = page.storage.refuses_store(place)
	if refused != Gen4Storage.Says.NOTHING:
		page.view.unring()
		await page.tell(page.storage.refusal(refused), "", true)
		_done(slot)
		return
	var carry := Gen5BoxCarry.new(page)
	page.forget()
	page.hand.show_at(page.grid.spots[slot])
	await carry.lift(slot)
	page.sound(Gen5BoxPage.SLIDE)
	await page.slide_party(Vector2i(Gen5BoxPanels.LEFT.x, Gen5BoxPanels.BELOW))
	_offer()
	page.hand.glide(page.grid.spots[Place.TITLE])
	await page.clock.settled()
	page.view.show_arrows(true)
	page.say(Line.WHICH_BOX, "", Gen5BoxPanels.Room.PROMPT)
	var stays: bool = not await _pick_box()
	page.unsay()
	page.view.show_arrows(false)
	var to: Vector2i = place if stays else Vector2i(page.storage.current, page.storage.free_slot(page.storage.current))
	page.arrange(slot)
	page.hand.glide(page.grid.spots[slot if stays else to.y])
	await page.clock.settled()
	if stays:
		page.sound(Gen5BoxPage.SLIDE)
		await page.slide_party(Gen5BoxPanels.LEFT)
	await carry.put(to)
	if not stays:
		page.hand.hide()
		page.card.show({})
		page.sound(Gen5BoxPage.SLIDE)
		await page.slide_party(Gen5BoxPanels.LEFT)
	page.settle(slot)


func _offer() -> void:
	page.grid.arrange([Region.TITLE, Region.INSIDE, Region.BACK], 0, Place.TITLE)


func _pick_box() -> bool: ## False when it stays in the party after all.
	while true:
		await page.clock.stepped
		if await page.turned():
			_offer()
			continue
		match page.grid.step(page.pad):
			Gen5BoxGrid.WOKEN:
				page.sound(Gen5BoxPage.SELECT)
			Gen5BoxGrid.CANCEL, Place.BACK:
				await page.push(Gen5TouchBar.Round.RETURN)
				return false
			Place.LEFT:
				await page.turn(-1)
				_offer()
			Place.RIGHT:
				await page.turn(1)
				_offer()
			Place.TITLE, Place.INSIDE:
				if page.storage.free_slot(page.storage.current) >= 0:
					page.sound(Gen5BoxPage.DECIDE)
					return true
				await page.tell(Line.BOX_FULL, "", true)
				page.say(Line.WHICH_BOX, "", Gen5BoxPanels.Room.PROMPT)
	return false
