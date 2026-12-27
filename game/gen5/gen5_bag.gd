class_name Gen5Bag
extends RefCounted

## Unova's bag over [Gen4Bag]'s: what each pocket shows and in which order, and what may be done with
## an item. The sequels' Free Space is a pocket of what the player set aside, which stays in its own.

enum Pocket { ITEMS, MEDICINE, MACHINES, BERRIES, KEY_ITEMS, FREE_SPACE }
enum Order { KIND, NUMBER, NAME, MOST, FEWEST }
const ALL: int = -1 ## Of the Free Space, whatever the pocket.
const SET_ASIDE: String = "free_space" ## In [member Gen4State.extra].
const IN_ORDER: Array[Pocket] = [Pocket.MACHINES, Pocket.BERRIES] ## Black and White keep these by number, and have the player sort the rest.
const COUNTED: Array[bool] = [true, true, false, true, false, true]
const FIRST_MACHINE: int = 328
const FIRST_LATER_MACHINE: int = 618
const EARLIER_MACHINES: int = 98
const HIDDEN: Vector2i = Vector2i(420, 425)
const MACHINE_USE: int = 6
const STONE_USE: int = 20
const REPEL_USE: int = 19
const ORES: Array[int] = [616, 617] ## The Light and the Dark Stone, of which one hears that there is a time and place.
const BICYCLE: int = 450
const SPENT: Array[int] = [94, 78] ## Honey and the Escape Rope, before anything is done with them.
const IN_FIELD: Array[int] = [450, 442, 437, 94, 447, 465, 471, 78, 621, 626, 627] ## What the field or another page does; the rest is for a Pokémon.
const BALL_KIND: int = 4
const HELD_KIND: int = 1
const FIELD_MOVES: Array[int] = [15, 19, 57, 70, 127, 291] ## Cut, Fly, Surf, Strength, Waterfall and Dive: their machines are written in violet.


static func pockets(id: StringName) -> Array[int]:
	var out: Array[int] = [Pocket.ITEMS, Pocket.MEDICINE, Pocket.MACHINES, Pocket.BERRIES, Pocket.KEY_ITEMS]
	if Gen5Layout.family(id) == Gen5Layout.SECOND:
		out.append(Pocket.FREE_SPACE)
	return out


static func set_aside(state: Gen4State) -> Array[int]:
	var out: Array[int] = []
	for item: Variant in state.extra.get(SET_ASIDE, []):
		out.append(int(item))
	return out


static func rows(data: GameData, state: Gen4State, pocket: int, only: int = ALL) -> Array: ## The bag's own `[item, count]`, as the list has them.
	var aside: Array[int] = set_aside(state)
	if pocket != Pocket.FREE_SPACE:
		return Gen4Bag.contents(state, pocket).filter(func(row: Array) -> bool: return int(row[0]) not in aside)
	var out: Array = []
	for item: int in aside:
		var home: int = Gen4Bag.pocket_of(data, item)
		if only in [ALL, home]:
			out.append_array(Gen4Bag.contents(state, home).filter(func(row: Array) -> bool: return int(row[0]) == item))
	return out


static func aside_from(data: GameData, state: Gen4State) -> Array[int]: ## The pockets that something in the Free Space comes from.
	var out: Array[int] = []
	for row: Array in rows(data, state, Pocket.FREE_SPACE):
		var home: int = Gen4Bag.pocket_of(data, int(row[0]))
		if home not in out:
			out.append(home)
	out.sort()
	return out


static func put_aside(data: GameData, state: Gen4State, item: int, on: bool) -> void: ## What comes back is the last of its pocket.
	var now: Array[int] = set_aside(state)
	now.erase(item)
	if on:
		now.append(item)
	else:
		var home: Array = Gen4Bag.contents(state, Gen4Bag.pocket_of(data, item))
		var back: Array = home.filter(func(row: Array) -> bool: return int(row[0]) == item)
		for row: Array in back:
			home.erase(row)
		home.append_array(back)
	state.extra[SET_ASIDE] = now


static func tidy(data: GameData, state: Gen4State, only: int = ALL) -> void: ## The Free Space's own order: by name, or by kind for a single pocket.
	var now: Array = rows(data, state, Pocket.FREE_SPACE)
	now.sort_custom(_before.bind(data, Order.NAME if only == ALL else Order.KIND))
	state.extra[SET_ASIDE] = now.map(func(row: Array) -> int: return int(row[0]))


static func arrange(state: Gen4State, pocket: int, shown: Array) -> void: ## [param shown], all that the pocket's list has, in their new order.
	var own: Array = Gen4Bag.contents(state, pocket)
	own.assign(shown + own.filter(func(row: Array) -> bool: return row not in shown))


static func sort(data: GameData, state: Gen4State, pocket: int, order: Order) -> void:
	Gen4Bag.contents(state, pocket).sort_custom(_before.bind(data, order))


static func _before(one: Array, other: Array, data: GameData, order: Order) -> bool:
	return _key(data, one, order) < _key(data, other, order)


static func _key(data: GameData, row: Array, order: Order) -> Array:
	var item: int = int(row[0])
	if order == Order.NAME:
		return [int(is_machine(data, item)), letters_of(name_of(data, item)), item]
	if order == Order.NUMBER:
		return [machine(item) if is_machine(data, item) else item]
	var kind: Array = [int(data.item(item)["type"]), int(data.item(item)["sort"]), item]
	if order == Order.KIND:
		return kind
	return [int(row[1]) * (-1 if order == Order.MOST else 1)] + kind


static func letters_of(text: String) -> String: ## All that counts in an alphabetical order.
	var out: String = ""
	for letter: String in text.to_lower().replace("é", "e"):
		if letter >= "a" and letter <= "z" or letter.is_valid_int():
			out += letter
	return out


static func is_machine(data: GameData, item: int) -> bool:
	return int(data.item(item).get("field_use", 0)) == MACHINE_USE


static func machine(item: int) -> int: ## Its number among the moves of machines, from 1: the hidden ones come before the last three.
	return item - FIRST_LATER_MACHINE + EARLIER_MACHINES + 1 if item >= FIRST_LATER_MACHINE else item - FIRST_MACHINE + 1


static func is_hidden(item: int) -> bool:
	return item >= HIDDEN.x and item <= HIDDEN.y


static func machine_label(item: int) -> int: ## The number it is called by.
	if is_hidden(item):
		return item - HIDDEN.x + 1
	return item - FIRST_LATER_MACHINE + HIDDEN.x - FIRST_MACHINE + 1 if item >= FIRST_LATER_MACHINE else item - FIRST_MACHINE + 1


static func machine_move(data: GameData, item: int) -> int:
	return data.tmhm_move(machine(item)) if is_machine(data, item) else 0


static func name_of(data: GameData, item: int) -> String: ## As the list has it: a machine goes by its move.
	var move: int = machine_move(data, item)
	return String((data.move(move) if move > 0 else data.item(item))["name"])


static func is_violet(data: GameData, item: int) -> bool:
	return machine_move(data, item) in FIELD_MOVES


## The choices of an item's menu, in their order. [param how] is the page's: `limited` in the rooms of the wireless
## clubs, where nothing is used, and `cycling`.
static func actions(data: GameData, state: Gen4State, item: int, pocket: int, how: Dictionary = {}) -> Array[StringName]:
	var row: Dictionary = data.item(item)
	var free: bool = int(row["importance"]) == 0
	var out: Array[StringName] = []
	if Gen4Bag.is_mail(data, item):
		out.append(&"check")
	elif not bool(how.get("limited", false)) and (int(row["field_use"]) != 0 or item in ORES):
		out.append(&"walk" if item == BICYCLE and bool(how.get("cycling", false)) else &"use")
	if Gen4BagRules.can_hold(data, item):
		out.append(&"give")
	if int(row["registrability"]) != 0:
		out.append(&"deselect" if Gen5Shortcuts.has(state, Gen5Shortcuts.of_item(item)) else &"register")
	elif free and Gen4Bag.pocket_of(data, item) != Pocket.MACHINES:
		out.append(&"trash")
	if Gen5Layout.family(data.id) == Gen5Layout.SECOND:
		out.append(&"return" if pocket == Pocket.FREE_SPACE else &"set_aside")
	out.append(&"cancel")
	return out


static func orders(pocket: int) -> Array[Order]: ## The sequels'; Black and White have only one.
	var out: Array[Order] = [Order.NUMBER if pocket == Pocket.MACHINES else Order.KIND, Order.NAME]
	if COUNTED[pocket]:
		out.append_array([Order.MOST, Order.FEWEST] as Array[Order])
	return out


static func party_how(data: GameData, item: int) -> Dictionary: ## For [Gen5PartyPage].
	if is_machine(data, item):
		return {"mode": Gen4PartyPage.Mode.TEACH, "item": item, "move": machine_move(data, item)}
	return {"mode": Gen4PartyPage.Mode.USE, "item": item}
