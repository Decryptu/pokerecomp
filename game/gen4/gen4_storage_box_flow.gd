class_name Gen4StorageBoxFlow
extends RefCounted

## What is done with Sinnoh's boxes themselves: the menu of their name, and the dials of the lower
## screen (`application_manager.c`, `BoxHeaderMenuAction` to `MarkingsFilterAction`).

const THEMES: Array[int] = [Gen4StorageMenu.Item.SCENERY_1, Gen4StorageMenu.Item.SCENERY_2, Gen4StorageMenu.Item.SCENERY_3, Gen4StorageMenu.Item.ETCETERA]
const A_PAGE: int = 4
const JUMP_WAIT: int = 20

var page: Gen4StoragePage
var storage: Gen4Storage


func _init(shown: Gen4StoragePage) -> void:
	page = shown
	storage = page.storage


func header() -> void:
	var entries: Array[int] = [Gen4StorageMenu.Item.JUMP, Gen4StorageMenu.Item.WALLPAPER, Gen4StorageMenu.Item.NAME, Gen4StorageMenu.Item.HEADER_CANCEL]
	if page.compare != null:
		entries = [Gen4StorageMenu.Item.JUMP, Gen4StorageMenu.Item.HEADER_CANCEL]
	var chosen: int = entries[0]
	page.sound(Gen4StoragePage.SOUND_CHOOSE)
	if not page.cursor.fast:
		page.menu.say(Gen4Storage.Says.WHAT)
		chosen = await page.choose(entries)
	match chosen:
		Gen4StorageMenu.Item.JUMP:
			await _jump()
		Gen4StorageMenu.Item.WALLPAPER:
			await _paper()
		Gen4StorageMenu.Item.NAME:
			await _rename()
		_:
			page.menu.close()


func _jump() -> void:
	page.menu.close()
	var box: int = await page.pick_box(storage.current, Gen4Storage.Says.JUMP, func(_asked: int) -> bool: return true)
	page.menu.close()
	if box >= 0 and box != storage.current:
		page.popup.close()
		await page.turn_to(box)
	else:
		await page.popup.close()


func _paper() -> void: ## `WallpaperMenu`
	var theme: int = THEMES[0]
	while true:
		var gifts: Array[int] = storage.gifts()
		var themes: Array[int] = THEMES.duplicate()
		for row: int in ceili(float(gifts.size()) / A_PAGE):
			themes.append(Gen4StorageMenu.Item.FRIENDS_1 + row)
		page.menu.say(Gen4Storage.Says.THEME)
		theme = await page.choose(themes, themes.find(theme))
		if theme == Gen4StorageMenu.BACK:
			page.menu.close()
			return
		var papers: Array[int] = []
		if theme >= Gen4StorageMenu.Item.FRIENDS_1:
			papers = gifts.slice((theme - Gen4StorageMenu.Item.FRIENDS_1) * A_PAGE, (theme - Gen4StorageMenu.Item.FRIENDS_1 + 1) * A_PAGE)
		else:
			papers.assign(range((theme - THEMES[0]) * A_PAGE, (theme - THEMES[0] + 1) * A_PAGE))
		page.menu.say(Gen4Storage.Says.WALLPAPER)
		var entries: Array[int] = []
		entries.assign(papers.map(func(paper: int) -> int: return Gen4StorageMenu.Item.FIRST_PAPER + paper))
		var chosen: int = await page.choose(entries)
		if chosen != Gen4StorageMenu.BACK:
			page.menu.close()
			storage.paper(storage.current, chosen - Gen4StorageMenu.Item.FIRST_PAPER)
			await page.view.change_paper()
			return


func _rename() -> void:
	await page.darken()
	var told: Dictionary = await page.visit(Gen4NamingPage.new(page.data, page.state, Gen4NamingPage.Kind.BOX, {"text": storage.name_of(storage.current)}))
	if String(told.get("name", "")) != "":
		storage.rename(storage.current, told["name"])
	page.menu.close()
	await page.light_up()


func turn_dial(shows: Gen4StorageDial.Shows) -> void: ## `TouchScreenBoxJump` and `MarkingsFilterAction`: until any button is pressed.
	await _open_dial(shows)
	var waited: int = 0
	while true:
		await page.clock.stepped
		var tab: Gen4StorageDial.Shows = Gen4StorageDial.tab_at(page.pad)
		if not page.pad.pressed.is_empty():
			break
		if tab != Gen4StorageDial.Shows.NOTHING and tab != page.dial.shows:
			if page.items != null:
				page.sound(Gen4StoragePage.SOUND_REFUSE)
			else:
				await _open_dial(tab)
		elif page.dial.shows == Gen4StorageDial.Shows.MARKS and page.dial.press_mark(page.pad):
			page.sound(Gen4StoragePage.SOUND_CHOOSE)
			page.view.mark_out()
			page.party.refresh()
			page.hand.refresh()
		waited = await _turn(waited)
	page.sound(Gen4StoragePage.SOUND_CHOOSE)
	await page.dial.switch_to(Gen4StorageDial.Shows.NOTHING)


func _open_dial(shows: Gen4StorageDial.Shows) -> void:
	page.sound("SEQ_SE_DP_BUTTON9")
	await page.dial.switch_to(shows, storage.current if shows == Gen4StorageDial.Shows.BOXES else 0)


func _turn(waited: int) -> int: ## Answers for how long the dial has rested on another box, which is then opened.
	var by: int = page.dial.pull(page.pad)
	if by != 0:
		page.sound(Gen4StoragePage.SOUND_MOVE)
		await page.dial.turn(by)
		return 0
	if page.dial.shows != Gen4StorageDial.Shows.BOXES or page.dial.held or page.dial.offset == storage.current:
		return 0
	if waited < JUMP_WAIT:
		return waited + 1
	if storage.hand.is_empty() and page.preview != null:
		page.preview.show({})
	await page.turn_to(page.dial.offset)
	return 0
