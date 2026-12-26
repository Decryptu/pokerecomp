class_name Gen4StorageFlow
extends RefCounted

## What Sinnoh's boxes do with a Pokémon, from its menu on (`application_manager.c`, the actions from
## `MonCursorMenuAction` to `OpenSummaryAction`). Made for one sequence, and gone with it.

const MARKS: Array[int] = [
	Gen4StorageMenu.Item.FIRST_MARKING, Gen4StorageMenu.Item.FIRST_MARKING + 1, Gen4StorageMenu.Item.FIRST_MARKING + 2, Gen4StorageMenu.Item.FIRST_MARKING + 3,
	Gen4StorageMenu.Item.FIRST_MARKING + 4, Gen4StorageMenu.Item.FIRST_MARKING + 5, Gen4StorageMenu.Item.CONFIRM, Gen4StorageMenu.Item.MARK_CANCEL,
]

var page: Gen4StoragePage
var storage: Gen4Storage
var cursor: Gen4StorageCursor


func _init(shown: Gen4StoragePage) -> void:
	page = shown
	storage = page.storage
	cursor = page.cursor


func _entries() -> Array[int]: ## `BoxMenu_FillTopLevelMenuItems`
	var held: bool = not storage.hand.is_empty()
	var out: Array[int] = []
	var there: int = Gen4StorageMenu.Item.WITHDRAW if cursor.at == Gen4StorageCursor.At.BOX else Gen4StorageMenu.Item.STORE
	match page.mode:
		Gen4Storage.Mode.COMPARE:
			return [Gen4StorageMenu.Item.SET_ON_LEFT + page.compare.side, there, Gen4StorageMenu.Item.MARK, Gen4StorageMenu.Item.CANCEL]
		Gen4Storage.Mode.DEPOSIT:
			out = [Gen4StorageMenu.Item.STORE, Gen4StorageMenu.Item.SUMMARY]
		Gen4Storage.Mode.WITHDRAW:
			out = [Gen4StorageMenu.Item.WITHDRAW, Gen4StorageMenu.Item.SUMMARY]
		_:
			out = [Gen4StorageMenu.Item.MOVE if not held else Gen4StorageMenu.Item.PLACE if cursor.under().is_empty() else Gen4StorageMenu.Item.SHIFT, Gen4StorageMenu.Item.SUMMARY]
			if not bool(cursor.shown()["egg"]):
				out.append(Gen4StorageMenu.Item.ITEM)
			out.append(there)
	out.append_array([Gen4StorageMenu.Item.MARK, Gen4StorageMenu.Item.RELEASE, Gen4StorageMenu.Item.CANCEL])
	return out


func mon_menu() -> void:
	var entries: Array[int] = _entries()
	var chosen: int = entries[0]
	if not cursor.fast:
		page.sound(Gen4StoragePage.SOUND_CHOOSE)
		page.menu.say(Gen4Storage.Says.SELECTED, cursor.shown()["nickname"])
		chosen = await page.choose(entries)
	match chosen:
		Gen4StorageMenu.Item.MOVE when cursor.fast and cursor.at == Gen4StorageCursor.At.BOX:
			await _lift_many()
		Gen4StorageMenu.Item.MOVE:
			await _lift()
		Gen4StorageMenu.Item.PLACE:
			page.menu.close()
			page.sound(Gen4StoragePage.SOUND_PLACE)
			await _put_down()
		Gen4StorageMenu.Item.SHIFT:
			await _shift()
		Gen4StorageMenu.Item.WITHDRAW:
			await _withdraw()
		Gen4StorageMenu.Item.STORE:
			await _store()
		Gen4StorageMenu.Item.MARK:
			await _mark()
		Gen4StorageMenu.Item.RELEASE:
			await _release()
		Gen4StorageMenu.Item.SUMMARY:
			await _summary()
		Gen4StorageMenu.Item.ITEM:
			await _item()
		Gen4StorageMenu.Item.SET_ON_LEFT, Gen4StorageMenu.Item.SET_ON_RIGHT:
			page.menu.close()
			page.compare.switch(false)
			page.show_mon()
		_:
			page.menu.close()


func _item() -> void:
	var flow := Gen4StorageItemFlow.new(page)
	if int(cursor.shown()["item"]) == 0:
		await flow.give_from_bag()
	else:
		await flow.take()


func _refused(what: Gen4Storage.Says) -> bool: ## Told, if there is anything to refuse.
	if what == Gen4Storage.Says.NOTHING:
		return false
	await page.tell(what)
	page.menu.close()
	return true


func _take_sprite(place: Vector2i) -> Gen4Sprite:
	return page.party.take(place.y) if place.x == Gen4Storage.PARTY else page.view.take(place.y)


func _put_sprite(place: Vector2i, sprite: Gen4Sprite) -> void:
	if place.x == Gen4Storage.PARTY:
		page.party.put(place.y, sprite)
	else:
		page.view.put(place.y, sprite)


func _pick_up() -> void:
	var place: Vector2i = cursor.place()
	page.sound(Gen4StoragePage.SOUND_LIFT)
	storage.lift(place)
	await page.hand.lift([[_take_sprite(place), Gen4StorageHand.CARRIED]])


func _lift() -> void:
	var place: Vector2i = cursor.place()
	if await _refused(storage.refuses_lift(place)):
		return
	page.menu.close()
	await _pick_up()
	if place.x == Gen4Storage.PARTY:
		await page.party.close_up(place.y)


func _put_down() -> void:
	var place: Vector2i = cursor.place()
	var to: Vector2i = storage.put_down(place)
	var rows: Array[Array] = await page.hand.put_down()
	_put_sprite(to, rows[0][0])
	if to != place:
		page.party.glide(to.y)
		page.show_mon()
		await page.clock.settled()


func _shift() -> void:
	var place: Vector2i = cursor.place()
	if await _refused(storage.refuses_swap(place)):
		return
	page.menu.close()
	page.sound(Gen4StoragePage.SOUND_MOVE)
	storage.swap(place)
	page.show_mon()
	_put_sprite(place, await page.hand.swap(_take_sprite(place)))


func _withdraw() -> void:
	if storage.state.party.size() >= Gen4State.MOST_PARTY:
		await page.tell(Gen4Storage.Says.PARTY_FULL, "", false)
		page.menu.close()
		return
	page.menu.close()
	if storage.hand.is_empty():
		await _pick_up()
	await page.open_party()
	cursor.to_party()
	await page.point()
	await _put_down()
	await page.close_party()
	cursor.to_box()
	await page.point()


func _store() -> void:
	var place: Vector2i = cursor.subject()
	if await _refused(storage.refuses_store(place)):
		return
	page.menu.close()
	var box: int = await page.pick_box(page.deposit_box, Gen4Storage.Says.DEPOSIT, func(asked: int) -> bool: return storage.free_slot(asked) >= 0)
	page.menu.close()
	if box < 0:
		await page.popup.close()
		return
	page.deposit_box = box
	storage.store(place, box)
	await page.popup.close()
	if place == Gen4Storage.HAND:
		page.hand.drop()
	else:
		page.party.drop(place.y)
	page.view.fill_in()
	page.show_mon()
	if place != Gen4Storage.HAND:
		await page.party.close_up(place.y)


func _release() -> void:
	var place: Vector2i = cursor.subject()
	if await _refused(storage.refuses_release(place)):
		return
	page.menu.say(Gen4Storage.Says.RELEASE)
	var sure: bool = await page.choose(Gen4StorageMenu.YES_NO, 1) == Gen4StorageMenu.Item.YES
	page.menu.close()
	if not sure:
		return
	var name: String = storage.mon(place)["nickname"]
	var kept: bool = storage.comes_back(place)
	if place == Gen4Storage.HAND:
		page.hand.sprite.play(Gen4StorageHand.Pose.REACH)
	await page.icons.release(_sprite(place), kept, page.clock)
	if kept:
		page.hand.rest()
	else:
		storage.release(place)
		_drop_sprite(place)
	await page.tell(Gen4Storage.Says.CAME_BACK if kept else Gen4Storage.Says.RELEASED, name, false)
	await page.tell(Gen4Storage.Says.WORRIED if kept else Gen4Storage.Says.GOODBYE, name, false)
	page.menu.close()
	page.show_mon()
	if not kept and place.x == Gen4Storage.PARTY:
		await page.party.close_up(place.y)


func _sprite(place: Vector2i) -> Gen4Sprite:
	if place == Gen4Storage.HAND:
		return page.hand.held[0][0]
	return page.party.slots[place.y] if place.x == Gen4Storage.PARTY else page.view.slots[place.y]


func _drop_sprite(place: Vector2i) -> void:
	if place == Gen4Storage.HAND:
		page.hand.drop()
	elif place.x == Gen4Storage.PARTY:
		page.party.drop(place.y)
	else:
		page.view.drop(place.y)


func _mark() -> void:
	var place: Vector2i = cursor.subject()
	page.menu.marks = int(storage.mon(place).get("markings", 0))
	page.menu.say(Gen4Storage.Says.MARK)
	var chosen: int = await page.choose(MARKS)
	while chosen >= Gen4StorageMenu.Item.FIRST_MARKING:
		page.menu.toggle(chosen - Gen4StorageMenu.Item.FIRST_MARKING)
		chosen = await page.answer()
	page.menu.close()
	if chosen == Gen4StorageMenu.Item.CONFIRM:
		storage.mark(place, page.menu.marks)
		page.icons.refresh(_sprite(place), storage.mon(place))
		if page.preview != null:
			page.preview.draw_marks()


func _summary() -> void: ## Of the one held alone, or of everyone around the one pointed at.
	var held: bool = not storage.hand.is_empty()
	var place: Vector2i = cursor.place()
	var slots: Array[int] = []
	var list: Array = [storage.hand]
	if not held:
		slots.assign(range(storage.state.party.size() if place.x == Gen4Storage.PARTY else Gen4State.BOX_SLOTS).filter(func(slot: int) -> bool: return not storage.mon(Vector2i(place.x, slot)).is_empty()))
		list = slots.map(func(slot: int) -> Dictionary: return storage.mon(Vector2i(place.x, slot)))
	storage.used = true
	await page.darken()
	var told: Dictionary = await page.visit(Gen4SummaryPage.open_for(page.data, page.state, {"list": list, "at": maxi(slots.find(place.y), 0)}))
	if not held:
		var slot: int = slots[clampi(int(told.get("at", 0)), 0, slots.size() - 1)] if told.has("at") else place.y
		if place.x == Gen4Storage.PARTY:
			cursor.slot = slot
		else:
			cursor.spot = Vector2i(slot % Gen4Storage.COLUMNS, slot / Gen4Storage.COLUMNS)
	await page.light_up()


func _lift_many() -> void: ## `MultiSelectAction`, while the button stays down.
	if not page.pad.down(PokeButton.A):
		await _lift()
		return
	cursor.start_block()
	page.hand.sprite.play(Gen4StorageHand.Pose.REACH)
	page.view.mark_out(cursor.block())
	page.sound(Gen4StoragePage.SOUND_MOVE)
	await page.clock.stepped
	while page.pad.down(PokeButton.A):
		match cursor.stretch_block(page.way()) if page.way() != Vector2i.ZERO else Gen4StorageCursor.Went.NOWHERE:
			Gen4StorageCursor.Went.STOPPED:
				_bump()
			Gen4StorageCursor.Went.ON:
				page.view.mark_out(cursor.block())
				await page.point()
		await page.clock.stepped
	if cursor.block().size == Vector2i.ONE:
		page.view.mark_out()
		await _lift()
	else:
		await _carry()


func _bump() -> void: ## Only as the direction is pressed.
	if PokeButton.DIRECTIONS.any(func(button: int) -> bool: return page.pad.hit(button)):
		page.sound(Gen4StoragePage.SOUND_REFUSE)


func _carry() -> void:
	var area: Rect2i = cursor.block()
	storage.lift_group(storage.current, area)
	var sprites: Array[Array] = []
	for row: Dictionary in storage.group:
		var spot: Vector2i = area.position + row["at"]
		sprites.append([page.view.take(Gen4Storage.slot_at(spot)), Gen4StorageHand.CARRIED + (spot - cursor.spot) * Gen4StorageView.CELL])
	page.sound(Gen4StoragePage.SOUND_LIFT)
	await page.hand.lift(sprites)
	while true:
		await page.clock.stepped
		if await _carried_on():
			continue
		if page.pad.hit(PokeButton.A) and storage.group_fits(storage.current, cursor.block_corner()):
			break
		if page.pad.hit(PokeButton.A) or page.pad.hit(PokeButton.B):
			page.sound(Gen4StoragePage.SOUND_REFUSE)
	var slots: Array = storage.group.map(func(row: Dictionary) -> int: return Gen4Storage.slot_at(cursor.block_corner() + row["at"]))
	storage.put_down_group(storage.current, cursor.block_corner())
	page.sound(Gen4StoragePage.SOUND_PLACE)
	var rows: Array[Array] = await page.hand.put_down()
	for index: int in rows.size():
		page.view.put(slots[index], rows[index][0])


func _carried_on() -> bool: ## Whether a direction or a shoulder button took the block somewhere.
	var side: int = page.side()
	var went: Gen4StorageCursor.Went = Gen4StorageCursor.Went.NOWHERE
	if side != 0:
		went = Gen4StorageCursor.Went.LEFT_BOX if side < 0 else Gen4StorageCursor.Went.RIGHT_BOX
	elif page.way() != Vector2i.ZERO:
		went = cursor.carry_block(page.way())
	match went:
		Gen4StorageCursor.Went.NOWHERE:
			return false
		Gen4StorageCursor.Went.STOPPED:
			_bump()
		Gen4StorageCursor.Went.ON:
			await page.point()
		_:
			await page.turn_to(posmod(storage.current + (-1 if went == Gen4StorageCursor.Went.LEFT_BOX else 1), Gen4State.BOXES))
	return true
