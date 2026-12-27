class_name Gen5BoxItems
extends RefCounted

## What the menus of Unova's box screen do about the item that a Pokémon holds: taking it, putting it
## in the bag, giving another from there.

const Word := Gen5BoxPanels.Word
const Line := Gen5BoxPage.Line
const CELLS: int = 77
const ROW: int = 13
const BESIDE := Vector2i(8, 8) ## From the middle of its holder.
const ORDER: int = 24
const GROWS: int = 1 ## Sequences.
const SHRINKS: int = 2
const CANNOT_HOLD_MAIL: int = 48 ## A message.

var page: Gen5BoxPage
var _flow: Gen5BoxFlow


func _init(shown: Gen5BoxPage) -> void:
	page = shown
	_flow = Gen5BoxFlow.new(page)


static func icon_of(shown: Gen5BoxPage, slot: int) -> Gen4Sprite: ## Of what the one in [param slot] holds, beside it.
	return icon(shown, int(shown.view.mon(slot)["item"]), shown.view.spot(slot) + BESIDE)


static func icon(shown: Gen5BoxPage, item: int, at: Vector2i) -> Gen4Sprite:
	return Gen4HeartGoldStorageView.item_sprite(shown.bottom, shown.data, item, ROW, at, 0, ORDER, CELLS)


static func grow(shown: Gen5BoxPage, sprite: Gen4Sprite) -> void: ## And then the line comes around it.
	sprite.speed = Gen4Sprite.SPEED
	sprite.play(GROWS, true)
	while is_instance_valid(sprite) and not sprite.finished():
		await shown.clock.stepped
	if is_instance_valid(sprite):
		sprite.play(0)
		shown.view.ring_around(sprite)


static func shrink(shown: Gen5BoxPage, sprite: Gen4Sprite) -> void: ## Until it is gone.
	shown.view.unring()
	sprite.speed = Gen4Sprite.SPEED
	sprite.play(SHRINKS, true)
	while not sprite.finished():
		await shown.clock.stepped
	sprite.free()


func run(word: Word) -> void:
	match word:
		Word.MOVE_ITEM:
			page.quick = false
			await page.carry().run(page.chosen)
		Word.BAG:
			await _take(Line.PUT_AWAY, Line.PUT_IN_BAG)
		Word.GIVE:
			await _give()
		Word.HELD_ITEMS:
			var row: Dictionary = page.view.mon(page.chosen)
			if int(row["item"]) == 0 and not bool(row["egg"]):
				await _give()
			else:
				await _take(Line.TAKE, Line.TOOK)


func _take(question: int, done: int) -> void:
	var place: Vector2i = page.view.place_of(page.chosen)
	var row: Dictionary = page.storage.mon(place)
	var word: Word = Word.BAG if question == Line.PUT_AWAY else Word.HELD_ITEMS
	await _flow.shut()
	var refused: Gen4Storage.Says = page.storage.refuses_item(place, 0)
	if refused != Gen4Storage.Says.NOTHING:
		await _flow.refuse(page.storage.refusal(refused), word)
		return
	page.view.show_arrows(false)
	page.view.shade(true, true, page.chosen)
	var name: String = page.data.item(int(row["item"]))["name"]
	if not await page.ask(question, name):
		await _flow.reopen(word)
		return
	if page.storage.to_bag(place) != Gen4Storage.Says.NOTHING:
		await _flow.refuse(Line.BAG_FULL, word)
		return
	page.view.refresh(page.chosen)
	page.card.show(row)
	if page.mode != Gen5BoxPage.Mode.ITEMS:
		page.view.ring(page.chosen)
		await page.tell(done, name)
		await _flow.reopen(word)
		return
	var icon_gone: Gen4Sprite = page.item
	page.item = null
	await shrink(page, icon_gone)
	await page.tell(done, name)
	_done()


func _give() -> void: ## From the bag.
	var place: Vector2i = page.view.place_of(page.chosen)
	var told: Dictionary = await page.visit(Gen5BagPage.new(page.data, page.state, {"mode": Gen4BagRules.Mode.GIVE}))
	var item: int = int(told.get("item", 0)) if told.get("action", &"") == &"give" else 0
	var mail: bool = Gen4Storage.is_mail(item)
	if item != 0 and not mail:
		page.storage.give_from_bag(place, item)
	page.redraw()
	if item == 0:
		await page.reveal()
		return
	page.panels.drop_menu()
	var line: int = CANNOT_HOLD_MAIL if mail else int(Line.NOW_HOLDS)
	var name: String = "" if mail else String(page.data.item(item)["name"])
	page.hand.hide()
	page.say(line, name)
	await page.reveal()
	await page.tell(line, name)
	if page.mode != Gen5BoxPage.Mode.ITEMS or mail:
		await _flow.reopen(Word.GIVE if page.mode == Gen5BoxPage.Mode.ITEMS else Word.HELD_ITEMS)
		return
	var icon_gone: Gen4Sprite = page.item
	page.item = null
	await shrink(page, icon_gone)
	_done()


func _done() -> void:
	var slot: int = page.chosen
	page.forget()
	page.settle(slot)
