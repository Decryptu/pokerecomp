class_name Gen4HeartGoldStorageDrag
extends RefCounted

## A Pokémon, or what it holds, under the pen on Johto's box screen (pokeheartgold's overlay 14, from
## `ov14_021F039C` to `ov14_021F083C`): it follows until the pen lifts. When it is pulled away and the
## other of box and party is out of sight, that comes to view. Whoever is only touched is chosen.

const Board := Gen4HeartGoldStoragePanels.Board
const Screen := Gen4HeartGoldStoragePage.Screen
const NOBODY: int = Gen4HeartGoldStorageView.NOBODY
const FAR := Rect2i(-16, -16, 32, 32) ## Around where somebody in the box stands; past it the party comes.
const PANEL := Rect2i(16, 48, 88, 144) ## Of the party; outside of it the box comes to view.
const RAISED: int = 8 ## What is dragged is seen that much over the pen.
enum Hint { TO_BOX = 36, TO_PARTY, BOX_FULL, PARTY_FULL, HAS_MAIL = 56, HAS_CAPSULE, NO_FIGHTER } ## Among the messages.

var page: Gen4HeartGoldStoragePage
var storage: Gen4Storage
var view: Gen4HeartGoldStorageView
var _slot: int
var _pen: Vector2i
var _opened: bool = false
var _told: int = -1


func _init(shown: Gen4HeartGoldStoragePage) -> void:
	page = shown
	storage = page.storage
	view = page.view


func take(slot: int) -> void:
	_slot = slot
	page.grid.put(page.place_of(slot))
	var row: Dictionary = view.mon(slot)
	if row.is_empty():
		page.grid.awake = true
		if page.chosen != NOBODY:
			await page.let_go()
		page.point()
		return
	page.grid.awake = false
	page.hand.hide()
	page.sound(Gen4HeartGoldStoragePage.SOUND_LIFT)
	var menu: bool = page.chosen != NOBODY
	page.chosen = NOBODY
	page.drop_item()
	view.unring()
	page.card.show(row)
	if menu:
		page.open_menu(false)
		page.card.slide_flap(false)
	elif page.screen != Screen.LIST:
		page.show_feet([])
	var item: Gen4Sprite = null
	if view.holders and int(row["item"]) != 0:
		view.strip(slot)
		item = Gen4HeartGoldStorageView.item_sprite(page.bottom, page.data, row["item"], Gen4HeartGoldStorageView.ITEM_ROW, view.spot(slot) + Vector2i(0, RAISED), 0, 24)
	if item != null or not view.holders:
		await _follow(item if item != null else view.lift(slot), item == null)
	await _drop(item)


func _follow(what: Gen4Sprite, whole: bool) -> void:
	while page.pad.touch != Gen4Pad.NO_TOUCH:
		_pen = page.pad.touch
		what.position = _pen - Vector2i(0, RAISED)
		if whole:
			view.ring_around(what)
			if not _opened and _is_away() and not page.clock.moving():
				_open()
			if _opened and _told < 0 and not page.clock.moving():
				_told = _hint()
				page.say(_told)
		await page.clock.stepped
	view.unring()
	while page.clock.moving():
		await page.clock.stepped


func _is_away() -> bool:
	if page.screen == Screen.PARTY:
		return not PANEL.has_point(_pen)
	return page.mode == Gen4Storage.Mode.WITHDRAW and not FAR.has_point(_pen - view.spot(_slot))


func _open() -> void: ## The box or the party, whichever is out of sight.
	_opened = true
	if page.screen == Screen.PARTY:
		page.panels.slide(Board.PARTY, Vector2i(2, 24), _party_follows)
	else:
		page.panels.set_at(Board.PARTY, Vector2i(Gen4HeartGoldStoragePanels.RIGHT, 24))
		page.panels.slide(Board.PARTY, Vector2i(Gen4HeartGoldStoragePanels.RIGHT, 6), _party_follows)


func _party_follows() -> void: ## All but the one under the pen.
	var held: Vector2 = view.pictures[_slot].position
	view.follow()
	view.pictures[_slot].position = held


func _hint() -> Hint: ## `ov14_021F0418`, `ov14_021F0594` and `ov14_021F0660`
	if page.screen == Screen.BOX:
		return Hint.PARTY_FULL if storage.state.party.size() >= Gen4State.MOST_PARTY else Hint.TO_PARTY
	var deposits: bool = page.mode == Gen4Storage.Mode.DEPOSIT
	match storage.refuses_store(view.place_of(_slot)):
		Gen4Storage.Says.LAST when deposits or storage.count(storage.current) == 0:
			return Hint.NO_FIGHTER
		Gen4Storage.Says.MAIL:
			return Hint.HAS_MAIL
		Gen4Storage.Says.CAPSULE:
			return Hint.HAS_CAPSULE
	return Hint.BOX_FULL if deposits and storage.free_slot(storage.current) < 0 else Hint.TO_BOX


func _drop(item: Gen4Sprite) -> void:
	var lists := Gen4HeartGoldStorageLists.new(page)
	var to: int = _target() if item != null or not view.holders else _slot
	var box: int = _box_under() if page.screen == Screen.LIST and item == null else -1
	var end: int = await lists.put(_slot, to, box, item)
	if page.screen == Screen.LIST:
		page.grid.awake = true
		page.grid.put(page.place_of(end))
		page.point()
		return
	var stays: bool = (end >= Gen4HeartGoldStorageView.FIRST_MEMBER) == (page.screen == Screen.PARTY)
	if not stays:
		page.card.show({})
	if _opened:
		page.panels.slide(Board.PARTY, Vector2i(page.panels.at(Board.PARTY).x, 6 if page.screen == Screen.PARTY else 24), view.follow)
		await page.clock.settled()
	page.hush()
	page.grid.awake = true
	if stays:
		view.shade(page.screen == Screen.PARTY, false)
		await page.choose(end, false)
	else:
		page.show_feet(page.feet())
		await page.clock.settled()
		page.settle(0 if page.mode == Gen4Storage.Mode.DEPOSIT else page.place_of(_slot), page.screen == Screen.BOX)


func _target() -> int: ## The other of box and party takes somebody only once it has come out. Storing and withdrawing never change two Pokémon for each other.
	var to: int = view.slot_at(_pen)
	if to == NOBODY or page.roams():
		return _slot if _opened and _told < 0 else to
	var crosses: bool = (to >= Gen4HeartGoldStorageView.FIRST_MEMBER) != (page.screen == Screen.PARTY)
	return to if _told >= 0 and crosses and view.mon(to).is_empty() else _slot


func _box_under() -> int: ## The one of the band the pen is over, or -1.
	for index: int in Gen4HeartGoldStorageBand.BOXES:
		if page.grid.areas[page.grid.place_of(Gen4HeartGoldStorageGrid.Part.BOXES, index)].has_point(_pen):
			return page.band.at - page.band.column() + index
	return -1
