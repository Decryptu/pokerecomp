class_name Gen4ScriptGoods
extends Gen4ScriptCommands
## The script commands about what the player owns: items, money, coins and shops, and Sinnoh's berries, accessories,
## seals and decorations (`scrcmd_item.c`, `scrcmd_money.c`, `scrcmd_coins.c`, `scrcmd_shop.c`, `scrcmd_berry_trees.c`).

const LIST_END: int = 0xFFFF
const STORE_MARTS: Array[int] = [8, 9, 10, 11, 12, 13, 19] ## Veilstone's department store, whose regulars are counted.
const STORE_DECOR: Array[int] = [0, 1]
const REGULAR: int = 5
const BADGE_TIERS: Array[int] = [1, 2, 2, 3, 3, 4, 4, 5, 6]
const PLATES: Array[int] = [298, 313]
const MASSAGE_GIFTS: Array[int] = [0x22, 0x32] ## `ACCESSORY_PRETTY_DEWDROP` and the fifteen after.
const COMMON_ACCESSORIES: int = 61 ## `NON_UNIQUE_ACCESSORY_COUNT`: nine of each fit, one of the others.
const STALL_BACKDROPS: int = 14 ## The man in Goldenrod's tunnel has the first ones.
const SEALS: int = 0x4D ## Those HeartGold gives at random.
const NONE_LEFT: int = 0xFFFF
const MOST_ATHLETE_POINTS: int = 99999
const MOST_VISITS: int = 10000
const PC_GOODS: int = 200
const TRAPS: int = 40
const SPHERES: int = 40
const BERRY_POCKET: int = 4
const FIRST_MACHINE: int = 328
const LAST_MACHINE: int = 427

var _purse: String = "money"
var _purse_at := Vector2i.ZERO


# --- Items -----------------------------------------------------------------------------------------------------

func cmd_add_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], Gen4Bag.add(field.data, state, values[0], values[1]))
	return false


func cmd_remove_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], Gen4Bag.remove(field.data, state, values[0], values[1]))
	return false


func cmd_can_fit_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], Gen4Bag.can_add(field.data, state, values[0], values[1]))
	return false


func cmd_check_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], Gen4Bag.count(field.data, state, values[0]) >= values[1])
	return false


func cmd_get_item_quantity(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], Gen4Bag.count(field.data, state, values[0]))
	return false


func cmd_is_item_tmhm(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], values[0] >= FIRST_MACHINE and values[0] <= LAST_MACHINE)
	return false


func cmd_get_item_pocket(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], Gen4Bag.pocket_of(field.data, values[0]))
	return false


func cmd_check_pocket_has_items(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], not Gen4Bag.contents(state, values[0]).is_empty())
	return false


func cmd_check_item_is_plate(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], values[0] >= PLATES[0] and values[0] <= PLATES[1])
	return false


func _fossils() -> Array[Vector2i]: ## Item and species.
	var table: PackedByteArray = field.files.member(&"table/fossils")
	var out: Array[Vector2i] = []
	for at: int in range(0, table.size() - 3, 4):
		out.append(Vector2i(table.decode_u16(at), table.decode_u16(at + 2)))
	return out


func cmd_get_fossil_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var total: int = 0
	for fossil: Vector2i in _fossils():
		total += Gen4Bag.count(field.data, state, fossil.x)
	set_result(values[0], total)
	return false


func cmd_get_species_from_fossil(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], 0)
	for fossil: Vector2i in _fossils():
		if fossil.x == values[1]:
			set_result(values[0], fossil.y)
	return false


func cmd_find_fossil_at_threshold(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## The kind the given one of all of them is.
	var fossils: Array[Vector2i] = _fossils()
	var total: int = 0
	set_result(values[0], 0)
	set_result(values[1], 0)
	for index: int in fossils.size():
		total += Gen4Bag.count(field.data, state, fossils[index].x)
		if total >= values[2]:
			set_result(values[0], fossils[index].x)
			set_result(values[1], index)
			break
	return false


# --- Money and coins -------------------------------------------------------------------------------------------

func cmd_give_money(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.money = mini(state.money + values[0], Gen4State.MAX_MONEY)
	return false


func cmd_remove_money(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.money = maxi(state.money - values[0], 0)
	return false


func cmd_remove_money2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_remove_money(context, values)


func cmd_check_money(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.money >= values[1])
	return false


func cmd_check_money2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_check_money(context, values)


func show_purse(what: String, x: int, y: int) -> bool:
	_purse = what
	_purse_at = Vector2i(x, y)
	put({"kind": "purse", "what": what, "x": x, "y": y, "amount": held(what)})
	return false


func held(what: String) -> int: ## Of money, coins, Battle Points, HeartGold's Athlete Points or mother's savings.
	match what:
		"coins":
			return state.coins
		"points":
			return int(state.extra.get("battle_points", 0))
		"athlete_points":
			return int(state.extra.get("athlete_points", 0))
		"savings":
			return int(state.extra.get("gear", {}).get("savings", 0))
	return state.money


func refresh_purse() -> bool:
	put({"kind": "purse", "what": _purse, "x": _purse_at.x, "y": _purse_at.y, "amount": held(_purse)})
	return false


func close_purse() -> bool:
	put({"kind": "close_purse", "what": _purse})
	return false


func cmd_give_athlete_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.extra["athlete_points"] = mini(held("athlete_points") + values[0], MOST_ATHLETE_POINTS)
	return false


func cmd_take_athlete_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.extra["athlete_points"] = maxi(held("athlete_points") - values[0], 0)
	return false


func cmd_check_athlete_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], held("athlete_points") >= values[1])
	return false


func cmd_show_athlete_points_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return show_purse("athlete_points", 0, 0)


func cmd_hide_athlete_points_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return close_purse()


func cmd_show_money(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return show_purse("money", values[0], values[1])


func cmd_hide_money(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return close_purse()


func cmd_update_money_display(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return refresh_purse()


func cmd_show_coins(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return show_purse("coins", values[0], values[1])


func cmd_hide_coins(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return close_purse()


func cmd_update_coin_display(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return refresh_purse()


func cmd_show_battle_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return show_purse("points", values[0], values[1])


func cmd_hide_battle_points(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return close_purse()


func cmd_update_bp_display(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return refresh_purse()


func cmd_show_points_box(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## HeartGold's for coins (0) and Battle Points.
	return show_purse("points" if values[0] != 0 else "coins", values[1], values[2])


func cmd_hide_points_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return close_purse()


func cmd_update_points_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return refresh_purse()


func cmd_get_coins_amount(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.coins)
	return false


func cmd_add_coins(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.coins = mini(state.coins + values[0], Gen4State.MAX_COINS)
	return false


func cmd_check_can_add_coins(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.coins + values[1] <= Gen4State.MAX_COINS)
	return false


func cmd_subtract_coins_from_value(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if state.coins >= values[0]:
		state.coins -= values[0]
	return false


func cmd_subtract_coins_from_var(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_subtract_coins_from_value(context, PackedInt32Array([host.variable(values[0])]))


func cmd_has_coins_from_value(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.coins >= values[1])
	return false


func cmd_has_coins_from_var(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_has_coins_from_value(context, PackedInt32Array([values[0], host.variable(values[1])]))


func cmd_get_game_corner_prize_data(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var table: PackedByteArray = field.files.member(&"table/corner_prizes")
	var site: Dictionary = field.data.gen4_site(Gen2WorldCatalog.KIND_PRIZE, values[0])
	set_result(values[1], site.get("item", table.decode_u16(values[0] * 4)))
	set_result(values[2], site.get("price", table.decode_u16(values[0] * 4 + 2)))
	return false


# --- Shops -----------------------------------------------------------------------------------------------------

func _stock(pointers: StringName, which: int) -> Array[int]:
	return listed(field.files, field.data.id, pointers, which)


static func listed(files: Gen4Files, game: StringName, pointers: StringName, which: int) -> Array[int]: ## One of the lists that end with 0xFFFF, found through its pointer.
	var table: PackedByteArray = files.member(StringName("table/%s" % pointers))
	var lists: PackedByteArray = files.member(&"table/mart_lists")
	var out: Array[int] = []
	if which * 4 + 3 >= table.size():
		return out
	var at: int = table.decode_u32(which * 4) - int(Gen4Tables.ROWS[&"mart_lists"][game][1])
	while at >= 0 and at + 1 < lists.size() and lists.decode_u16(at) != LIST_END:
		out.append(lists.decode_u16(at))
		at += 2
	return out


func _trade(what: String, stock: Array[int], counted: bool = false) -> bool: ## The page answers how many purchases there were.
	field.run_task(func() -> void:
		var bought: Variant = await field.ask({"kind": "mart", "what": what, "stock": stock})
		if counted and bought is int:
			state.set_variable(Gen4FieldFlags.VAR_STORE_VISITS, mini(state.variable(Gen4FieldFlags.VAR_STORE_VISITS) + int(bought), MOST_VISITS)))
	return true


func cmd_poke_mart_common(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var table: PackedByteArray = field.files.member(&"table/mart_common")
	var tier: int = BADGE_TIERS[mini(state.badge_count(), BADGE_TIERS.size() - 1)]
	var shelf: Array = field.data.gen4_site(Gen2WorldCatalog.KIND_SHOP, Gen4WorldCatalog.COMMON_SHELF).get("items", [])
	var stock: Array[int] = []
	for at: int in range(0, table.size() - 3, 4):
		if tier >= table.decode_u16(at + 2):
			stock.append(int(shelf[at / 4]["item"]) if at / 4 < shelf.size() else table.decode_u16(at))
	return _trade("items", stock)


func cmd_poke_mart_specialties(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var stock: Array[int] = _stock(&"mart_specialties", values[0])
	var site: Dictionary = field.data.gen4_site(Gen2WorldCatalog.KIND_SHOP, values[0])
	if not site.is_empty():
		stock.assign((site["items"] as Array).map(func(row: Dictionary) -> int: return int(row["item"])))
	return _trade("items", stock, not field.is_heartgold() and values[0] in STORE_MARTS)


func cmd_poke_mart_decor(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _trade("goods", _stock(&"mart_decor", values[0]), values[0] in STORE_DECOR)


func cmd_poke_mart_seal(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _trade("seals", _stock(&"mart_seals", values[0]))


func cmd_poke_mart_frontier(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var table: PackedByteArray = field.files.member(&"table/mart_corner_left" if values[0] != 0 else &"table/mart_corner_right")
	var stock: Array[int] = []
	for at: int in range(0, table.size() - 1, 2):
		if table.decode_u16(at) != LIST_END:
			stock.append(table.decode_u16(at))
	return _trade("battle_points", stock)


func cmd_mart_sell(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## HeartGold asks for the two halves of a counter apart.
	return _trade("sell", [])


func cmd_open_pokeathlon_daily_shop(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _trade("athlete", _stock(&"mart_athlete", field.clock.weekday() + 7 * int(field.national_dex())))


func cmd_open_data_card_shop(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _trade("data_cards", _stock(&"mart_data_cards", state.extra.get("data_cards", []).size() / 6))


func cmd_count_data_cards(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.extra.get("data_cards", []).size())
	return false


func cmd_check_is_department_store_regular(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_STORE_VISITS) >= REGULAR)
	return false


# --- Berries ---------------------------------------------------------------------------------------------------

func _patch() -> Dictionary:
	return field.berries.patch(host.target)


func cmd_get_berry_growth_stage(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _patch().get("stage", 0))
	return false


func cmd_get_berry_item_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4FieldBerries.item_of(_patch()) if not _patch().is_empty() else 0)
	return false


func cmd_get_berry_mulch_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4FieldBerries.mulch_of(_patch()) if not _patch().is_empty() else 0)
	return false


func cmd_get_berry_moisture(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4FieldBerries.moisture(_patch()) if not _patch().is_empty() else 0)
	return false


func cmd_get_berry_yield(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _patch().get("yield", 0))
	return false


func cmd_set_berry_mulch(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_patch()["mulch"] = values[0] - Gen4FieldBerries.FIRST_MULCH + 1
	return false


func cmd_plant_berry(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if not _patch().is_empty():
		field.berries.plant(_patch(), values[0])
	Gen4FieldRecords.add(state, Gen4FieldRecords.BERRIES_PLANTED[field.family])
	return false


func cmd_harvest_berry(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if not _patch().is_empty():
		field.berries.harvest(_patch())
	Gen4FieldRecords.score(state, field.family, 0)
	return false


func cmd_set_berry_watering_state(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == 0:
		field.run_task(field.berries.water)
	else:
		field.berries.stop_watering()
	return true


# --- Cases -----------------------------------------------------------------------------------------------------

func _owned(what: String) -> Dictionary: ## `state.extra.accessories` or `backdrops`: how many of each number.
	return state.extra.get_or_add(what, {})


static func has_room(state: Gen4State, accessory: int, amount: int) -> bool: ## `FashionCase_CanFitAccessoryCount`
	return int(state.extra.get("accessories", {}).get(accessory, 0)) + amount <= (9 if accessory < COMMON_ACCESSORIES else 1)


func fits(accessory: int, amount: int) -> bool:
	return has_room(state, accessory, amount)


func cmd_add_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var most: int = 9 if values[0] < COMMON_ACCESSORIES else 1
	_owned("accessories")[values[0]] = mini(int(_owned("accessories").get(values[0], 0)) + values[1], most)
	return false


func cmd_can_fit_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], fits(values[0], values[1]))
	return false


func cmd_try_get_random_massage_girl_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var wanted: Array = range(MASSAGE_GIFTS[0], MASSAGE_GIFTS[1]).filter(func(accessory: int) -> bool: return fits(accessory, 1))
	set_result(values[0], NONE_LEFT if wanted.is_empty() else wanted[state.random.next() % wanted.size()])
	return false


func cmd_add_contest_backdrop(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Each with its place among them.
	_owned("backdrops").get_or_add(values[0], _owned("backdrops").size())
	return false


func cmd_check_backdrop(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _owned("backdrops").has(values[0]))
	return false


func cmd_has_all_stall_accessories(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_02253134`
	set_result(values[0], not Array(field.files.member(&"table/stall_accessories")).any(func(accessory: int) -> bool: return fits(accessory, 1)))
	return false


func cmd_get_random_stall_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_0225316C`: even one that no longer fits.
	var sold: PackedByteArray = field.files.member(&"table/stall_accessories")
	set_result(values[0], sold[state.random.next() % sold.size()])
	return false


func _missing_backdrops() -> Array:
	return range(STALL_BACKDROPS).filter(func(backdrop: int) -> bool: return not _owned("backdrops").has(backdrop))


func cmd_has_all_stall_backdrops(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_02253188`
	set_result(values[0], _missing_backdrops().is_empty())
	return false


func cmd_get_random_stall_backdrop(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_022531B4`
	var missing: Array = _missing_backdrops()
	set_result(values[0], 0 if missing.is_empty() else missing[state.random.next() % missing.size()])
	return false


func cmd_give_or_take_seal(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4Seals.give(state, values[0], values[1] - 0x10000 if values[1] & 0x8000 != 0 else values[1])
	return false


func cmd_count_seal_occurence(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], Gen4Seals.owned(state, values[0]))
	return false


func cmd_count_unique_seals_in_seal_case(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Seals.kinds(state).size())
	return false


func cmd_give_random_seal(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ScrCmd_GiveRandomSeal`: three, likelier those one has few of.
	var room: Array[int] = []
	for seal: int in range(1, SEALS + 1):
		for one: int in Gen4Seals.MOST - Gen4Seals.owned(state, seal):
			room.append(seal)
	var drawn: Array[int] = []
	for index: int in mini(room.size(), values.size()):
		var at: int = state.random.next() % room.size()
		while at in drawn:
			at = state.random.next() % room.size()
		drawn.append(at)
	for index: int in values.size():
		set_result(values[index], room[drawn[index]] if index < drawn.size() else 0)
		if index < drawn.size():
			Gen4Seals.give(state, room[drawn[index]])
	return false


func _underground(what: String) -> Array:
	return state.extra.get_or_add("underground", {}).get_or_add(what, [])


func _stow(what: String, thing: Variant, most: int, into: int) -> bool:
	var room: bool = _underground(what).size() < most
	if room:
		_underground(what).append(thing)
	set_result(into, room)
	return false


func cmd_send_good_to_pc(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _stow("goods", values[0], PC_GOODS, values[2])


func cmd_check_has_room_for_goods_in_pc(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[2], _underground("goods").size() < PC_GOODS)
	return false


func cmd_give_trap(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _stow("traps", values[0], TRAPS, values[2])


func cmd_give_sphere(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _stow("spheres", [values[0], values[1]], SPHERES, values[2])


func cmd_give_poffin(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var poffin: Dictionary = Gen4Poffins.make(Array(values.slice(1, 6)), values[6], state.random)
	set_result(values[0], poffin["type"] if Gen4Poffins.add(state, poffin) else NONE_LEFT)
	return false


func cmd_check_has_empty_poffin_case_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Poffins.of(state).size() < Gen4Poffins.MOST)
	return false


func cmd_get_empty_poffin_case_slot_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Poffins.MOST - Gen4Poffins.of(state).size())
	return false


func cmd_check_can_cook_poffin(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], 1 if Gen4Bag.contents(state, BERRY_POCKET).is_empty() else (2 if Gen4Poffins.of(state).size() >= Gen4Poffins.MOST else 0))
	return false
