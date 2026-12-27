class_name Gen4SaveEditor
extends Gen3SaveEditor
## A Generation 4 slot for the same screen, over [Gen4State]. [Gen4Mon]'s records have the keys of Generation 3's,
## and the parent's rows edit both.

const BADGES: Dictionary = { ## By bit, from the sources' `BADGE_*`; HeartGold's last eight are Kanto's.
	&"diamond": ["Coal", "Forest", "Cobble", "Fen", "Relic", "Mine", "Icicle", "Beacon"],
	&"platinum": ["Coal", "Forest", "Cobble", "Fen", "Relic", "Mine", "Icicle", "Beacon"],
	&"heartgold": [
		"Zephyr", "Hive", "Plain", "Fog", "Storm", "Mineral", "Glacier", "Rising", "Boulder", "Cascade", "Thunder", "Rainbow", "Soul", "Marsh", "Volcano", "Earth",
	],
}
const FORM_SPECIES: Array[int] = [Gen4Mon.DEOXYS, Gen4Mon.WORMADAM, Gen4Mon.SHAYMIN, Gen4Mon.ROTOM] ## Whose forms have stats of their own that no held item decides.
const OF_THE_MAP: Array[String] = ["people", "weather", "camera", "trail"] ## What `extra.field` keeps of the map the player is on.

var state: Gen4State


func _read() -> bool:
	if not bool(Gen4State.validate(save.gen4, data)["ok"]):
		return false
	state = _state()
	state.random.value = randi()
	for index: int in range(state.boxes.size(), state.box_total()):
		state.boxes.append([])
	for box: Array in state.boxes:
		for slot: int in range(box.size(), Gen4SramMons.SLOTS):
			box.append({})
	return true


func _state() -> Gen4State:
	return Gen4State.from_dict(save.gen4)


func _write() -> void:
	state.store_in(save)


func _name_player(name: String) -> void:
	state.player_name = name


func party() -> Array:
	return state.party


func box_count() -> int:
	return state.boxes.size()


func _box(index: int) -> Array:
	return state.boxes[index]


func box_name(index: int) -> String:
	return Gen4Storage.names(data, state)[index]


func set_species(mon: Variant, species: int) -> Dictionary: ## In its first form, but for one its held item gives it.
	if data.has_species(species):
		mon["form"] = 0
	var result: Dictionary = super(mon, species)
	return _settled(mon) if bool(result["ok"]) else result


func set_held_item(mon: Variant, item: int) -> Dictionary:
	var result: Dictionary = super(mon, item)
	return _settled(mon) if bool(result["ok"]) else result


func _settled(mon: Dictionary) -> Dictionary: ## The form, ability and gender that follow from the rest.
	var ability_num: int = int(mon["ability_num"])
	Gen4Mon.update_held_form(data, mon)
	_take_ability(mon, ability_num)
	if mon.has("gender"):
		mon["gender"] = Gen4Mon.gender(data, mon)
	return _recalculated(mon)


func _take_ability(mon: Dictionary, index: int) -> void:
	var own: Array = Gen4Mon.record(data, int(mon["species"]), int(mon["form"])).get("abilities", [0, 0])
	mon["ability_num"] = index if int(own[index]) != 0 else 0
	mon["ability"] = int(own[int(mon["ability_num"])])


func _set_ability(mon: Dictionary, index: int) -> Dictionary:
	var result: Dictionary = super(mon, index)
	return _settled(mon) if bool(result["ok"]) else result


func _reshape(mon: Dictionary, wanted: Dictionary) -> Dictionary:
	var result: Dictionary = super(mon, wanted)
	return _settled(mon) if bool(result["ok"]) else result


func choice_rows(mon: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = super(mon)
	var forms: int = _forms(int(mon["species"]))
	if forms > 1:
		var names: Array = range(forms).map(func(form: int) -> String: return str(form + 1))
		out.append({"title": "Form", "names": names, "value": int(mon["form"]), "apply": func(form: int) -> Dictionary: return _set_form(mon, form)})
	return out


func _forms(species: int) -> int:
	var has: bool = species in FORM_SPECIES and not (Gen4Layout.family(data.id) == &"diamond" and species in Gen4Pics.PLATINUM_ONLY)
	return Gen4Mon.form_count(species) if has else 1


func _set_form(mon: Dictionary, form: int) -> Dictionary:
	if int(mon["species"]) == Gen4Mon.ROTOM:
		Gen4Mon.set_rotom_form(data, mon, form)
	else:
		mon["form"] = form
	return _settled(mon)


func _nature_names() -> Array:
	return Array(data.gen4_names(&"nature_names")).slice(0, Gen4Mon.NATURES)


func _experience(species: int, level: int) -> int:
	return Gen4Mon.exp_for_level(data, species, level)


func _calculate(mon: Dictionary) -> void:
	Gen4Mon.calculate_stats(data, mon)


func _new_mon(species: int, level: int) -> Dictionary: ## Met today where the player stands.
	if not data.has_species(species):
		return {}
	var today: Dictionary = Time.get_date_dict_from_system()
	var mon: Dictionary = _met(species, clampi(level, 1, Gen4Mon.MAX_LEVEL), int(_header(int(state.place["map"])).get("label", 0)),
			[int(today["year"]) - 2000, today["month"], today["day"]])
	_register_row(mon)
	return mon


func _met(species: int, level: int, label: int, date: Array) -> Dictionary:
	var mon: Dictionary = Gen4Mon.create(data, species, level, state.random)
	Gen4Mon.set_catch_data(data, mon, {"ot_id": state.trainer_id, "ot_name": state.player_name, "ot_gender": state.gender}, Gen4Mon.POKE_BALL, label, 0, date)
	return mon


func _pocket(item: int) -> int:
	return Gen4Bag.pocket_of(data, item)


func _bagged(item: int) -> bool:
	var row: Dictionary = data.item(item)
	return not row.is_empty() and not bool(row.get("unused", false))


func bag_rows() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for pocket: Array in state.bag:
		for row: Array in pocket:
			out.append(Vector2i(int(row[0]), int(row[1])))
	return out


func max_quantity() -> int:
	return Gen4Bag.MOST


func _is_key(item: int) -> bool:
	return int(data.item(item).get("importance", 0)) != 0 or _pocket(item) == Gen4Bag.Pocket.KEY_ITEMS


func _stack(item: int) -> int:
	return Gen4Bag.MOST_MACHINES if _pocket(item) == Gen4Bag.Pocket.MACHINES else Gen4Bag.MOST


func _hold(item: int, wanted: int) -> bool:
	var held: int = Gen4Bag.count(data, state, item)
	if wanted < held:
		return Gen4Bag.remove(data, state, item, held - wanted)
	return wanted == held or Gen4Bag.add(data, state, item, wanted - held)


func remove_item(item: int) -> Dictionary: ## From whichever pocket has it.
	for pocket: int in state.bag.size():
		state.bag[pocket] = (state.bag[pocket] as Array).filter(func(row: Array) -> bool: return int(row[0]) != item)
	state.registered = state.registered.map(func(other: Variant) -> int: return 0 if int(other) == item else int(other))
	return _changed()


func money() -> int:
	return state.money


func _most_money() -> int:
	return Gen4State.MAX_MONEY


func set_money(_account: int, balance: int) -> Dictionary:
	state.money = clampi(balance, 0, _most_money())
	return _changed()


func coins() -> int:
	return state.coins


func most_coins() -> int:
	return Gen4State.MAX_COINS


func set_coins(balance: int) -> Dictionary:
	state.coins = clampi(balance, 0, most_coins())
	return _changed()


func set_event_flag(flag: int, active: bool) -> Dictionary:
	if flag <= 0 or flag >= Gen4State.FLAGS:
		return _refuse("an event flag number is 1 to %d" % (Gen4State.FLAGS - 1))
	state.set_flag(flag, active)
	return _changed()


func badge_flags() -> Array[int]: ## The bits of [member Gen4State.badges].
	var out: Array[int] = []
	out.assign(range(_badges().size()))
	return out


func _badges() -> Array:
	return BADGES[Gen4Layout.family(data.id)]


func badge_name(index: int) -> String:
	return _badges()[index]


func has_badge(index: int) -> bool:
	return state.badges >> index & 1 != 0


func set_engine_flag(flag: int, active: bool) -> Dictionary:
	state.badges = state.badges | 1 << flag if active else state.badges & ~(1 << flag)
	return _changed()


func _dex(caught: bool) -> Dictionary:
	return state.dex_caught if caught else state.dex_seen


func _enter(species: int, caught: bool, _personality: int = -1) -> void:
	state.dex_seen[species] = true
	if caught:
		state.dex_caught[species] = true


func position() -> Dictionary:
	return {"map": Vector2i(0, int(state.place["map"])), "cell": Vector2i(int(state.place.get("x", 0)), int(state.place.get("z", 0)))}


func has_map_groups() -> bool:
	return false


func place_name() -> String:
	return String(_header(int(state.place["map"])).get("name", ""))


func set_player_position(map_id: Vector2i, cell: Vector2i) -> Dictionary: ## A map of the shared land has only the blocks its matrix gives it.
	var header: Dictionary = _header(map_id.y)
	if header.is_empty():
		return _refuse("map %d is not in this cartridge cache" % map_id.y)
	var matrix: Gen4Matrix = _matrix(int(header["matrix"]))
	var block := Vector2i(cell.x >> 5, cell.y >> 5)
	if matrix.land(block.x, block.y) < 0 or matrix.header(block.x, block.y, map_id.y) != map_id.y:
		return _refuse("that cell is outside map %d" % map_id.y)
	if position() != {"map": map_id, "cell": cell}:
		state.place = {"map": map_id.y, "x": cell.x, "z": cell.y, "y": 0, "facing": Gen4Object.Way.SOUTH}
		_leave_map()
	return _changed()


func _matrix(number: int) -> Gen4Matrix:
	return Gen4Matrix.parse(data.gen4_files().member(&"map_matrix", number))


func _leave_map() -> void:
	for key: String in OF_THE_MAP:
		(state.extra.get("field", {}) as Dictionary).erase(key)


func has_clock() -> bool: ## The console's own.
	return false


func _header(map: int) -> Dictionary:
	return data.world_map_header(0, map)
