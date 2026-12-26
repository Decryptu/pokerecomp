class_name Gen4StorageItemFlow
extends RefCounted

## What Sinnoh's boxes do with an item, held by a Pokémon or by the hand (`application_manager.c`,
## `MonItemMenuAction` and the item actions).

var page: Gen4StoragePage
var storage: Gen4Storage
var cursor: Gen4StorageCursor


func _init(shown: Gen4StoragePage) -> void:
	page = shown
	storage = page.storage
	cursor = page.cursor


func _name(item: int) -> String:
	return page.data.gen4_names(&"item_names")[item]


func _item() -> int: ## The hand's, or else the Pokémon's.
	return storage.hand_item if storage.hand_item != 0 else int(cursor.shown()["item"])


func _entries() -> Array[int]: ## `BoxMenu_FillItemsMenu`
	var on_mon: bool = int(cursor.shown()["item"]) != 0
	if _item() == 0:
		return [Gen4StorageMenu.Item.GIVE, Gen4StorageMenu.Item.ITEMS_CANCEL]
	var first: int = Gen4StorageMenu.Item.TAKE
	if storage.hand_item != 0:
		first = Gen4StorageMenu.Item.SWITCH if on_mon else Gen4StorageMenu.Item.GIVE
	return [first, Gen4StorageMenu.Item.BAG, Gen4StorageMenu.Item.INFO, Gen4StorageMenu.Item.ITEMS_CANCEL]


func items_menu() -> void:
	if cursor.shown()["egg"]:
		await page.tell(Gen4Storage.Says.EGG_ITEM)
		page.menu.close()
		return
	var entries: Array[int] = _entries()
	var chosen: int = entries[0]
	if not cursor.fast:
		page.sound(Gen4StoragePage.SOUND_CHOOSE)
		page.menu.say(Gen4Storage.Says.ITEM_SELECTED if _item() != 0 else Gen4Storage.Says.GIVE, _name(_item()))
		chosen = await page.choose(entries)
	match chosen:
		Gen4StorageMenu.Item.GIVE when storage.hand_item == 0:
			await give_from_bag()
		Gen4StorageMenu.Item.GIVE, Gen4StorageMenu.Item.TAKE, Gen4StorageMenu.Item.SWITCH:
			await _exchange()
		Gen4StorageMenu.Item.BAG:
			await put_away()
		Gen4StorageMenu.Item.INFO:
			page.menu.close()
			await page.popup.open_item(_item())
			await page.clock.stepped
			while not (page.pad.hit(PokeButton.A) or page.pad.hit(PokeButton.B) or PokeButton.DIRECTIONS.any(func(button: int) -> bool: return page.pad.hit(button))):
				await page.clock.stepped
			await page.popup.close_item()
		_:
			page.menu.close()


func _exchange() -> void:
	var place: Vector2i = cursor.place()
	var refused: Gen4Storage.Says = storage.refuses_item(place, storage.hand_item)
	if refused != Gen4Storage.Says.NOTHING:
		await page.tell(refused, _name(storage.hand_item), refused == Gen4Storage.Says.KEEPS_MAIL)
		page.menu.close()
		return
	page.menu.close()
	page.sound(Gen4StoragePage.SOUND_CHOOSE)
	storage.exchange_items(place)
	await page.items.exchange()
	_changed(place)


func _changed(place: Vector2i) -> void: ## What [param place] holds.
	page.show_mon()
	if place == Gen4Storage.HAND:
		page.hand.refresh()
	elif place.x == Gen4Storage.PARTY:
		page.party.refresh()
	else:
		page.view.refresh(place.y)


func _end() -> void: ## Of a message.
	page.sound(Gen4StoragePage.SOUND_CHOOSE)
	page.menu.close()


func give_from_bag() -> void:
	var place: Vector2i = cursor.subject()
	await page.darken()
	var told: Dictionary = await page.visit(Gen4BagPage.for_game(page.data, page.state, {"mode": Gen4BagRules.Mode.GIVE, "pockets": Gen4Storage.POCKETS}))
	var item: int = int(told.get("item", 0))
	var refused: Gen4Storage.Says = storage.give_from_bag(place, item) if item != 0 else Gen4Storage.Says.NOTHING
	await page.light_up()
	if item != 0:
		await page.tell(refused if refused != Gen4Storage.Says.NOTHING else Gen4Storage.Says.NOW_HOLDS, _name(item), false)
		_end()


func take() -> void: ## `MonItemHeldAction`
	var place: Vector2i = cursor.subject()
	var item: int = int(storage.mon(place)["item"])
	if Gen4Storage.is_mail(item):
		await page.tell(Gen4Storage.Says.KEEPS_MAIL)
		_end()
		return
	page.menu.say(Gen4Storage.Says.TAKE, _name(item))
	if await page.choose(Gen4StorageMenu.YES_NO) != Gen4StorageMenu.Item.YES:
		page.menu.close()
		return
	page.menu.close_menu()
	var refused: Gen4Storage.Says = storage.to_bag(place)
	if refused == Gen4Storage.Says.NOTHING:
		_changed(place)
	await page.tell(refused if refused != Gen4Storage.Says.NOTHING else Gen4Storage.Says.TOOK, _name(item), false)
	_end()


func put_away() -> void: ## `PutAwayItemAction`: what the hand holds, or else the Pokémon.
	var place: Vector2i = cursor.place()
	var item: int = _item()
	if Gen4Storage.is_mail(item):
		await page.tell(Gen4Storage.Says.KEEPS_MAIL)
		_end()
		return
	page.menu.say(Gen4Storage.Says.PUT_AWAY, _name(item))
	var sure: bool = await page.choose(Gen4StorageMenu.YES_NO) == Gen4StorageMenu.Item.YES
	page.menu.close()
	if not sure:
		return
	var held: bool = storage.hand_item != 0
	var refused: Gen4Storage.Says = storage.to_bag(place)
	if refused == Gen4Storage.Says.NOTHING:
		await page.items.vanish()
		if not held:
			_changed(place)
	await page.tell(refused if refused != Gen4Storage.Says.NOTHING else Gen4Storage.Says.PUT_IN_BAG, _name(item), false)
	_end()
