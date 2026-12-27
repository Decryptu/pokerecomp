class_name Gen5BoxItemCarry
extends Gen5BoxCarry

## Moving what a Pokémon holds to another one, by the hand, on Unova's box screen: the party stands at
## the right, and the item that the other had flies back to the first.

const MAIL_STAYS: int = 43 ## A message.

var _from: Vector2i = Gen5BoxView.NO_ONE ## The place of the holder.


func _show_buttons() -> void:
	page.bar.show(Gen5TouchBar.Round.CLOSE, false)
	page.bar.enable(Gen5TouchBar.Round.RETURN, page.hand.held == null)


func _see() -> void: ## No summary here.
	return


func come(slides: bool = false) -> void:
	if not slides:
		page.panels.set_at(Board.PARTY, RIGHT_BELOW)
	await page.slide_party(Gen5BoxPanels.RIGHT)
	page.beside = Beside.MEMBERS


func lift(slot: int) -> void:
	if int(page.view.mon(slot)["item"]) == 0:
		return
	var icon: Gen4Sprite = raise(slot)
	await Gen5BoxItems.grow(page, icon)
	page.clock.play(Gen4HeartGoldStorageHand.REACH_TICKS, func(tick: int) -> void:
		if tick == Gen4HeartGoldStorageHand.REACH_TICKS:
			page.sound(Gen5BoxPage.LIFT))
	await page.hand.take(icon, true)


func raise(slot: int) -> Gen4Sprite:
	_from = page.view.place_of(slot)
	return Gen5BoxItems.icon_of(page, slot)


func takes_in(_row: int) -> bool:
	return false


func settle_on(place: int, held: Gen4Sprite = null) -> Says:
	var storage: Gen5Storage = page.storage
	var icon: Gen4Sprite = held if held != null else page.hand.open()
	var to: Vector2i = page.view.place_of(place) if place != NOBODY else _from
	var item: int = int(storage.mon(_from)["item"])
	var moves: bool = to != _from and storage.trades_items(_from, to)
	if not moves and _from.x >= 0 and _from.x != storage.current:
		await page.change_box(Gen5Storage.direction(storage.current, _from.x, storage.total()), _from.x)
	var slot: int = place if moves else Gen5BoxView.slot_of(_from)
	page.view.ring_around(icon)
	await page.view.glide([[icon, page.view.spot(slot) + Gen5BoxItems.BESIDE]])
	page.sound(Gen5BoxPage.DROP)
	await Gen5BoxItems.shrink(page, icon)
	if moves:
		await _trade(to, slot)
	page.hand.show_at(page.hand.sprite.position)
	return Says.KEEPS_MAIL if not moves and to != _from and Gen4Storage.is_mail(item) else Says.NOTHING


func _trade(to: Vector2i, slot: int) -> void:
	var storage: Gen5Storage = page.storage
	var other: int = storage.hold(to, int(storage.mon(_from)["item"]))
	storage.hold(_from, other)
	var view: Gen5BoxView = page.view
	var home: int = Gen5BoxView.slot_of(_from)
	var here: bool = _from.x < 0 or _from.x == storage.current
	view.refresh(slot)
	if here:
		view.refresh(home)
	if other == 0:
		return
	page.sound(Gen5BoxPage.LIFT)
	var icon: Gen4Sprite = Gen5BoxItems.icon(page, other, view.spot(slot) + Gen5BoxItems.BESIDE)
	await Gen5BoxItems.grow(page, icon)
	await view.glide([[icon, view.spot(home) + Gen5BoxItems.BESIDE if here else Gen5BoxView.TURN_ARROWS[int(storage.current < _from.x)]]])
	if here:
		page.sound(Gen5BoxPage.DROP)
	await Gen5BoxItems.shrink(page, icon)


func _drop(place: int) -> void:
	var refused: Says = await settle_on(place)
	if refused != Says.NOTHING:
		page.grid.put(Gen5BoxView.slot_of(_from))
		await page.tell(MAIL_STAYS, "", true)
	over = not page.quick
	page.settle(page.grid.at)
