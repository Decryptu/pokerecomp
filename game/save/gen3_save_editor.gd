class_name Gen3SaveEditor
extends Gen2SaveEditor # A Generation 3 slot for the same screen: its Pokémon are [Gen3Mon] rows, and [Gen3EventData] keeps the rest. [Gen4SaveEditor] shares the rows.

const STAT_NAMES: String = "HP / Atk / Def / Spe / SpA / SpD"
const LAST_DAY: int = 9999
const LAST_CELL: int = 127 # `WarpData`'s signed coordinates.

var events: Gen3EventData


func _read() -> bool:
	if not bool(Gen3SaveState.validate(save.gen3, data)["ok"]):
		return false
	events = Gen3EventData.new(data.id)
	events.from_row(data, save.gen3["events"])
	events.random.value = randi()
	Gen3Storage.of(data, events)
	return true


func _write() -> void:
	Gen3SaveState.store_in(save, {"events": events.to_row(), "field": save.gen3["field"]})


func validate() -> Dictionary:
	_write()
	return super()


func commit() -> Dictionary:
	_write()
	return super()


func set_player_name(name: String) -> Dictionary:
	var trimmed: String = name.strip_edges()
	if trimmed.is_empty() or trimmed.length() > Gen3SramMons.OWNER:
		return _refuse("the player name is 1 to %d characters" % Gen3SramMons.OWNER)
	_name_player(trimmed)
	return _changed()


func _name_player(name: String) -> void:
	events.player_name = name


func party() -> Array:
	return events.party


func mon_row(mon: Variant) -> Dictionary:
	var moves: Array[int] = [NO_MOVE, NO_MOVE, NO_MOVE, NO_MOVE]
	for slot: int in (mon["moves"] as Array).size():
		moves[slot] = int(mon["moves"][slot])
	return {
		"species": int(mon["species"]), "level": int(mon["level"]), "hp": int(mon["hp"]), "max_hp": Gen3Mon.max_hp(mon),
		"shows_hp": _in_party(mon), "happiness": int(mon["friendship"]), "item": int(mon["item"]), "moves": moves,
	}


func add_party_member(species: int, level: int) -> Dictionary:
	if party().size() >= Gen3Mon.PARTY_SIZE:
		return _refuse("the party is full")
	var mon: Dictionary = _new_mon(species, level)
	if mon.is_empty():
		return _refuse("species %d is not in this cartridge cache" % species)
	party().append(mon)
	return _changed()


func remove_party_member(index: int) -> Dictionary:
	if not _party_index_valid(index):
		return _refuse("there is no party member %d" % (index + 1))
	party().remove_at(index)
	return _changed()


func move_party_member(from_index: int, to_index: int) -> Dictionary:
	if not _party_index_valid(from_index) or not _party_index_valid(to_index):
		return _refuse("that party position does not exist")
	party().insert(to_index, party().pop_at(from_index))
	return _changed()


func _party_index_valid(index: int) -> bool:
	return index >= 0 and index < party().size()


func box_count() -> int:
	return Gen3Storage.BOXES


func box_name(index: int) -> String:
	return events.storage.names[index]


func _box(index: int) -> Array: # The box itself, `{}` where a slot is empty.
	return events.storage.boxes[index]


func box_slots(index: int) -> Array:
	if index < 0 or index >= box_count():
		return []
	return _box(index).map(func(mon: Dictionary) -> Variant: return null if mon.is_empty() else mon)


func add_box_member(box_index: int, species: int, level: int) -> Dictionary:
	if box_index < 0 or box_index >= box_count():
		return _refuse("there is no box %d" % (box_index + 1))
	var slot: int = _box(box_index).find({})
	if slot < 0:
		return _refuse("box %d is full" % (box_index + 1))
	var mon: Dictionary = _new_mon(species, level)
	if mon.is_empty():
		return _refuse("species %d is not in this cartridge cache" % species)
	_box(box_index)[slot] = mon
	return _changed()


func remove_box_member(box_index: int, slot: int) -> Dictionary:
	if box_index < 0 or box_index >= box_count():
		return _refuse("there is no box %d" % (box_index + 1))
	if slot < 0 or slot >= Gen3Storage.SLOTS or (_box(box_index)[slot] as Dictionary).is_empty():
		return _refuse("that box slot is empty")
	_box(box_index)[slot] = {}
	return _changed()


func set_species(mon: Variant, species: int) -> Dictionary: # A nickname that was the species' own follows it.
	var row: Dictionary = data.species(species)
	if row.is_empty():
		return _refuse("species %d is not in this cartridge cache" % species)
	var level: int = int(mon["level"])
	if String(mon["nickname"]) == String(data.species(int(mon["species"])).get("name", "")):
		mon["nickname"] = String(row.get("name", ""))
	mon["species"] = species
	mon["ability_num"] = int(mon["personality"]) & 1 if _abilities(species).size() > 1 else 0
	_register_row(mon)
	return set_level(mon, level)


func set_level(mon: Variant, level: int) -> Dictionary:
	if level < 1 or level > Gen3Mon.MAX_LEVEL:
		return _refuse("level is 1 to %d" % Gen3Mon.MAX_LEVEL)
	mon["exp"] = _experience(int(mon["species"]), level)
	return _recalculated(mon)


func _experience(species: int, level: int) -> int:
	return Gen3Mon.exp_for_level(data, species, level)


func set_hp(mon: Variant, hp: int) -> Dictionary:
	mon["hp"] = clampi(hp, 0, Gen3Mon.max_hp(mon))
	return _changed()


func set_happiness(mon: Variant, happiness: int) -> Dictionary:
	mon["friendship"] = clampi(happiness, 0, Gen3Mon.MAX_FRIENDSHIP)
	return _changed()


func set_held_item(mon: Variant, item: int) -> Dictionary: # A letter leaves with the item it was written on.
	if item != 0 and not _holdable(item):
		return _refuse("item %d cannot be held" % item)
	if item != int(mon["item"]):
		(mon as Dictionary).erase("mail")
	mon["item"] = item
	return _changed()


func set_move(mon: Variant, slot: int, move_number: int) -> Dictionary:
	var known: int = (mon["moves"] as Array).size()
	if slot < 0 or slot >= Gen3Mon.MOVES:
		return _refuse("there is no move slot %d" % (slot + 1))
	if move_number == NO_MOVE:
		if slot < known and known == 1:
			return _refuse("a Pokémon keeps at least one move")
		if slot < known:
			Gen3Mon.forget_move(mon, slot)
		return _changed()
	if data.move(move_number).is_empty():
		return _refuse("move %d is not in this cartridge cache" % move_number)
	if slot > known:
		return _refuse("fill move slot %d first" % (known + 1))
	if slot == known:
		Gen3Mon.add_move(data, mon, move_number)
	else:
		Gen3Mon.replace_move(data, mon, slot, move_number)
	return _changed()


func gender_of(mon: Variant) -> StringName:
	match Gen3Mon.gender(data, mon):
		Gen3Mon.GENDER_MALE: return Gen2BattleMon.GENDER_MALE
		Gen3Mon.GENDER_FEMALE: return Gen2BattleMon.GENDER_FEMALE
	return Gen2BattleMon.GENDER_NONE


func set_gender(mon: Variant, gender: StringName) -> Dictionary:
	return _reshape(mon, {"gender": Gen3Mon.GENDER_FEMALE if gender == Gen2BattleMon.GENDER_FEMALE else Gen3Mon.GENDER_MALE})


func stat_rows(mon: Variant) -> Array[Dictionary]:
	return [
		{"title": "IVs, %s" % STAT_NAMES, "values": mon["ivs"], "maximum": 31, "apply": func(values: Array) -> Dictionary: return _set_ivs(mon, values)},
		{"title": "EVs, %s" % STAT_NAMES, "values": mon["evs"], "maximum": Gen3Mon.MAX_STAT_EVS, "apply": func(values: Array) -> Dictionary: return _set_evs(mon, values)},
	]


func choice_rows(mon: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"title": "Nature", "names": _nature_names(), "value": Gen3Mon.nature(mon),
		"apply": func(nature: int) -> Dictionary: return _reshape(mon, {"nature": nature})}]
	var abilities: Array = _abilities(int(mon["species"]))
	if abilities.size() > 1:
		out.append({"title": "Ability", "names": abilities.map(func(ability: int) -> String: return String(data.ability(ability).get("name", str(ability)))),
			"value": int(mon["ability_num"]), "apply": func(index: int) -> Dictionary: return _set_ability(mon, index)})
	out.append({"title": "Shiny", "names": ["No", "Yes"], "value": int(Gen3Mon.is_shiny(mon)),
		"apply": func(shiny: int) -> Dictionary: return _reshape(mon, {"shiny": shiny == 1})})
	return out


func has_world() -> bool:
	return true


func item_numbers(held: bool) -> Array[int]:
	var out: Array[int] = []
	for item: int in range(1, data.item_count() + 1):
		if _holdable(item) if held else _bagged(item):
			out.append(item)
	return out


func bag_rows() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var held: Dictionary = events.bag.counts()
	for item: int in held:
		out.append(Vector2i(item, held[item]))
	return out


func max_quantity() -> int:
	return Gen3Bag.LARGE_STACK


func set_item_quantity(item: int, quantity: int) -> Dictionary: # The bag's own rules for stacks and slots decide what fits.
	if not _bagged(item):
		return _refuse("item %d does not go in the bag" % item)
	if quantity <= 0:
		return remove_item(item)
	if not _hold(item, mini(quantity, 1 if _is_key(item) else _stack(item))):
		return _refuse("the bag has no room for that many")
	return _changed()


func _hold(item: int, wanted: int) -> bool: # False when that many do not fit.
	var held: int = int(events.bag.counts().get(item, 0))
	if wanted < held:
		events.bag.remove(item, held - wanted)
	return wanted <= held or events.bag.add(item, wanted - held)


func _stack(_item: int) -> int:
	return Gen3Bag.LARGE_STACK


func remove_item(item: int) -> Dictionary:
	var row: Dictionary = events.bag.to_row()
	for pocket: Array in row["pockets"]:
		for at: int in pocket.size():
			if int(pocket[at][0]) == item:
				pocket[at] = [0, 0]
	events.bag.from_row(row)
	if events.registered_item == item:
		events.registered_item = 0
	return _changed()


func money() -> int:
	return events.bag.money


func set_money(_account: int, balance: int) -> Dictionary:
	events.bag.money = clampi(balance, 0, Gen3Bag.MAX_MONEY)
	return _changed()


func coins() -> int:
	return events.bag.coins


func set_coins(balance: int) -> Dictionary:
	events.bag.coins = clampi(balance, 0, Gen3Bag.MAX_COINS)
	return _changed()


func set_event_flag(flag: int, active: bool) -> Dictionary:
	if flag <= 0:
		return _refuse("an event flag number is above zero")
	if active:
		events.flag_set(flag)
	else:
		events.flag_clear(flag)
	return _changed()


func badge_flags() -> Array[int]:
	var first: int = Gen3MapSpecials.FIRST_BADGE[_engine()]
	var out: Array[int] = []
	out.assign(range(first, first + 8))
	return out


func has_badge(index: int) -> bool:
	return events.flag_get(badge_flags()[index])


func set_engine_flag(flag: int, active: bool) -> Dictionary: # A badge is a flag like any other here.
	return set_event_flag(flag, active)


func _dex(caught: bool) -> Dictionary: # Species to true.
	return events.dex_caught if caught else events.dex_seen


func _enter(species: int, caught: bool, personality: int = -1) -> void:
	if caught:
		events.set_caught(species, personality)
	else:
		events.set_seen(species, personality)


func dex_rows() -> Array[Dictionary]:
	var numbers: Array = _dex(false).keys()
	numbers.sort()
	var out: Array[Dictionary] = []
	for species: int in numbers:
		out.append({"species": species, "caught": _dex(true).has(species)})
	return out


func set_seen_species(species: int, seen: bool) -> Dictionary:
	if data.species(species).is_empty():
		return _refuse("species %d is not in this cartridge cache" % species)
	if seen:
		_enter(species, false)
	else:
		_dex(false).erase(species)
		_dex(true).erase(species)
	return _changed()


func set_caught_species(species: int) -> Dictionary:
	if data.species(species).is_empty():
		return _refuse("species %d is not in this cartridge cache" % species)
	_enter(species, true)
	return _changed()


func register_owned() -> Dictionary:
	for mon: Dictionary in party():
		_register_row(mon)
	for index: int in box_count():
		for mon: Dictionary in _box(index):
			_register_row(mon)
	return _changed()


func position() -> Dictionary: # Where the next CONTINUE stands.
	var target: Dictionary = events.continue_warp
	if not target.is_empty():
		return {"map": Vector2i(int(target["group"]), int(target["number"])), "cell": Vector2i(maxi(int(target["x"]), 0), maxi(int(target["y"]), 0))}
	var field: Dictionary = save.gen3["field"]
	return {"map": Vector2i(int(field["map"][0]), int(field["map"][1])), "cell": Vector2i(int(field["at"][0]), int(field["at"][1]))}


func set_player_position(map_id: Vector2i, cell: Vector2i) -> Dictionary: # `continueGameWarp`, since the saved view and people belong to the old place.
	var header: Dictionary = data.world_map_header(map_id.x, map_id.y)
	if header.is_empty():
		return _refuse("map %d/%d is not in this cartridge cache" % [map_id.x, map_id.y])
	if not Rect2i(0, 0, mini(int(header["width"]), LAST_CELL + 1), mini(int(header["height"]), LAST_CELL + 1)).has_point(cell):
		return _refuse("that cell is outside map %d/%d" % [map_id.x, map_id.y])
	if position() != {"map": map_id, "cell": cell}:
		events.continue_warp = Gen3Warp.record(map_id.x, map_id.y, -1, cell.x, cell.y)
	return _changed()


func has_clock() -> bool: # FireRed and LeafGreen have none, and the others' starts when the player sets it.
	return Gen3Clock.CLOCK_SET.has(_engine()) and events.flag_get(Gen3Clock.CLOCK_SET[_engine()])


func last_day() -> int:
	return LAST_DAY


func clock() -> Vector3i:
	if not has_clock():
		return Vector3i.ZERO
	var time: Dictionary = Gen3Clock.local(events)
	return Vector3i(int(time["days"]), int(time["hours"]), int(time["minutes"]))


func set_clock(day: int, hour: int, minute: int) -> Dictionary: # A clock turned back takes the last daily and berry updates with it, or neither would run until it caught up.
	if not has_clock():
		return _refuse("this save has no running clock")
	var days: int = clampi(day, 0, LAST_DAY)
	var minutes: int = days * 1440 + clampi(hour, 0, 23) * 60 + clampi(minute, 0, 59)
	events.clock_offset = Gen3Clock.now() - minutes * 60
	events.berry_minute = mini(events.berry_minute, minutes)
	events.var_set(Gen3Clock.VAR_DAYS, mini(events.var_get(Gen3Clock.VAR_DAYS), days))
	return _changed()


func _engine() -> StringName:
	return Gen3FieldInput.ENGINES[data.id]


func _in_party(mon: Dictionary) -> bool: # Two rows with the same content are equal to `has`.
	return party().any(func(member: Dictionary) -> bool: return is_same(member, mon))


func _new_mon(species: int, level: int) -> Dictionary:
	if data.species(species).is_empty():
		return {}
	var at: Vector2i = position()["map"]
	var mon: Dictionary = Gen3Mon.create(data, species, clampi(level, 1, Gen3Mon.MAX_LEVEL), events.random, {
		"ot_id": events.trainer_id, "ot_name": events.player_name, "ot_gender": events.gender,
		"met_location": int(data.world_map_header(at.x, at.y).get("region_map_section", 0)),
	})
	_register_row(mon)
	return mon


func _register_row(mon: Dictionary) -> void:
	if not mon.is_empty() and not bool(mon["egg"]):
		_enter(int(mon["species"]), true, int(mon["personality"]))


func _recalculated(mon: Dictionary) -> Dictionary:
	_calculate(mon)
	if not _in_party(mon):
		mon["hp"] = Gen3Mon.max_hp(mon)
	return _changed()


func _calculate(mon: Dictionary) -> void:
	Gen3Mon.calculate_stats(data, mon)


func _set_ivs(mon: Dictionary, values: Array) -> Dictionary:
	mon["ivs"] = values.map(func(value: int) -> int: return clampi(value, 0, 31))
	return _recalculated(mon)


func _set_evs(mon: Dictionary, values: Array) -> Dictionary:
	var evs: Array = values.map(func(value: int) -> int: return clampi(value, 0, Gen3Mon.MAX_STAT_EVS))
	if Gen3Mon.ev_total({"evs": evs}) > Gen3Mon.MAX_TOTAL_EVS:
		return _refuse("EVs add up to at most %d" % Gen3Mon.MAX_TOTAL_EVS)
	mon["evs"] = evs
	return _recalculated(mon)


func _abilities(species: int) -> Array:
	return (data.species(species).get("abilities", []) as Array).map(func(ability: Variant) -> int: return int(ability)).filter(
		func(ability: int) -> bool: return ability != 0)


func _set_ability(mon: Dictionary, index: int) -> Dictionary:
	var result: Dictionary = _reshape(mon, {"parity": index})
	if bool(result["ok"]):
		mon["ability_num"] = index
	return result


func _nature_names() -> Array:
	var facts := Gen3SummaryFacts.new(data, events)
	return range(Gen3Mon.NATURES).map(func(nature: int) -> String: return facts.text("natures", nature).capitalize())


func _reshape(mon: Dictionary, wanted: Dictionary) -> Dictionary: # The nearest personality with [param wanted] changed and the nature, gender, shininess, ability and Unown letter otherwise kept.
	var species: int = int(mon["species"])
	var old: int = int(mon["personality"])
	var want: Dictionary = {"nature": Gen3Mon.nature(mon), "gender": Gen3Mon.gender(data, mon), "shiny": Gen3Mon.is_shiny(mon), "parity": old & 1}.merged(wanted, true)
	var lows: Array = range(0x100).map(func(low: int) -> bool: return low & 1 == int(want["parity"]) and Gen3Mon.gender_of(data, species, low) == int(want["gender"]))
	var owner: int = int(mon["ot_id"]) >> 16 ^ int(mon["ot_id"]) & 0xFFFF
	for step: int in 0x10000:
		var low: int = (old + step) & 0xFFFF
		if not lows[low & 0xFF]:
			continue
		for odds: int in Gen3Mon.SHINY_ODDS if want["shiny"] else 1:
			var high: int = owner ^ low ^ odds if want["shiny"] else old >> 16
			var personality: int = high << 16 | low
			if personality % Gen3Mon.NATURES != int(want["nature"]) or (owner ^ high ^ low < Gen3Mon.SHINY_ODDS) != bool(want["shiny"]):
				continue
			if species == Gen2Layout.UNOWN_SPECIES and Gen3Mon.unown_letter(personality) != Gen3Mon.unown_letter(old):
				continue
			mon["personality"] = personality
			return _recalculated(mon)
	return _refuse("this species cannot be that")


func _pocket(item: int) -> int:
	return events.bag.pocket_of(item) if item > 0 else 0


func _bagged(item: int) -> bool: # Whether it goes in the bag at all.
	return _pocket(item) != 0


func _is_key(item: int) -> bool: # Key items and HMs.
	return int(data.item(item).get("importance", 0)) != 0 or Gen3Bag.kind_of_pocket(data.id, _pocket(item)) == &"key"


func _holdable(item: int) -> bool:
	return _bagged(item) and not _is_key(item)
