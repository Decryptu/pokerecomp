class_name Gen4HeartGoldStorageLists
extends RefCounted

## Everything done with the band of boxes on Johto's box screen (pokeheartgold's overlay 14): the view
## where Pokémon or items are carried between a box and the party, the choice of a box to store in, and
## the changing of boxes, wallpapers and names.

const Board := Gen4HeartGoldStoragePanels.Board
const Word := Gen4HeartGoldStoragePanels.Word
const Part := Gen4HeartGoldStorageGrid.Part
const Layout := Gen4HeartGoldStorageGrid.Layout
const NOBODY: int = Gen4HeartGoldStorageView.NOBODY
const HIGH: int = Gen4HeartGoldStorageBand.HIGH
const BIG_UPPER := Vector2i(21, 8)
const BIG_LOWER := Vector2i(21, 14)
const AWAY: int = 32
const UNDECIDED: int = -2
const PAPER_ENTRY: int = 0

var page: Gen4HeartGoldStoragePage
var storage: Gen4Storage
var view: Gen4HeartGoldStorageView
var panels: Gen4HeartGoldStoragePanels
var band: Gen4HeartGoldStorageBand
var grid: Gen4HeartGoldStorageGrid


func _init(shown: Gen4HeartGoldStoragePage) -> void:
	page = shown
	storage = page.storage
	view = page.view
	panels = page.panels
	band = page.band
	grid = page.grid


# The band.


func bring_band(papers: bool, first: int) -> void: ## From above; without waiting.
	var panel: Board = Board.PAPERS if papers else Board.BOXES
	var home: int = HIGH + (Nds2d.TILE if papers else 0)
	band.open(first, papers, home + panels.at(panel).y * Nds2d.TILE)
	panels.go(panel, true, func() -> void: band.move_to(home + panels.at(panel).y * Nds2d.TILE))


func put_away_band() -> void:
	var panel: Board = Board.PAPERS if band.papers else Board.BOXES
	var home: int = HIGH + (Nds2d.TILE if band.papers else 0)
	panels.go(panel, false, func() -> void: band.move_to(home + panels.at(panel).y * Nds2d.TILE))
	await page.clock.settled()
	band.close()


func _big(word: Word, row: Vector2i) -> void: ## The button of two lines.
	panels.button(Board.BIG, word)
	panels.set_at(Board.BIG, Vector2i(AWAY, row.y))
	panels.slide(Board.BIG, row)


func _put_away_big() -> void:
	panels.slide(Board.BIG, Vector2i(AWAY, panels.at(Board.BIG).y))


func _turn(way: int) -> void:
	page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
	band.turn(way)
	grid.put(grid.place_of(Part.PAPER if band.papers else Part.BOXES, band.column()))
	page.point()


func _look(part: Vector2i) -> void: ## At one of the band; the hand goes on to the button that takes it.
	page.sound(Gen4HeartGoldStoragePage.SOUND_CHOOSE)
	band.point_at(part.y)
	grid.put(grid.place_of(Part.DO), grid.place_of(part.x as Part, part.y))
	page.hand.show_at(grid.spots[grid.at])


# A box to store in.


func pick_box(first: int) -> int: ## `ov14_021EE338` to `ov14_021EE578`: -1 for none.
	await panels.open_lower(true)
	band.open(first, false, Gen4HeartGoldStorageBand.LOWER)
	_big(Word.BIG_DEPOSIT, BIG_LOWER)
	page.show_feet([Board.CLOSE])
	await page.clock.settled()
	page.say(Gen4Storage.Says.DEPOSIT, "", Gen4HeartGoldStoragePage.NOTE)
	grid.lay_out(Layout.DEPOSIT_LIST, band.column())
	page.point()
	var box: int = UNDECIDED
	while box == UNDECIDED:
		await page.clock.stepped
		box = await _hear_pick(Gen4HeartGoldStorageFlow.new(page).heard())
	page.hand.hide()
	_put_away_big()
	page.show_feet([])
	await page.clock.settled()
	var full: bool = box >= 0 and storage.free_slot(box) < 0
	if full:
		await page.tell(Gen4Storage.Says.BOX_FULL)
	page.hush()
	band.close()
	await panels.open_lower(false)
	return await pick_box(box) if full else box


func _hear_pick(part: Vector2i) -> int:
	match part.x:
		Part.TURN:
			_turn(-1 if part.y == 0 else 1)
		Part.CLOSE:
			page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
			await panels.press(Board.CLOSE)
			return -1
		Part.BOXES when not grid.awake:
			_look(part)
		Part.BOXES, Part.DO:
			if part.x == Part.BOXES:
				band.point_at(part.y)
			page.sound(Gen4HeartGoldStoragePage.SOUND_REFUSE if storage.free_slot(band.at) < 0 else Gen4HeartGoldStoragePage.SOUND_CHOOSE)
			if part.x == Part.DO:
				await panels.press(Board.BIG)
			return band.at
	return UNDECIDED


# Boxes, wallpapers and names.


func boxes() -> void: ## `ov14_021F1128`: what the header of the open box leads to.
	page.hand.hide()
	if page.chosen != NOBODY:
		await page.let_go()
	page.card.show({})
	page.hush()
	page.show_feet([])
	await page.clock.settled()
	page.show_arrows(false)
	await _open_boxes(storage.current, storage.current % Gen4HeartGoldStorageBand.BOXES)
	var going: bool = true
	while going:
		await page.clock.stepped
		going = await _hear_boxes(Gen4HeartGoldStorageFlow.new(page).heard())
	await _close_boxes()
	page.show_feet(page.feet())
	await page.clock.settled()
	page.settle(_place_of_header())


func _place_of_header() -> int:
	grid.lay_out(page.layout())
	return grid.place_of(Part.HEADER)


func _open_boxes(box: int, place: int) -> void:
	bring_band(false, box)
	_big(Word.BIG_CHANGE_BOX, BIG_UPPER)
	panels.button(Board.MENU_4, Word.WALLPAPER)
	panels.button(Board.MENU_5, Word.NAME)
	panels.go(Board.MENU_4, true)
	panels.go(Board.MENU_5, true)
	page.show_feet([Board.CLOSE])
	await page.clock.settled()
	page.say(Gen4Storage.Says.WHAT, "", Gen4HeartGoldStoragePage.NOTE)
	grid.lay_out(Layout.BOXES, place)
	page.point()


func _close_boxes() -> void:
	page.hush()
	page.hand.hide()
	_put_away_big()
	panels.go(Board.MENU_4, false)
	panels.go(Board.MENU_5, false)
	page.show_feet([])
	await put_away_band()


func _hear_boxes(part: Vector2i) -> bool: ## False to leave.
	match part.x:
		Part.TURN:
			_turn(-1 if part.y == 0 else 1)
		Part.BOXES:
			_look(part)
		Part.DO:
			var same: bool = band.at == storage.current
			page.sound(Gen4HeartGoldStoragePage.SOUND_REFUSE if same else Gen4HeartGoldStoragePage.SOUND_MOVE)
			await panels.press(Board.BIG)
			if not same:
				await _go_to_box()
		Part.MENU:
			page.sound(Gen4HeartGoldStoragePage.SOUND_CHOOSE)
			await panels.press(Board.MENU_4 if part.y == PAPER_ENTRY else Board.MENU_5)
			if part.y == PAPER_ENTRY:
				await _papers()
			else:
				await _rename()
		Part.CLOSE:
			page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
			await panels.press(Board.CLOSE)
			return false
	return true


func _go_to_box() -> void: ## The one looked at is opened.
	var way: int = 1 if band.at > storage.current else -1
	storage.current = band.at
	view.turn(way)
	await page.clock.settled()
	band.refresh()


func _rename() -> void: ## Of the box looked at.
	var box: int = band.at
	var place: int = grid.at
	var told: Dictionary = await page.visit(Gen4NamingPage.new(page.data, page.state, Gen4NamingPage.Kind.BOX, {"text": storage.name_of(box)}))
	if String(told.get("name", "")) != "":
		storage.rename(box, told["name"])
	await page.redraw()
	_init(page)
	page.show_feet([])
	page.show_arrows(false)
	await _open_boxes(box, place)


func _papers() -> void: ## `ov14_021ED760`
	var box: int = band.at
	await _close_boxes()
	view.shade(true, false)
	band.box = box
	bring_band(true, storage.wallpaper(box))
	_big(Word.BIG_WALLPAPER, BIG_LOWER)
	page.show_feet([Board.CLOSE])
	await page.clock.settled()
	page.say(Gen4Storage.Says.WALLPAPER, "", Gen4HeartGoldStoragePage.NOTE)
	grid.lay_out(Layout.WALLPAPERS, band.column())
	page.point()
	var going: bool = true
	while going:
		await page.clock.stepped
		going = await _hear_papers(Gen4HeartGoldStorageFlow.new(page).heard())
	page.hush()
	page.hand.hide()
	_put_away_big()
	page.show_feet([])
	await put_away_band()
	view.shade(false, false)
	await _open_boxes(box, _place_of_papers())


func _change_paper() -> void: ## Of a box that is opened for it.
	if band.box != storage.current:
		var way: int = 1 if band.box > storage.current else -1
		storage.current = band.box
		view.turn(way)
		await page.clock.settled()
	await view.whiten(func() -> void:
		storage.paper(storage.current, band.at)
		view.repaint()
		band.refresh())


func _place_of_papers() -> int:
	grid.lay_out(Layout.BOXES)
	return grid.place_of(Part.MENU, PAPER_ENTRY)


func _hear_papers(part: Vector2i) -> bool:
	match part.x:
		Part.TURN:
			_turn(-1 if part.y == 0 else 1)
		Part.PAPER:
			_look(part)
		Part.DO:
			var refused: bool = band.at == storage.wallpaper(band.box) or band.at >= Gen4Storage.WALLPAPERS and band.at not in storage.gifts()
			page.sound(Gen4HeartGoldStoragePage.SOUND_REFUSE if refused else Gen4HeartGoldStoragePage.SOUND_CHOOSE)
			await panels.press(Board.BIG)
			if not refused:
				await _change_paper()
		Part.CLOSE:
			page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
			await panels.press(Board.CLOSE)
			return false
	return true


# Between a box and the party.


func hear() -> void: ## `ov14_021EC8D0`
	var pad: Gen4Pad = page.pad
	grid.off.clear()
	if not band.offered:
		grid.off.append(grid.place_of(Part.CHANGE))
	var under: int = page.slot_of(grid.at)
	if pad.touched and page.slot_of(grid.touched(pad)) != NOBODY:
		await Gen4HeartGoldStorageDrag.new(page).take(page.slot_of(grid.touched(pad)))
		await offer()
		return
	if panels.is_shown(Board.SUMMARY) and (pad.hit(PokeButton.Y) or pad.touched_in(grid.areas[grid.place_of(Part.CHANGE)])):
		await _summary(under)
		return
	var said: int = _step()
	if said == Gen4HeartGoldStorageGrid.NOTHING:
		return
	if said == Gen4HeartGoldStorageGrid.MOVED or said == Gen4HeartGoldStorageGrid.WOKEN:
		page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
		page.point()
	else:
		await _press(grid.part(said) if said >= 0 else Vector2i(Part.BACK, 1))
	if page.screen == Gen4HeartGoldStoragePage.Screen.LIST:
		await offer()


func _step() -> int: ## Of the grid; the hand comes upon the band where that points.
	var before: int = grid.part(grid.at).x
	var said: int = grid.step(page.pad)
	if said == Gen4HeartGoldStorageGrid.MOVED and before != Part.BOXES and grid.part(grid.at).x == Part.BOXES:
		grid.put(grid.place_of(Part.BOXES, band.column()))
	return said


func offer() -> void: ## The button below: a change to the box looked at, or a summary. One leaves before the other comes.
	var wanted: Dictionary = {Board.CHANGE: band.offered}
	wanted[Board.SUMMARY] = not wanted[Board.CHANGE] and not view.mon(page.slot_of(grid.at)).is_empty()
	for shown: bool in [false, true]:
		for panel: Board in wanted:
			if wanted[panel] == shown and panels.is_shown(panel) != shown:
				panels.go(panel, shown)
		await page.clock.settled()


func _press(part: Vector2i) -> void:
	match part.x:
		Part.BOX, Part.PARTY:
			await carry(page.slot_of(grid.at))
		Part.BOXES:
			page.sound(Gen4HeartGoldStoragePage.SOUND_CHOOSE)
			band.point_at(part.y)
			band.offered = band.at != storage.current
			if band.offered:
				grid.put(grid.place_of(Part.CHANGE), grid.at)
			page.point()
		Part.TURN:
			_turn(-1 if part.y == 0 else 1)
		Part.CHANGE:
			page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
			await panels.press(Board.CHANGE)
			page.hand.hide()
			await _go_to_box()
			band.offered = false
			grid.put(grid.place_of(Part.BOXES, band.column()))
			page.point()
		Part.BACK when part.y == 1 and band.offered:
			page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
			band.offered = false
			grid.put(grid.place_of(Part.BOXES, band.column()))
			page.point()
		Part.BACK:
			page.sound(Gen4HeartGoldStoragePage.SOUND_BACK)
			await panels.press(Board.PARTY, Gen4HeartGoldStoragePanels.FOOT)
			await page.go_to(Gen4HeartGoldStoragePage.Screen.BOX)


func _summary(slot: int) -> void:
	page.sound(Gen4HeartGoldStoragePage.SOUND_CHOOSE)
	await panels.press(Board.SUMMARY)
	var last: int = await Gen4HeartGoldStorageFlow.new(page).summary(slot)
	grid.put(page.place_of(last))
	await page.redraw()


func carry(slot: int) -> void: ## By the hand, `ov14_021F1580` to `ov14_021F1F44`.
	var items: bool = page.view.holders
	var row: Dictionary = view.mon(slot)
	if row.is_empty() or items and int(row["item"]) == 0:
		return
	page.sound(Gen4HeartGoldStoragePage.SOUND_LIFT)
	page.card.show(row)
	page.card.slide_flap(true)
	grid.put(page.place_of(slot))
	page.hand.show_at(grid.spots[grid.at])
	var what: Gen4Sprite = view.pictures[slot]
	if items:
		view.strip(slot)
		panels.go(Board.SUMMARY, false)
		what = Gen4HeartGoldStorageView.item_sprite(page.bottom, page.data, row["item"], Gen4HeartGoldStorageView.ITEM_ROW, view.spot(slot) + Vector2i(0, 8), 0, 24)
	await page.hand.take(what, items)
	var to: int = await _aim(slot, items)
	page.card.slide_flap(false)
	await page.hand.let_go()
	await page.clock.settled()
	var part: Vector2i = grid.part(to)
	var end: int = await put(slot, page.slot_of(to), band.at - band.column() + part.y if part.x == Part.BOXES else -1, what if items else null)
	grid.put(page.place_of(end) if part.x != Part.BOXES else to)
	page.point()
	await offer()


func _aim(slot: int, items: bool) -> int: ## Where what the hand carries from [param slot] is to go.
	grid.off = [grid.place_of(Part.CHANGE), grid.place_of(Part.TURN), grid.place_of(Part.TURN, 1)]
	if items:
		for box: int in Gen4HeartGoldStorageBand.BOXES:
			grid.off.append(grid.place_of(Part.BOXES, box))
	while true:
		await page.clock.stepped
		var said: int = _step()
		if said == Gen4HeartGoldStorageGrid.CANCEL:
			return page.place_of(slot)
		if said != Gen4HeartGoldStorageGrid.NOTHING:
			page.hand.show_at(grid.spots[grid.at])
			var part: Vector2i = grid.part(grid.at)
			if part.x == Part.BOXES:
				band.point_at(part.y)
		if said >= 0:
			return said
		if said != Gen4HeartGoldStorageGrid.NOTHING:
			page.sound(Gen4HeartGoldStoragePage.SOUND_MOVE)
	return NOBODY


func put(slot: int, to: int, box: int = -1, item: Gen4Sprite = null) -> int: ## The one at [param slot], or its [param item], to another slot or into [param box]. Answers the slot it is at then.
	page.sound(Gen4HeartGoldStoragePage.SOUND_PLACE)
	if item != null:
		return await _put_item(slot, to, item)
	var from: Vector2i = view.place_of(slot)
	var goal: Vector2i = from
	if box >= 0 and box != storage.current:
		goal = Vector2i(box, storage.free_slot(box))
	elif to != NOBODY:
		goal = view.place_of(to)
	var refused: Gen4Storage.Says = Gen4Storage.Says.BOX_FULL if goal.y < 0 else storage.refuses_move(from, goal)
	if refused != Gen4Storage.Says.NOTHING or goal == from:
		await view.rearrange(func() -> void: pass)
		if refused != Gen4Storage.Says.NOTHING:
			await page.tell(refused, "", true)
		return slot
	var end: Array[Vector2i] = [goal]
	var thumb := Vector2i(Gen4HeartGoldStorageBand.FIRST.x + goal.x % Gen4HeartGoldStorageBand.BOXES * Gen4HeartGoldStorageBand.APART.x, HIGH)
	await view.rearrange(func() -> void: end[0] = storage.move(from, goal), thumb if goal.x >= 0 and goal.x != storage.current else Gen4HeartGoldStorageView.NOWHERE)
	if band.is_open():
		band.refresh()
	return Gen4HeartGoldStorageView.slot_of(end[0]) if end[0].x == from.x or end[0].x == Gen4Storage.PARTY or end[0].x == storage.current else slot


func _put_item(slot: int, to: int, item: Gen4Sprite) -> int: ## `ov14_021F1C4C`: the two change items.
	var goal: int = to if to != NOBODY and not view.mon(to).is_empty() else slot
	var first: int = int(view.mon(slot)["item"])
	var refused: Gen4Storage.Says = Gen4Storage.Says.NOTHING
	if goal != slot:
		refused = storage.refuses_item(view.place_of(goal), first)
		if refused == Gen4Storage.Says.NOTHING:
			refused = storage.refuses_item(view.place_of(slot), int(view.mon(goal)["item"]))
		if refused != Gen4Storage.Says.NOTHING:
			goal = slot
	await view.glide([[item, view.spot(goal) + Vector2i(0, 8)]])
	item.free()
	view.strip(NOBODY)
	if refused != Gen4Storage.Says.NOTHING:
		await page.tell(refused, page.data.gen4_names(&"item_names")[first], true)
	elif goal != slot:
		storage.hold(view.place_of(slot), storage.hold(view.place_of(goal), first))
		view.refresh(slot)
		view.refresh(goal)
	return goal
