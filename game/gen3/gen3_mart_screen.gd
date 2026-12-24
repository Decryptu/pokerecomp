class_name Gen3MartScreen
extends Gen3MenuScreen # `shop.c` over the field that opened it: BUY, SELL and QUIT, the goods, how many and the sale itself.

const MODES: Dictionary = {"pokemart": "normal", "pokemartdecoration": "decor", "pokemartdecoration2": "poster"} # The script commands that open one.
const MENUS: Dictionary = {&"ruby": Rect2i(1, 1, 9, 6), &"emerald": Rect2i(2, 1, 9, 6), &"firered": Rect2i(2, 1, 12, 6)}
const IN_BAG: Dictionary = {&"emerald": Rect2i(1, 11, 12, 2), &"firered": Rect2i(1, 11, 13, 2)}
const PREMIER_BALL: int = 12
const BONUS_COUNT: int = 10
const MOST: int = 99
const STAT_SHOPPED: int = 38 # `GAME_STAT_SHOPPED`.

var mode: String # `normal`, or the two kinds of decoration shop, whose clerks speak differently.
var view: Gen3MartView
var buying: bool = false
var _field: Gen3FieldScreen
var _behind: Image # The field as the menu lies on it.
var _quantity: Gen3QuantityBox


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void: # Options: `items`, `mode` (a [constant MODES] key or value), `sale` (Slateport's half prices) and what to show behind: `field`, a [Gen3FieldScreen], or only a `backdrop` picture of it.
	super(game_data, event_data, screen_options)
	var asked: String = options.get("mode", "normal")
	mode = MODES.get(asked, asked)
	var goods: Array[int] = []
	var prices: Dictionary = {}
	for row: Variant in options.get("items", []):
		goods.append(int(row["item"] if row is Dictionary else row))
		if row is Dictionary and row.has("price"): # A mod's shelf row.
			prices[goods.back()] = int(row["price"])
	view = Gen3MartView.new(self, goods, mode != "normal", bool(options.get("sale", false)))
	view.prices = prices
	_field = options.get("field")
	_behind = options.get("backdrop")
	fade = 0
	if _field != null:
		_behind = _field.picture()
		view.look(_field)
		_speak()
	_offer_menu()


func _speak() -> void: # `GetMartFontId`: FireRed's clerks have a voice each.
	font.adopt_voices(data.world_text_box().get("fonts", []))
	if engine != &"firered":
		return
	var slot: int = _field.host.selected_slot
	var clerk: int = _field.host.objects.objects[slot].graphics_id if slot >= 0 else 0
	var table: PackedByteArray = data.world_text_box().get("colors", PackedByteArray())
	var color: int = table[clerk >> 1] >> ((clerk & 1) * 4) & 15 if slot >= 0 and clerk >> 1 < table.size() else 0
	_speech = Gen3Font.VOICES[mini(color, 1)]


func animate() -> void:
	view.animate()


func draw(canvas: Gen3Canvas) -> void:
	if buying:
		view.draw(canvas)
	elif _behind != null:
		canvas.draw(_behind, Vector2i.ZERO)


func draw_over(canvas: Gen3Canvas) -> void:
	if _quantity != null:
		_quantity.draw_arrows(canvas)


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	_quantity = null
	_field = null


func _offer_menu() -> void: # `CreateShopMenu`; nobody buys furniture back.
	var entries: Array = ["shop_buy", "shop_sell", "shop_quit"] if mode == "normal" else ["shop_buy", "shop_quit"]
	var area: Rect2i = MENUS[engine]
	area.size.y = entries.size() * 2
	var labels: Array = entries.map(func(entry: String) -> String: return words(entry))
	if engine == &"emerald":
		area.size.x = ceili((8 + labels.map(func(label: String) -> int: return font.width(label)).max()) / 8.0)
	choose(&"menu", area, labels, func(row: int) -> void: _picked("shop_quit" if row == CANCELLED else entries[row]),
		{"wrap": false, "sheet": open(&"menu", area, &"std"), "width": area.size.x})


func _picked(entry: String) -> void:
	match entry:
		"shop_buy": fade_out(_start_buying)
		"shop_sell": nest(Gen3BagScreen.new(data, events, {"mode": "sell", "frame": setting("frame"), "text_speed": setting("text_speed")}), func(_answer: Dictionary) -> void: _welcome_back())
		_: finish()


func _start_buying() -> void:
	windows.clear()
	buying = true
	view.restart()
	Gen3MoneyBox.open(self)
	fade_in(_browse)


func _welcome_back() -> void: # `MapPostLoadHook_ReturnToShopMenu`: the field returns without the clerk's first words.
	windows.clear()
	buying = false
	if _field != null:
		_field.message.hide()
		_behind = _field.picture()
	fade_in(func() -> void:
		say(words("shop_with_anything_else" if mode == "poster" else "shop_anything_else"), _offer_menu, _message_area(), &"dialogue"))


func _message_area() -> Rect2i:
	return Gen3BagMenu.AREAS[engine]["message"]


func _browse() -> void: # `Task_BuyMenu`.
	if PokeButton.A in pressed and view.item() != 0:
		sound("select")
		_pick()
	elif PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		fade_out(_welcome_back)
	else:
		var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
		if step != 0 and view.list.move(step):
			sound("select")


func _pick() -> void:
	view.choosing = true
	var name: String = view.title()
	if events.bag.money < view.price():
		_tell(words("shop_no_money"), _back_to_goods)
	elif mode != "normal":
		_confirm(words("shop_%s_that_will_be" % mode, {1: name, 2: view.price()}), 1)
	elif engine == &"emerald" and events.bag.pocket_of(view.item()) == Gen3Bag.HOENN_POCKETS.find(&"machines") + 1:
		var move: int = data.tmhm_move(view.item() - Gen3Bag.TM01 + 1)
		_tell(words("shop_how_many_machine", {1: name, 2: String(data.move(move).get("name", ""))}), _ask_count)
	else:
		_tell(words("shop_how_many", {1: name}), _ask_count)


func _tell(message: String, then: Callable) -> void:
	say(message, then, _message_area(), &"dialogue")


func _back_to_goods() -> void:
	for name: StringName in [&"message", &"in_bag"]:
		close(name)
	view.choosing = false
	task(_browse)


func _ask_count() -> void: # `Task_BuyHowManyDialogueInit`.
	if IN_BAG.has(engine):
		var window: Gen3MenuWindow = open(&"in_bag", IN_BAG[engine], &"std", &"menu" if engine == &"firered" else &"text")
		window.text(Vector2i(0, metrics["top"]), words("shop_in_bag", {1: Gen3BagView.padded(_owned(), 3 if engine == &"firered" else 4)}))
	_quantity = Gen3QuantityBox.new(self, Gen3BagMenu.AREAS[engine]["price"], {"most": mini(events.bag.money / maxi(view.price(), 1), MOST), "price": view.price(), "left": 2, "quiet": engine == &"ruby"}, _counted)


func _owned() -> int:
	var count: int = 0
	for pocket: StringName in Gen3Bag.pockets(data.id):
		for slot: Vector2i in events.bag.contents(pocket):
			count += slot.y if slot.x == view.item() else 0
	return count


func _counted(count: int) -> void:
	_quantity = null
	close(&"in_bag")
	if count == 0:
		_back_to_goods()
	else:
		_confirm(words("shop_that_will_be", {1: view.title(), 2: count, 3: view.price() * count}), count)


func _confirm(message: String, count: int) -> void:
	_tell(message, func() -> void: yes_no(_buy.bind(count), _back_to_goods, Gen3BagMenu.AREAS[engine]["sell_yes_no"] if engine != &"ruby" else Rect2i(8, 9, 5, 4)))


func _buy(count: int) -> void: # `BuyMenuTryMakePurchase`.
	if mode != "normal":
		if Gen3ScriptServices.new(data, events).decor("adddecoration", view.item()):
			_tell(words("shop_send_%s" % mode), _pay.bind(count))
		else:
			_tell(words("shop_decor_full", {1: view.title()}), _back_to_goods)
	elif events.bag.add(view.item(), count):
		_tell(words("shop_here_you_go"), _pay.bind(count))
	else:
		_tell(words("shop_no_room"), _back_to_goods)


func _pay(count: int) -> void: # `BuyMenuSubtractMoney`, then any key.
	events.increment_stat(STAT_SHOPPED)
	events.bag.remove_money(view.price() * count)
	effect("shop")
	Gen3MoneyBox.open(self)
	task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			sound("select")
			_thank(count))


func _thank(count: int) -> void: # Ten POKé BALLs bring a PREMIER BALL in Hoenn.
	if engine != &"firered" and mode == "normal" and view.item() == Gen3Bag.POKE_BALL and count >= BONUS_COUNT and events.bag.add(PREMIER_BALL, 1):
		_tell(words("shop_premier"), _back_to_goods)
	else:
		_back_to_goods()
