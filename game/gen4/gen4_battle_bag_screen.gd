class_name Gen4BattleBagScreen
extends Gen4BattleSubScreen

## The bag on the battle's bottom screen (`battle_bag.c`): four pockets of its own, the items of one six a page, and
## one of them ready to be used. [method pick] opens it, asks and closes it.

enum Pocket { HEALTH, STATUS, BALLS, BATTLE } ## Of the battle bag.
enum Member { MAP, SHEET, TILES, COLOURS }
enum Text { ITEM_USED_LAST = 8, USE = 31, NO_USE = 34, TWO_FOES = 44, FULL, EMBARGO, HIDDEN, SUBSTITUTE } ## Of the `battle_bag` bank.
const ARCHIVE: StringName = &"b_bag_gra"
const MEMORY: String = "battle_bag" ## In [member Gen4State.extra]: `pocket`, `places` with the page and the item of each, and `last`, the item used last and its pocket.
const PAGE: int = 6
const POCKET_OF_BIT: Array[int] = [Pocket.BALLS, Pocket.BATTLE, Pocket.HEALTH, Pocket.STATUS, Pocket.HEALTH] ## By the bits of an item's `battle_pocket`.
const REFUSALS: Dictionary = {"no_use": Text.NO_USE, "no_effect": Text.NO_USE, "two_foes": Text.TWO_FOES, "full": Text.FULL, "embargo": Text.EMBARGO, "hidden": Text.HIDDEN, "substitute": Text.SUBSTITUTE}
const HOPS_BAG: Array[int] = [-4, 2, 2]
const BACK: int = Gen4BattleCursor.PREVIOUS
const KINDS: Dictionary = {
	&"pocket": [Vector2i(16, 9), 0, [Vector2i(0, 0), Vector2i(0, 9), Vector2i(0, 18)], HOPS_BAG],
	&"use": [Vector2i(26, 5), 0, [Vector2i(0, 27), Vector2i(0, 32), Vector2i(0, 37), Vector2i(0, 37)], HOPS_BAG],
	&"cancel": [Vector2i(5, 5), 0, [Vector2i(0, 57), Vector2i(5, 57), Vector2i(10, 57)], HOPS_BAG],
	&"item": [Vector2i(16, 6), 0, [Vector2i(16, 0), Vector2i(16, 6), Vector2i(16, 12), Vector2i(16, 18)], HOPS_BAG],
	&"previous": [Vector2i(5, 5), 0, [Vector2i(0, 47), Vector2i(5, 47), Vector2i(10, 47), Vector2i(15, 47)], HOPS_BAG],
	&"next": [Vector2i(5, 5), 0, [Vector2i(0, 52), Vector2i(5, 52), Vector2i(10, 52), Vector2i(15, 52)], HOPS_BAG],
}
const DEAD_HEARTGOLD := Vector2i(0, 42) ## Where HeartGold has the long button without an item.
const CANCEL: Array = [Rect2i(216, 152, 40, 40), Vector2i(27, 19), &"cancel"]
const USE: Array = [Rect2i(0, 152, 208, 40), Vector2i(0, 19), &"use"]
const SCREENS: Dictionary = { ## `origin` is what the screen's corner shows of the map, in tiles.
	&"menu": {
		"origin": Vector2i(0, 0), "ways": [[0, 1, 0, 2], [0, 4, 1, 3], [2, 3, 0, 2], [2, 5, 1, 3], [1, 4, 4, 5], [BACK | 3, 5, 4, 5]],
		"buttons": [
			[Rect2i(0, 8, 128, 72), Vector2i(0, 1), &"pocket"], [Rect2i(0, 80, 128, 72), Vector2i(0, 10), &"pocket"],
			[Rect2i(128, 8, 128, 72), Vector2i(16, 1), &"pocket"], [Rect2i(128, 80, 128, 72), Vector2i(16, 10), &"pocket"], USE, CANCEL,
		],
	},
	&"pocket": {
		"origin": Vector2i(32, 0),
		"ways": [[0, 2, 0, 1], [1, 3, 0, 1], [0, 4, 2, 3], [1, 5, 2, 3], [2, BACK | 6, 4, 5], [3, 8, 4, 5], [4, 6, 6, 7], [4, 7, 6, 8], [5, 8, 7, 8]],
		"buttons": [
			[Rect2i(0, 8, 128, 48), Vector2i(0, 1), &"item"], [Rect2i(128, 8, 128, 48), Vector2i(16, 1), &"item"], [Rect2i(0, 56, 128, 48), Vector2i(0, 7), &"item"],
			[Rect2i(128, 56, 128, 48), Vector2i(16, 7), &"item"], [Rect2i(0, 104, 128, 48), Vector2i(0, 13), &"item"], [Rect2i(128, 104, 128, 48), Vector2i(16, 13), &"item"],
			[Rect2i(0, 152, 40, 40), Vector2i(0, 19), &"previous"], [Rect2i(40, 152, 40, 40), Vector2i(5, 19), &"next"], CANCEL,
		],
	},
	&"use": {"origin": Vector2i(0, 32), "ways": [[0, 0, 0, 1], [1, 1, 0, 1]], "buttons": [USE, CANCEL]},
}
const LAST: int = 4 ## Of the menu's buttons.
const PREVIOUS: int = 6 ## Of a pocket's.
const NEXT: int = 7
const ICON: Rect2i = Rect2i(20, 47, 4, 4) ## The first pocket's in the sheet: the others are under it, and its looks beside it.
const ICON_COLUMN: int = 6
const DEAD_ROW: int = 5
const POCKET_ROW: int = 8 ## The colours of the first pocket's items.
const BUTTON_ROWS: Dictionary = {&"pocket": 0, &"cancel": 2, &"previous": 2, &"next": 2}
const USED_LAST_ROW: int = 3
const INKS := Vector3i(3, 2, 1)
const PLAIN_INKS := Vector3i(1, 2, 0)
const NAME_ROW: int = 0
const NOTE_ROW: int = 4
const PLATES: Array[Rect2i] = [Rect2i(2, 35, 28, 4), Rect2i(2, 40, 28, 8)] ## Behind the item's name and what is said of it.
const NAMES: Array = [[22, 23], [24, 25], [26], [27]] ## The lines of each pocket's.
const POCKET_LABELS: Array[Vector2i] = [Vector2i(2, 4), Vector2i(2, 13), Vector2i(18, 5), Vector2i(18, 14)]
const PLACES: Dictionary = { ## Icons in pixels, texts in tiles, and the line they begin on.
	&"last": Vector2i(24, 178), &"last_label": Rect2i(5, 20, 20, 3), &"use_label": Rect2i(10, 20, 6, 3), &"pocket_line": 8, &"button_line": 6,
	&"page": Rect2i(22, 20, 4, 3), &"count": Vector2i(4, 3),
}
const HEARTGOLD_USE := Rect2i(8, 20, 10, 3)
const LESSON: Dictionary[StringName, Array] = {&"menu": [Vector2i(192, 24), Pocket.BALLS], &"pocket": [Vector2i(64, 16), 0], &"use": [Vector2i(104, 152), 0]} ## Where the finger comes down in the catching lesson, and on which button.
const ICONS: Array[Vector2i] = [Vector2i(44, 45), Vector2i(172, 45), Vector2i(44, 93), Vector2i(172, 93), Vector2i(44, 141), Vector2i(172, 141)]

var battle: Gen4Battle ## None in another generation's.
var battler: int
var pocket: int = 0
var screens: Dictionary = SCREENS
var places: Dictionary = PLACES
var icons: Array[Vector2i] = ICONS
var inks: Array[Vector3i] = [INKS, PLAIN_INKS] ## On the buttons that lead somewhere, and elsewhere.
var rows: Array[int] = [NAME_ROW, NOTE_ROW] ## Their colours.
var names: Array = NAMES
var labels: Array = NAMES ## The same on the menu.
var _items: Array[Array] = [[], [], [], []] ## `[item, count]` by pocket.
var _memory: Dictionary
var _texts: PackedStringArray
var _screen: StringName
var _finger: Gen4BattleFinger ## Who chooses in the catching lesson.


func _init(over: Gen4Page, with: Gen4State, asked: int, keys: bool) -> void:
	super(over, with, keys)
	battler = asked
	_texts = data.gen4_names(&"battle_bag")
	_memory = state.extra.get_or_add(MEMORY, {})
	pocket = int(_memory.get("pocket", 0))
	surface.layer(Layer.BUTTONS).resize(64, 64)
	_join()
	_sort_items()


func _join() -> void: ## All that is this generation's.
	battle = (page as Gen4BattlePage).battle
	kinds = KINDS
	if skin.rise > 0:
		kinds = KINDS.duplicate(true)
		kinds[&"use"][Kind.LOOKS][Look.OFF] = DEAD_HEARTGOLD
		places = PLACES.merged({&"use_label": HEARTGOLD_USE}, true)
	sheets.append(Nds2d.screen(files.unpacked(ARCHIVE, Member.SHEET)))
	var ground: Gen4Layer = surface.layer(Layer.BUTTONS)
	ground.load_tiles(files, ARCHIVE, Member.TILES)
	ground.load_map(files, ARCHIVE, Member.MAP)
	surface.set_priority(Layer.BUTTONS, 3)
	surface.colours.load(files, ARCHIVE, Member.COLOURS, 0, 12)
	if battle.battle_type & Gen4BattleIds.BATTLE_TYPE_CATCH_TUTORIAL != 0:
		_finger = Gen4BattleFinger.new(page)


func step(given: Gen4Pad) -> void:
	super(given)
	if _finger != null:
		_finger.step()


func _picked() -> int:
	if _finger == null:
		return super()
	return LESSON[_screen][1] if _finger.pressed else NOTHING


func _cursor_row() -> int:
	return PAGE


func _sort_items() -> void: ## `BattleBag_Init`
	for row: Array in _carried():
		var bits: int = int(data.item(int(row[0])).get("battle_pocket", 0))
		for bit: int in POCKET_OF_BIT.size():
			if bits & 1 << bit != 0:
				_items[POCKET_OF_BIT[bit]].append([int(row[0]), int(row[1])])
	if not _items[_last()[1]].any(func(row: Array) -> bool: return row[0] == _last()[0]):
		_memory.erase("last")


func _carried() -> Array:
	return battle.setup.get("bag", _own_items())


func _own_items() -> Array:
	var out: Array = []
	for own: int in Gen4Bag.Pocket.values():
		out.append_array(Gen4Bag.contents(state, own))
	return out


func _last() -> Array: ## The item used last and its pocket.
	return (_memory.get("last", [0, 0]) as Array).map(func(value: Variant) -> int: return int(value))


func _pages() -> int:
	return maxi(ceili(_items[pocket].size() / float(PAGE)), 1)


func _place() -> Vector2i: ## The page and the item's place on it.
	var kept: Array = (_memory.get("places", {}) as Dictionary).get(str(pocket), [0, 0])
	return Vector2i(mini(int(kept[0]), _pages() - 1), int(kept[1]))


func _keep_place(place: Vector2i) -> void:
	(_memory.get_or_add("places", {}) as Dictionary)[str(pocket)] = [place.x, place.y]


func _row(place: int) -> Array: ## `[item, count]` there on the page shown, or nothing.
	var at: int = _place().x * PAGE + place
	return _items[pocket][at] if at < _items[pocket].size() else []


func for_pokemon() -> bool: ## Whether what was picked is for one of the party.
	return pocket == Pocket.HEALTH or pocket == Pocket.STATUS


func pick() -> int: ## For the engine's `item`: 0 for none. The party has still to be asked when it is [method for_pokemon].
	var before: Dictionary = (_memory.get("places", {}) as Dictionary).duplicate(true)
	_open(&"menu", pocket)
	await fade(true)
	var item: int = 0
	while item == 0:
		var button: int = await choose()
		if button > LAST:
			_memory["places"] = before
			break
		if button == LAST:
			pocket = _last()[1]
			var at: int = maxi(_items[pocket].find_custom(func(row: Array) -> bool: return row[0] == _last()[0]), 0)
			_keep_place(Vector2i(at / PAGE, at % PAGE))
			item = await _offer()
		else:
			pocket = button
		if item == 0:
			item = await _browse()
		if item == 0:
			_open(&"menu", pocket)
	if item != 0:
		_memory["pocket"] = pocket
	await shut()
	return item


func used(item: int) -> void: ## `Bag_SetLastBattleItemUsed`
	_memory["last"] = [item, pocket]


static func forget(state: Gen4State) -> void: ## `BagCursor_ResetBattle`
	for part: String in ["pocket", "places"]:
		(state.extra.get(MEMORY, {}) as Dictionary).erase(part)


func _browse() -> int: ## The pocket's items, until one is to be used or Cancel.
	_open(&"pocket", _place().y)
	while true:
		var button: int = await choose()
		if button < PAGE:
			_keep_place(Vector2i(_place().x, button))
			var item: int = await _offer()
			if item != 0:
				return item
			_open(&"pocket", _place().y)
		elif button == PREVIOUS or button == NEXT:
			_keep_place(Vector2i(posmod(_place().x + (1 if button == NEXT else -1), _pages()), 0))
			_open(&"pocket", _after_turn(button))
		else:
			break
	return 0


func _after_turn(button: int) -> int: ## Where the cursor is on another page.
	return button


func _offer() -> int: ## The item, when it is used.
	_open(&"use")
	var item: int = _row(_place().y)[0]
	while await choose() == 0:
		var refusal: String = _why_not(item)
		if refusal == "":
			return item
		await tell(refusal)
	return 0


func _why_not(item: int) -> String: ## It cannot be used, in the game's words.
	var why: String = "" if for_pokemon() else battle.refusal_of(battler, item)
	if why == "":
		return ""
	if why == "not_now":
		return Gen4ItemUse.refusal_text(data, state, Gen4ItemUse.Refusal.NOT_NOW)
	return Gen4Text.filled(_texts[REFUSALS[why]], {0: battle.mons[battler].nickname, 1: Gen4Records.move_name(data, Gen4BattlePartyScreen.EMBARGO)})


func _open(which: StringName, from: int = 0) -> void: ## `ChangeBattleBagScreen`
	_screen = which
	var row: Dictionary = screens[which]
	origin = row["origin"]
	surface.layer(Layer.BUTTONS).scroll = origin * Nds2d.TILE
	off = _dead_buttons()
	show_buttons(row["buttons"], row["ways"], from)
	if _finger != null:
		_finger.show(LESSON[which][0])
	call(StringName("_draw_" + String(which)))


func _dead_buttons() -> Array:
	match _screen:
		&"menu": return [LAST] if _last()[0] == 0 else []
		&"pocket": return range(PAGE).filter(func(place: int) -> bool: return _row(place).is_empty()) + ([PREVIOUS, NEXT] if _pages() == 1 else [])
	return []


func row_of(button: int, _look: Look) -> int: ## `sButtonPalettes`
	if button in off:
		return DEAD_ROW
	var kind: StringName = _buttons[button][Part.KIND]
	return BUTTON_ROWS[kind] if BUTTON_ROWS.has(kind) else USED_LAST_ROW if _screen == &"menu" else POCKET_ROW + pocket


func paint(button: int, look: Look) -> void:
	super(button, look)
	if _buttons[button][Part.KIND] != &"pocket":
		return
	var from: Vector2i = ICON.position + Vector2i(look * ICON.size.x, button * ICON.size.y)
	var to: Vector2i = origin + _buttons[button][Part.CORNER] + Vector2i(ICON_COLUMN, 0)
	surface.layer(Layer.BUTTONS).copy_map(sheets[0]["entries"], int(sheets[0]["width"]), Rect2i(from, ICON.size), to)


func _caption(button: int, text: String, area: Rect2i, y: int, side: int = 0) -> void:
	line(button, text, area, inks[0], side, Vector2i(0, y - skin.rise), Gen4Font.BUTTONS, rows[0])


func _put_item(button: int, item: int, at: Vector2i, row: int) -> void:
	keep(button, Gen4BagView.picture_of(surface, data, item, row, at))


func _draw_menu() -> void:
	for button: int in labels.size():
		for number: int in labels[button].size():
			_caption(button, _texts[labels[button][number]], Rect2i(POCKET_LABELS[button] + Vector2i(0, 2 * number), Vector2i(12, 3)), places[&"pocket_line"])
	if _last()[0] != 0:
		_caption(LAST, _texts[Text.ITEM_USED_LAST], places[&"last_label"], places[&"button_line"], -1)
		_put_item(LAST, _last()[0], places[&"last"], 0)


func _draw_pocket() -> void:
	for place: int in PAGE:
		var row: Array = _row(place)
		if row.is_empty():
			continue
		var corner: Vector2i = screens[&"pocket"]["buttons"][place][Part.CORNER]
		_caption(place, Gen4Records.item_text(data, row[0]), Rect2i(corner + Vector2i(1, 0), Vector2i(14, 3)), 8)
		line(place, "x%d" % row[1], Rect2i(corner + Vector2i(8, 3), places[&"count"]), inks[1], -1, Vector2i(0, 4), Gen4Font.SYSTEM, rows[1])
		_put_item(place, row[0], icons[place], place)
	var name: Gen4Window = box(loose(), Rect2i(11, 19, 10, 5), rows[1])
	for number: int in names[pocket].size():
		print_in(name, _texts[names[pocket][number]], inks[1], 0, Vector2i(0, 12 if names[pocket].size() == 1 else 4 + 16 * number))
	line(loose(), "%d/%d" % [_place().x + 1, _pages()], places[&"page"], inks[1], 0, Vector2i(0, 4), Gen4Font.SYSTEM, rows[1])


func _draw_use() -> void:
	var row: Array = _row(_place().y)
	_draw_plates()
	line(loose(), Gen4Records.item_text(data, row[0]), Rect2i(7, 4, 12, 2), inks[1], -1, Vector2i.ZERO, Gen4Font.SYSTEM, rows[1])
	line(loose(), "x%d" % row[1], Rect2i(20, 4, 4, 2), inks[1], -1, Vector2i.ZERO, Gen4Font.SYSTEM, rows[1])
	line(loose(), Gen4Records.item_text(data, row[0], &"item_descriptions"), Rect2i(2, 9, 28, 6), inks[1], -1, Vector2i(4, 0), Gen4Font.SYSTEM, rows[1])
	_caption(0, _use_text(), places[&"use_label"], places[&"button_line"])
	_put_item(loose(), row[0], Vector2i(40, 44), 0)


func _use_text() -> String:
	return _texts[Text.USE]


func _draw_plates() -> void:
	for plate: Rect2i in PLATES:
		surface.layer(Layer.BUTTONS).repaint(plate, POCKET_ROW + pocket)
