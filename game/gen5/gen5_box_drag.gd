class_name Gen5BoxDrag
extends RefCounted
## A Pokémon, or what it holds, under the pen on Unova's box screen, till the pen lifts.

const Beside := Gen5BoxPage.Beside
const Board := Gen5BoxPanels.Board
const Mode := Gen5BoxPage.Mode
const Place := Gen5BoxGrid.Place
const Says := Gen4Storage.Says
const NOBODY: int = Gen5BoxPage.NOBODY
const RAISED: int = 8 ## A Pokémon is seen that much over the pen.
const PANEL := Rect2i(16, 48, 88, 120) ## The party at the left.
const PANEL_BESIDE := Rect2i(168, 48, 88, 120)
const TRAY := Rect2i(8, 40, 152, 120)
const MEMBER := Vector2i(26, 58) ## The corner of the first member's place at the left,
const MEMBER_STEP := Vector2i(36, 32) ## to the next column and row,
const MEMBER_DOWN: int = 8 ## the right column being lower.
const MEMBER_SIZE := Vector2i(32, 24)
const ARROWS: Array[Rect2i] = [Rect2i(6, 18, 21, 21), Rect2i(141, 18, 21, 21)]
const REST: int = 8 ## Steps before the pen on an arrow turns to another box again.

var page: Gen5BoxPage
var _carry: Gen5BoxCarry
var _slot: int
var _what: Gen4Sprite
var _pen: Vector2i
var _rest: int = 0
var _on_button: bool = false
var _from: Beside
var _away: bool = false ## What the pen brought out, or sent away, is there.


func _init(shown: Gen5BoxPage, carry: Gen5BoxCarry = shown.carry()) -> void:
	page = shown
	_carry = carry


func take(slot: int) -> void:
	_slot = slot
	_from = page.beside
	page.grid.put(slot)
	page.grid.awake = false
	page.hand.hide()
	var row: Dictionary = page.view.mon(slot)
	if row.is_empty():
		page.card.show({})
		if page.chosen != NOBODY:
			await page.close_menu()
		page.grid.put(slot)
		return
	page.sound(Gen5BoxPage.LIFT)
	if page.carries():
		page.card.show(row)
	else:
		_choose()
	if page.mode == Mode.ITEMS and int(row["item"]) == 0:
		if not page.carries():
			await _let_menu_in()
		return
	_what = _carry.raise(slot)
	page.view.ring_around(_what)
	_use_bar(false)
	if page.mode == Mode.WITHDRAW or page.mode == Mode.DEPOSIT:
		page.view.shade(true, true)
		page.view.show_arrows(false)
	await _follow()
	await _drop()
	_use_bar(true)


func pull(what: Gen4Sprite) -> int: ## Those the third hand has marked off; answers where the pen lets go of them.
	_what = what
	_from = page.beside
	_use_bar(false)
	await _follow()
	_use_bar(true)
	return _target()


func _use_bar(on: bool) -> void:
	page.bar.enable(Gen5TouchBar.Round.CLOSE, on)
	page.bar.enable(Gen5TouchBar.Round.RETURN, on)
	if page.carries() and page.mode != Mode.ITEMS:
		page.set_summary(true, on)


func _choose() -> void: ## Its menu is ready, but away while the pen holds it.
	var open: bool = not page.menu.is_empty()
	page.forget()
	_show_button()
	page.choose(_slot, true)
	if open:
		page.panels.slide_menu(false)


func _show_button() -> void:
	if page.mode == Mode.ITEMS:
		page.panels.hide_button()
	else:
		page.show_button()


func _follow() -> void:
	while page.pad.touch != Gen4Pad.NO_TOUCH:
		_pen = page.pad.touch
		_what.position = _pen - Vector2i(0, 0 if page.mode == Mode.ITEMS else RAISED)
		if page.view.block != null:
			page.view.block.open(TRAY.has_point(_pen) or page.beside == Beside.MEMBERS and PANEL_BESIDE.has_point(_pen))
		_rest = maxi(_rest - 1, 0)
		if not page.clock.moving():
			_reach()
		await page.clock.stepped
	while page.clock.moving():
		await page.clock.stepped


func _reach() -> void: ## What the pen is over answers, without the pen being waited for.
	if not page.carries() and not _away:
		if _is_away():
			_bring()
		return
	var way: int = ARROWS.find_custom(func(area: Rect2i) -> bool: return area.has_point(_pen))
	if way >= 0 and _rest == 0 and page.mode != Mode.WITHDRAW:
		_rest = REST
		page.sound(Gen5BoxPage.SELECT)
		page.list.name_row(NOBODY)
		page.view.press_arrow(way)
		page.change_box(way * 2 - 1, posmod(page.storage.current + way * 2 - 1, page.storage.total()))
		return
	var button: bool = page.mode == Mode.MOVE and page.grid.areas[Place.BUTTON].has_point(_pen)
	if button and not _on_button:
		_switch()
	_on_button = button
	if page.beside == Beside.LIST:
		_hear_list()


func _hear_list() -> void:
	for side: int in 2:
		if page.grid.areas[Place.ROWS_UP + side].has_point(_pen):
			page.sound(Gen5BoxPage.SELECT)
			page.list.move(side * 2 - 1)
			return
	page.list.name_row(_row())


func _is_away() -> bool:
	if _from == Beside.PARTY:
		return not PANEL.has_point(_pen)
	return _slot_under() != _slot


func _bring() -> void: ## The other of box and party.
	_away = true
	page.sound(Gen5BoxPage.SLIDE)
	if page.moves():
		page.view.shade(false, false)
	page.view.show_arrows(page.mode != Mode.WITHDRAW)
	if page.mode == Mode.DEPOSIT:
		page.slide_party(Vector2i(Gen5BoxPanels.LEFT.x, Gen5BoxPanels.BELOW))
		return
	await _carry.come(_from == Beside.PARTY) if page.mode != Mode.WITHDRAW else await _bring_party()
	if page.mode != Mode.WITHDRAW:
		_show_button()
		page.arrange(page.grid.at)
		page.bar.show(Gen5TouchBar.Round.CLOSE, false)
		page.set_summary(page.mode != Mode.ITEMS, false)


func _bring_party() -> void:
	page.panels.set_at(Board.PARTY, Gen5BoxCarry.RIGHT_BELOW)
	await page.slide_party(Gen5BoxPanels.RIGHT)


func _switch() -> void:
	page.sound(Gen5BoxPage.DECIDE)
	page.panels.press(Board.BUTTON)
	page.sound(Gen5BoxPage.SLIDE)
	if page.beside == Beside.LIST:
		await _carry.to_party()
	else:
		await page.slide_party(Gen5BoxCarry.RIGHT_BELOW)
		await _carry.come()
	page.show_button()
	page.arrange(page.grid.at)


func _row() -> int: ## Of the list, or -1.
	for row: int in Gen5BoxGrid.ROWS:
		if page.grid.areas[Place.ROW + row].has_point(_pen):
			return row
	return NOBODY


func _slot_under() -> int: ## Of the box.
	if not TRAY.has_point(_pen):
		return NOBODY
	return clampi((_pen.x - 12) / Gen5BoxGrid.STEP, 0, Gen5BoxGrid.ACROSS - 1) + (_pen.y - TRAY.position.y) / Gen5BoxGrid.STEP * Gen5BoxGrid.ACROSS


func _member_under(right: int) -> int:
	for member: int in Gen5BoxGrid.MEMBERS:
		var corner: Vector2i = MEMBER + Vector2i(right + member % 2 * MEMBER_STEP.x, member / 2 * MEMBER_STEP.y + member % 2 * MEMBER_DOWN)
		if Rect2i(corner, MEMBER_SIZE).has_point(_pen):
			return Gen5BoxPage.FIRST_MEMBER + member
	return NOBODY


func _target() -> int:
	match page.beside:
		Beside.LIST:
			var row: int = _row()
			return _slot_under() if row < 0 else Place.ROW + row if _carry.takes_in(row) else NOBODY
		Beside.MEMBERS:
			var member: int = _member_under(Gen5BoxGrid.PARTY_BESIDE)
			return member if member != NOBODY else _slot_under()
		Beside.PARTY:
			return _slot_under() if _away else _member_under(0)
	if page.mode == Mode.WITHDRAW and _away:
		return _member_under(Gen5BoxGrid.PARTY_BESIDE)
	return _slot_under()


func _drop() -> void:
	var to: int = _target()
	page.list.name_row(NOBODY)
	if page.mode == Mode.DEPOSIT or page.mode == Mode.WITHDRAW:
		await _drop_across(to)
		return
	if to != NOBODY and page.mode == Mode.ITEMS and to < Place.ROW and page.view.mon(to).is_empty():
		to = NOBODY
	var from: Vector2i = page.view.place_of(_slot)
	var refused: Says = await _carry.settle_on(to, _what)
	if refused != Says.NOTHING:
		to = _slot
		await _refuse(refused)
	elif to == NOBODY:
		to = _slot
	if not page.carries():
		page.chosen = _end_of(to) if page.mode != Mode.ITEMS else to
		if page.mode == Mode.ITEMS and to != _slot:
			page.grid.awake = not _away
			page.forget()
			page.settle(to)
		else:
			await _let_menu_in()
		return
	page.grid.put(_end_of(to) if to < Place.ROW else Gen5BoxView.slot_of(from))
	page.settle(page.grid.at)
	if _from == Beside.NOTHING or _from == Beside.PARTY:
		page.forget()
		page.beside = page.beside
		await _carry.resume(_from == Beside.PARTY)


func _refuse(what: Says) -> void:
	var line: int = page.storage.refusal(what, true) if page.mode != Mode.ITEMS else Gen5BoxItemCarry.MAIL_STAYS
	await page.tell(line, "", true)


func _end_of(slot: int) -> int: ## The party has no holes.
	return slot if slot < Gen5BoxPage.FIRST_MEMBER else mini(slot, Gen5BoxPage.FIRST_MEMBER + page.storage.party.size() - 1)


func _drop_across(to: int) -> void: ## Storing and withdrawing never change two Pokémon for each other.
	var storage: Gen5Storage = page.storage
	var refused: Says = Says.NOTHING
	var crosses: bool = _away and to != NOBODY and page.view.mon(to).is_empty()
	if crosses:
		refused = storage.refuses_move(page.view.absent[0], page.view.place_of(to))
	crosses = crosses and refused == Says.NOTHING
	if not crosses and _from == Beside.PARTY and page.storage.current >= 0 and _away:
		page.sound(Gen5BoxPage.SLIDE)
		await page.slide_party(Gen5BoxPanels.LEFT)
	await _carry.put(page.view.place_of(to) if crosses else page.view.absent[0], Gen5BoxCarry.NOWHERE, _what)
	if _away and (crosses or _from != Beside.PARTY):
		page.sound(Gen5BoxPage.SLIDE)
		await page.slide_party(Gen5BoxPanels.LEFT if _from == Beside.PARTY else Gen5BoxCarry.RIGHT_BELOW)
	page.view.shade(_from == Beside.PARTY, false)
	page.view.show_arrows(_from != Beside.PARTY)
	if crosses and _away:
		page.forget()
		page.arrange(Gen5BoxPage.FIRST_MEMBER if _from == Beside.PARTY else _slot)
		page.card.show(page.view.mon(page.grid.at) if _from == Beside.PARTY else {})
		return
	if refused != Says.NOTHING:
		await page.tell(storage.refusal(refused, true), "", true)
	page.chosen = _end_of(to) if crosses else _slot
	await _let_menu_in()


func _let_menu_in() -> void:
	page.menu = page.entries()
	page.panels.menu(page.menu)
	page.card.show(page.view.mon(page.chosen))
	page.ring()
	await page.open_menu()
