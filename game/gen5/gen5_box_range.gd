class_name Gen5BoxRange
extends Gen5BoxCarry
## Moving everyone in a rectangle at once, by the hand that only the sequels have (`BOX_MOVE_MODE_RANGE`).

var _first: int ## The slot where the rectangle was begun,
var _last: int ## and the one where it ends.
var _corner: Vector2i ## Where those lifted come from: the place of the rectangle's corner,
var _places: Array[Vector2i] = [] ## and their own.


func run(_slot: int) -> void: ## Nobody is lifted straight away.
	await super(NOBODY)


func _marking() -> bool: ## Begun by a button, the rectangle goes with the hand till the next.
	return _block() != null and not _block().lifted()


func _block() -> Gen5BoxBlock:
	return page.view.block


func _show_buttons() -> void:
	super()
	if _block() != null:
		page.bar.enable(Gen5TouchBar.Round.RETURN, false)
		page.set_summary(true, false)
		page.show_finder(false)


func _hear() -> void:
	var pad: Gen4Pad = page.pad
	if _block() != null and [PokeButton.SELECT, PokeButton.Y, PokeButton.START].any(pad.hit):
		return
	if _block() != null and _block().lifted() and page.hand.held == null:
		if pad.touched and _is_marked(Gen5BoxPage.slot_of(page.grid.touched(pad))):
			await _drag()
			return
		if not pad.touched and pad.repeated.is_empty():
			return
		_grasp()
	await super()
	_look()


func _look() -> void: ## The rectangle, after whatever was heard.
	if _block() == null:
		return
	var slot: int = page.grid.slot()
	if _block().lifted():
		_block().open(slot != NOBODY or page.hand.held == null)
	elif not _block().is_open():
		_let_be()
	elif slot != NOBODY and _beside_first(slot):
		_last = slot
		_block().span(_first, _last)


func _beside_first(slot: int) -> bool: ## It stays in the box or in the party.
	return (slot >= Gen5BoxPage.FIRST_MEMBER) == (_first >= Gen5BoxPage.FIRST_MEMBER)


func _is_marked(slot: int) -> bool:
	return slot != NOBODY and _beside_first(slot) and _rectangle().has_point(_cell(slot))


static func _cell(slot: int) -> Vector2i:
	var across: int = Gen5Storage.across(slot >= Gen5BoxPage.FIRST_MEMBER)
	return Vector2i(slot % Gen5BoxPage.FIRST_MEMBER % across, slot % Gen5BoxPage.FIRST_MEMBER / across)


func _rectangle() -> Rect2i:
	return Rect2i(_cell(_first), Vector2i.ONE).merge(Rect2i(_cell(_last), Vector2i.ONE))


func _mark(slot: int) -> void:
	_first = slot
	_last = slot
	page.view.block = Gen5BoxBlock.new(page.view)
	_block().span(slot, slot)
	_show_buttons()


func _let_be() -> void:
	_block().close()
	page.view.block = null
	_show_buttons()


func _touch(slot: int) -> void:
	if _marking():
		await _press(slot, true)
		return
	page.grid.put(slot)
	page.grid.awake = false
	page.hand.hide()
	page.card.show(page.view.mon(slot))
	_mark(slot)
	while page.pad.touch != Gen4Pad.NO_TOUCH:
		var under: int = page.grid.areas.find_custom(func(area: Rect2i) -> bool: return area.has_point(page.pad.touch))
		if Gen5BoxPage.slot_of(under) != NOBODY and _beside_first(under):
			_last = under
			_block().span(_first, _last)
		await page.clock.stepped
	_raise_all()


func _back() -> void:
	if _marking():
		_let_be()
		page.card.show(page.view.mon(page.grid.slot()))
	else:
		await super()


func _press(place: int, empty: bool) -> void:
	if Gen5BoxPage.slot_of(place) != NOBODY and empty:
		if not _marking():
			_mark(place)
		elif _beside_first(place):
			_last = place
			await _lift_all()
		else:
			_let_be()
			page.card.show(page.view.mon(place))
		return
	if _marking():
		if place in [Place.SUMMARY, Place.SEARCH, Place.TAB, Place.TAB + 1, Place.TAB + 2]:
			return
		_let_be()
		if place == Place.TITLE:
			page.card.show({})
			return
	elif _block() != null and place in [Place.SUMMARY, Place.SEARCH]:
		return
	await super(place, empty)


func _raise_all() -> bool: ## Whether there is anyone; they leave their slots, but nobody has them in the hand yet.
	var slots: Array[int] = []
	var cells: Array[Vector2i] = []
	var area: Rect2i = _rectangle()
	var first: int = Gen5BoxPage.FIRST_MEMBER if _first >= Gen5BoxPage.FIRST_MEMBER else 0
	var across: int = Gen5Storage.across(first > 0)
	for index: int in area.get_area():
		var cell := Vector2i(index % area.size.x, index / area.size.x)
		var slot: int = first + (area.position.y + cell.y) * across + area.position.x + cell.x
		if not page.view.mon(slot).is_empty():
			slots.append(slot)
			cells.append(cell)
	if slots.is_empty():
		_let_be()
		return false
	var corner: int = first + area.position.y * across + area.position.x
	_corner = page.view.place_of(corner)
	_places.assign(slots.map(page.view.place_of))
	_block().span(_first, _last)
	_block().fill(slots, cells, corner)
	page.view.absent = _places
	page.grid.put(corner)
	return true


func _lift_all() -> void:
	if not _raise_all():
		return
	_block().gather()
	page.hand.show_at(page.grid.spots[page.grid.at])
	page.clock.play(Gen4HeartGoldStorageHand.REACH_TICKS, func(tick: int) -> void:
		if tick == Gen4HeartGoldStorageHand.REACH_TICKS:
			page.sound(Gen5BoxPage.LIFT))
	await page.hand.take(_block().anchor, false)


func _grasp() -> void: ## What the pen marked off goes into the hand after all.
	_block().gather()
	page.hand.show_at(page.grid.spots[page.grid.at])
	page.hand.hold(_block().anchor)


func _drag() -> void:
	page.sound(Gen5BoxPage.LIFT)
	page.card.show(page.storage.mon(_corner))
	_block().gather()
	var to: int = await Gen5BoxDrag.new(page, self).pull(_block().anchor)
	page.list.name_row(NOBODY)
	await _settle_at(to)


func takes_in(row: int) -> bool:
	var box: int = page.list.box_at(row)
	return box != page.storage.current and page.storage.count(box) + _places.size() <= Gen4State.BOX_SLOTS


func _targets(place: int) -> Array[Vector2i]: ## None where they do not fit.
	var none: Array[Vector2i] = []
	if place >= Place.ROW:
		return page.storage.free_places(page.list.box_at(place - Place.ROW), _places.size()) if takes_in(place - Place.ROW) else none
	var to: Vector2i = page.view.place_of(place)
	if to == _corner:
		return _places
	var out: Array[Vector2i] = page.storage.spread(to, _block().cells)
	return out if page.storage.fits(_places, out, to) else none


func _drop(place: int) -> void:
	if place != NOBODY and _targets(place).is_empty():
		page.sound(Gen5BoxPage.REFUSE)
		return
	await _settle_at(place)


func _settle_at(place: int) -> void:
	var home: int = Gen5BoxView.slot_of(_corner)
	var refused: Says = await settle_on(place)
	if refused != Says.NOTHING:
		page.grid.put(home)
		await page.tell(page.storage.refusal(refused, true), "", true)
	elif not page.grid.awake:
		page.grid.put(place if Gen5BoxPage.slot_of(place) != NOBODY else home)
	page.settle(page.grid.at)


func settle_on(place: int, _held: Gen4Sprite = null) -> Says:
	var to: Array[Vector2i] = _targets(place) if place != NOBODY else _places
	var refused: Says = Says.NOTHING
	if not to.is_empty() and to != _places:
		refused = page.storage.refuses_many(_places, to)
	var gone: Vector2i = NOWHERE
	if to.is_empty() or to == _places or refused != Says.NOTHING:
		to = _places
		await _come_home(_corner)
	elif place >= Place.ROW:
		gone = page.list.spot(place - Place.ROW)
	await _put_all(to, gone)
	page.list.redraw()
	return refused


func _put_all(to: Array[Vector2i], gone: Vector2i) -> void:
	var view: Gen5BoxView = page.view
	if page.hand.held != null:
		page.hand.open()
	var pictures: Array[Gen4Sprite] = _block().let_go()
	for index: int in _places.size():
		view.carried.append([page.storage.mon(_places[index]), pictures[index]])
	_let_be()
	await view.rearrange(func() -> void:
		view.absent = []
		if to != _places:
			page.storage.move_many(_places, to), gone)
	page.sound(Gen5BoxPage.DROP)
