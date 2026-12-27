class_name Gen5BoxLists
extends RefCounted

## What the open box's name leads to on Unova's box screen: going to another box, its wallpaper and
## its name.

const Word := Gen5BoxPanels.Word
const Place := Gen5BoxGrid.Place
const Region := Gen5BoxGrid.Region
const Line := Gen5BoxPage.Line
const Beside := Gen5BoxPage.Beside
const ROWS: int = Gen5BoxPanels.MENU_ROWS
const THEMES: Array[Word] = [35, 36, 37, 38]
const PAPERS: Array[Word] = [41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56]
const SPECIAL := 57 as Word
const SPECIAL_PAPERS: Array[Word] = [58, 59, 60, 61, 62, 63, 64, 65]
const A_PAGE: int = 4

var page: Gen5BoxPage


func _init(shown: Gen5BoxPage) -> void:
	page = shown


func boxes() -> void: ## From whatever is open to the menu about the box, and then on.
	page.hand.hide()
	page.card.show({})
	page.view.show_arrows(false)
	page.show_tabs(false)
	page.list.name_row(Gen5BoxPage.NOBODY)
	if not page.menu.is_empty():
		page.forget()
		page.panels.slide_menu(false)
	elif page.beside == Beside.LIST:
		page.list.close()
	elif page.beside == Beside.MEMBERS:
		page.panels.slide(Gen5BoxPanels.Board.PARTY, Vector2i(Gen5BoxPanels.RIGHT.x, Gen5BoxPanels.BELOW), page.view.follow)
	page.panels.hide_button()
	await page.clock.settled()
	page.beside = Beside.NOTHING
	page.quick = false
	page.set_summary(false)
	match await _pick([Word.SWITCH, Word.WALLPAPER, Word.NAME, Word.QUIT], Line.WHAT):
		0:
			await _jump()
		1:
			await _themes()
		2:
			await _rename()
			return
	page.unsay()
	page.settle(Place.TITLE)


func _pick(words: Array[Word], line: int) -> int: ## The row chosen of a menu that comes in, and goes; the last leaves.
	page.hand.hide()
	page.panels.menu(words)
	page.panels.slide_menu(true)
	await page.clock.settled()
	page.view.shade(true, false)
	page.say(line)
	var row: int = await _choose(words.size())
	await _shut()
	return row


func _shut() -> void:
	page.hand.hide()
	page.unsay()
	page.panels.hide_button()
	page.panels.slide_menu(false)
	await page.clock.settled()


func _choose(count: int, from: int = 0) -> int:
	page.grid.arrange([], count, Place.MENU + ROWS - count + from)
	_point()
	while true:
		await page.clock.stepped
		var said: int = page.grid.step(page.pad)
		match said:
			Gen5BoxGrid.NOTHING:
				continue
			Gen5BoxGrid.MOVED:
				page.sound(Gen5BoxPage.SELECT)
				page.hand.glide(page.grid.spots[page.grid.at])
			Gen5BoxGrid.WOKEN:
				page.sound(Gen5BoxPage.SELECT)
				_point()
			_:
				var row: int = ROWS - 1 if said == Gen5BoxGrid.CANCEL else said - Place.MENU
				page.sound(Gen5BoxPage.CANCEL if row == ROWS - 1 else Gen5BoxPage.DECIDE)
				await page.panels.press(row)
				return row - ROWS + count
	return count - 1


func _point() -> void:
	if page.grid.awake:
		page.hand.show_at(page.grid.spots[page.grid.at])
	else:
		page.hand.hide()


# To another box.


func _jump() -> void:
	page.sound(Gen5BoxPage.SLIDE)
	page.list.open()
	await page.clock.settled()
	page.list.name_row(0)
	page.grid.arrange([Region.LIST, Region.BACK], 0, Place.ROW)
	_point()
	page.say(Line.JUMP, "", Gen5BoxPanels.Room.NARROW)
	await _go_about()
	page.hand.hide()
	page.unsay()
	page.list.close()
	page.sound(Gen5BoxPage.SLIDE)
	await page.clock.settled()


func _go_about() -> void:
	while true:
		await page.clock.stepped
		if await page.scrolled():
			continue
		var said: int = page.grid.step(page.pad)
		match said:
			Gen5BoxGrid.NOTHING:
				continue
			Gen5BoxGrid.MOVED:
				page.sound(Gen5BoxPage.SELECT)
				page.hand.glide(page.grid.spots[page.grid.at])
				page.list.name_row(said_row())
			Gen5BoxGrid.WOKEN:
				page.sound(Gen5BoxPage.SELECT)
				_point()
			Gen5BoxGrid.CANCEL, Place.BACK:
				await page.push(Gen5TouchBar.Round.RETURN)
				return
			_:
				_point()
				await visit(page, said_row())


func said_row() -> int:
	return page.grid.at - Place.ROW


static func visit(page_shown: Gen5BoxPage, row: int) -> void: ## The box on [param row] of the list becomes the open one.
	var box: int = page_shown.list.box_at(row)
	page_shown.sound(Gen5BoxPage.SELECT)
	if box != page_shown.storage.current:
		page_shown.list.name_row(Gen5BoxPage.NOBODY)
		await page_shown.change_box(Gen5Storage.direction(page_shown.storage.current, box, page_shown.storage.total()), box)
	page_shown.list.name_row(row)


# The wallpaper.


func _themes() -> void:
	while true:
		var words: Array[Word] = THEMES.duplicate()
		var special: int = int(page.storage.special_papers(false))
		if special != 0:
			words.push_front(SPECIAL)
		words.append(Word.BACK)
		var theme: int = await _pick(words, Line.THEME)
		if theme == words.size() - 1:
			return
		if theme < special:
			await _special()
		else:
			var first: int = (theme - special) * A_PAGE
			await _papers(PAPERS.slice(first, first + A_PAGE), first)


func _special() -> void: ## On two pages, when the other four were given too.
	var second: int = 0
	while second >= 0:
		var words: Array[Word] = SPECIAL_PAPERS.slice(second * A_PAGE, (second + 1) * A_PAGE)
		if page.storage.special_papers(true):
			words.append(Word.NEXT if second == 0 else Word.PREVIOUS)
		second = second ^ 1 if await _papers(words, Gen5Storage.PAPERS + second * A_PAGE) else -1


func _papers(words: Array[Word], first: int) -> bool: ## Whether the other page was asked for.
	words = words + ([Word.BACK] as Array[Word])
	page.hand.hide()
	page.panels.menu(words)
	page.panels.slide_menu(true)
	await page.clock.settled()
	page.say(Line.PAPER)
	var row: int = 0
	while true:
		row = await _choose(words.size(), row)
		if row >= A_PAGE:
			break
		page.hand.hide()
		await page.view.whiten(func() -> void:
			page.storage.paper(page.storage.current, first + row)
			page.view.repaint())
	await _shut()
	return row < words.size() - 1


func _rename() -> void:
	var box: int = page.storage.current
	var told: Dictionary = await page.visit(Gen5NamingPage.new(page.data, page.state, Gen5NamingPage.Kind.BOX, {"text": page.storage.name_of(box)}))
	if String(told.get("name", "")) != "":
		page.storage.rename(box, told["name"])
	page.grid.put(Place.TITLE)
	page.redraw()
	await page.reveal()
