class_name Gen5ScriptPastimes
extends Gen5ScriptCommands
## The commands of those who only have something to tell or to pass the time with: television, collectors, the stadiums' trainers, the lift.

enum Program { INTERVIEW, MOVES, HOROSCOPE }

const COLLECTORS: Array[int] = [0, 4, 3, 1, 2, 0] ## The member of each one's price list.
const TV_LINES: Dictionary[Program, Vector2i] = {Program.MOVES: Vector2i(50, 50), Program.HOROSCOPE: Vector2i(100, 80)} ## The first and how many.
const INTERVIEWS: int = 36
const FOR_ALL: int = 22 ## The first interviews; the others have a line for girls and one for boys.
const FOR_BOYS: int = 36
const ABOUT_RIVAL: Array[Array] = [[10, "met"], [12, "species"]] ## The line without and the next with it.
const STAR: int = 573 ## Cinccino, for a party of nothing but eggs.
const COMMERCIALS: Vector2i = Vector2i(180, 8)
const QUIZ: Array[int] = [ ## What answers each question.
	1697, 1494, 1689, 1534, 1671, 1443, 1572, 1699, 1562, 1717, 1547, 1538, 1696, 1405, 585, 522,
	599, 587, 595, 520, 511, 531, 563, 528, 555, 594, 518, 581, 618, 709, 1579,
]
const EASY: int = 22
const STUCK_FOR: int = 42 ## Frames in a pile of leaves,
const SINKS: int = 10 << 12 ## and how deep
const SINKS_BY: int = 5 << 12
const BIRTHDAY: Array[int] = [52, 83]
const TRAINS: Array[int] = [9, 1, 3, 5, 4, 2, 6, 8, 0, 7] ## In Anville Town, by the day's last figure.
const TRAIN_MODELS: Array[int] = [117, 117, 118, 133, 248, 249, 250, 251, 252, 253, 254]
const RARE_TRAIN: int = 10
const RARE_DAYS: Array[Vector2i] = [Vector2i(10, 1), Vector2i(10, 14), Vector2i(12, 30), Vector2i(2, 1), Vector2i(6, 12)]
const STADIUM_ROW: int = 8 ## `{group, day, model, trainer}`
const FLOOR_ROW: int = 10 ## `{line, zone, x, y, z}`
const NO_FLOOR: int = 0xFFFF
const LINES: int = 52
const FIRST_LINE: int = 80
const SPECIALS: Dictionary[int, Dictionary] = { ## From a distribution: where they were met, whether they shine, the form, and a move that they must not know yet.
	251: {"met": 30010, "used": 30011, "shiny": false}, 243: {"met": 30012, "used": 30013, "shiny": true}, 244: {"met": 30012, "used": 30013, "shiny": true},
	245: {"met": 30012, "used": 30013, "shiny": true}, 647: {"form": 0}, 648: {"move": 547}, 649: {}, 492: {}, 645: {"form": 1, "radar": 30015},
}
const DRAGONS: Dictionary[StringName, int] = {RomRegistry.BLACK: 643, RomRegistry.WHITE: 644}


var _floors: Array[PackedInt32Array] = [] ## Where the lift goes.


func _words_at(bytes: PackedByteArray, at: int, count: int) -> PackedInt32Array:
	return PackedInt32Array(range(count).map(func(index: int) -> int: return bytes.decode_u16(at + index * 2)))


func _own(name: String, otherwise: Dictionary = {}) -> Dictionary: ## A saved record of one of these.
	return state.extra.get_or_add(name, otherwise)


func do_hollow_rival_set_value(values: PackedInt32Array) -> void:
	(_own("hollow_rival").get_or_add("values", {}) as Dictionary)[str(values[0])] = values[1]


func get_hollow_rival_get_value(values: PackedInt32Array) -> int:
	return int((_own("hollow_rival").get("values", {}) as Dictionary).get(str(values[0]), 0))


func do_hollow_rival_set_flag(values: PackedInt32Array) -> void:
	(_own("hollow_rival").get_or_add("flags", {}) as Dictionary)[str(values[0])] = true


func do_hollow_rival_set_met(_values: PackedInt32Array) -> void:
	_own("hollow_rival").merge({"met": true, "meeting": 0}, true)


func get_hollow_rival_get_counter(_values: PackedInt32Array) -> int:
	return int(_own("hollow_rival").get("meeting", 0))


func do_hollow_rival_set_species(values: PackedInt32Array) -> void:
	_own("hollow_rival")["species"] = values[0]


func _price(item: int, group: int) -> int:
	var list: PackedInt32Array = field.files.member(&"item_collector", COLLECTORS[group]).to_int32_array()
	for at: int in range(0, list.size() - 1, 2):
		if list[at] == item:
			return list[at + 1]
	return 0


func get_item_collector_get_price(values: PackedInt32Array) -> int:
	return _price(values[0], values[1])


func get_item_collector_check_group(values: PackedInt32Array) -> bool:
	return state.item_counts().keys().any(func(item: int) -> bool: return _price(item, values[0]) > 0)


func do_item_collector_sell(values: PackedInt32Array) -> void:
	state.money = mini(state.money + _price(values[0], values[1]), Gen5State.MOST_MONEY)


func do_word_load_item_collector_price(values: PackedInt32Array) -> void:
	host.names[values[2]] = str(_price(values[0], values[1]))


func get_tv_gen_program_message_id(values: PackedInt32Array) -> int:
	var rival: Dictionary = _own("hollow_rival")
	var star: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon.egg)
	host.names[0] = state.player_name
	host.names[3] = host.word(&"species_names", star[0].species if not star.is_empty() else STAR)
	if rival.has("species"):
		host.names[1] = host.word(&"species_names", int(rival.species))
	if values[0] != Program.INTERVIEW:
		var lines: Vector2i = TV_LINES.get(values[0], Vector2i(0, 1))
		return lines.x + field.below(lines.y)
	var out: int = field.below(INTERVIEWS)
	if out < FOR_ALL:
		return out
	out -= FOR_ALL
	for pair: Array in ABOUT_RIVAL:
		if out == pair[0] or out == pair[0] + 1:
			out = pair[0] + int(rival.has(pair[1]))
	return out + (FOR_BOYS if state.gender == 0 else FOR_ALL)


func get_tv_check_commercial(values: PackedInt32Array) -> bool:
	return field.below(100) < (10 if values[0] != 0 else 20)


func get_tv_gen_commercial_message_id(_values: PackedInt32Array) -> int:
	return COMMERCIALS.x + field.below(COMMERCIALS.y)


func get_pep_quiz_generate(values: PackedInt32Array) -> Array: ## The question's line, its answer's and the word that is right.
	var birthday: Array = state.extra.get("birthday", [])
	if birthday == [today().month, today().day]:
		return BIRTHDAY + [QUIZ[-1]]
	var number: int = field.below(QUIZ.size() - 1 if values[0] != 0 else EASY)
	return [EASY + number, EASY + QUIZ.size() + number, QUIZ[number]]


func get_anville_train_get_daily_index(_values: PackedInt32Array) -> int:
	return RARE_TRAIN if Vector2i(today().month, today().day) in RARE_DAYS else TRAINS[today().day % 10]


func get_anville_train_get_model_id(values: PackedInt32Array) -> int:
	return TRAIN_MODELS[values[0] if values[0] < TRAIN_MODELS.size() else 0]


func get_get_random_distinct_six(_values: PackedInt32Array) -> Array:
	var left: Array = range(FIRST_LINE, FIRST_LINE + LINES)
	return range(6).map(func(_turn: int) -> int: return left.pop_at(field.below(left.size())))


func _stadium(row: int) -> PackedInt32Array: ## A row of today's trainers.
	return _words_at(field.files.member(&"scrcmd_stadium", 0), row * STADIUM_ROW, STADIUM_ROW / 2)


func _stadium_rows() -> int:
	return field.files.member(&"scrcmd_stadium", 0).size() / STADIUM_ROW


func _stadium_find(group: int, day: int) -> PackedInt32Array:
	for row: int in _stadium_rows():
		if _stadium(row)[0] == group and _stadium(row)[1] == day:
			return _stadium(row)
	return _stadium(0)


func _stand_in(id: int, script: int, model: int = -1) -> void: ## Before the people of the zone come.
	var row: Dictionary = field.events.person(id)
	if not row.is_empty():
		row.script = script
		if model >= 0:
			row.gfx = model


func do_stadium_setup_actor_single(values: PackedInt32Array) -> void:
	_stand_in(values[1], Gen5ScriptTrainers.FIRST_TRAINER + _stadium_find(values[0], values[2])[3])


func do_stadium_setup_actors_double(values: PackedInt32Array) -> void:
	var trainer: int = _stadium_find(values[0], values[3])[3]
	_stand_in(values[1], Gen5ScriptTrainers.FIRST_TRAINER + trainer)
	_stand_in(values[2], Gen5ScriptTrainers.SECOND_HALF + trainer)


func do_stadium_setup_actors_triple(values: PackedInt32Array) -> void:
	for index: int in 3:
		var row: PackedInt32Array = _stadium(values[index + 3])
		_stand_in(values[index], Gen5ScriptTrainers.FIRST_TRAINER + row[3], row[2])


func do_stadium_reset_trainer_flags(_values: PackedInt32Array) -> void:
	for row: int in _stadium_rows():
		state.set_trainer_beaten(_stadium(row)[3], false)


func cmd_elevator_set_table_ptr(context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## The floors stand among the script's own bytes.
	_floors.clear()
	for at: int in range(values[0], context.bytes.size() - FLOOR_ROW + 1, FLOOR_ROW):
		if context.bytes.decode_u16(at) == NO_FLOOR:
			break
		_floors.append(_words_at(context.bytes, at, FLOOR_ROW / 2))
	return false


func do_elevator_build_list_menu(_values: PackedInt32Array) -> void:
	var talk := host.helper(Gen5ScriptTalk) as Gen5ScriptTalk
	for index: int in _floors.size():
		if _floors[index][1] != field.zone:
			talk.do_list_menu_add(PackedInt32Array([_floors[index][0], 0xFFFF, index]))


func cmd_elevator_change_map(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] >= _floors.size():
		return false
	var to: PackedInt32Array = _floors[values[0]]
	field.run_task(field.change_zone.bind(&"warp", {"zone": to[1], "at": Vector3i(to[2], to[3], to[4]), "facing": Gen4Object.Way.SOUTH}))
	return true


func do_pedometer_start(_values: PackedInt32Array) -> void:
	field.memory["pedometer"] = 0


func get_pedometer_get(_values: PackedInt32Array) -> int:
	return int(field.memory.get("pedometer", 0))


func do_pedometer_end(_values: PackedInt32Array) -> void:
	field.memory.erase("pedometer")


func get_party_find_ex(values: PackedInt32Array) -> Array: ## One of a distribution: its slot and whether it is there.
	for slot: int in state.party.size():
		if int(state.party[slot].species) == values[0] and _special(state.party[slot], "met") and (values[1] == 0 or not _knows_song(state.party[slot])):
			return [slot, true]
	return [0, false]


func _knows_song(mon: Dictionary) -> bool:
	return SPECIALS[int(mon.species)].get("move", -1) in mon.moves


func _special(mon: Dictionary, place: String) -> bool:
	var row: Variant = SPECIALS.get(int(mon.species))
	if row == null or int(mon.egg_location) != 0 or row.has("form") and int(mon.form) != row.form:
		return false
	if row.has("radar") and int(mon.met_location) == row.radar:
		return true
	return bool(mon.fateful) and (not row.has(place) or int(mon.met_location) == row[place] and MonRecord.is_shiny(mon) == row.shiny)


func do_set_special_transfer_used(values: PackedInt32Array) -> void:
	var mon: Dictionary = state.party[values[1]]
	if _special(mon, "met") and SPECIALS[int(mon.species)].has("used"):
		mon.met_location = SPECIALS[int(mon.species)].used


func get_control_legend_mon(values: PackedInt32Array) -> Variant: ## Reshiram or Zekrom goes ahead, out of the box if it must.
	var here: int = _dragon(state.party)
	if values[0] == 0:
		return here >= 0
	if values[0] == 2 and here < 0:
		for box: Array in state.boxes:
			var slot: int = _dragon(box)
			if slot >= 0:
				var left: Dictionary = state.party[-1]
				state.party[-1] = box[slot]
				box[slot] = left
	here = _dragon(state.party)
	if here > 0:
		state.party.push_front(state.party.pop_at(here))
	return []


func _dragon(among: Array) -> int:
	return among.find_custom(func(mon: Dictionary) -> bool:
		return not mon.is_empty() and int(mon.species) == DRAGONS.get(field.data.id, 0) and int(mon.ot_id) == state.trainer_id)


func do_trainer_card_set_fave_mon(values: PackedInt32Array) -> void:
	if values[0] < state.party.size():
		var mon: Dictionary = state.party[values[0]]
		state.extra["favourite"] = {"species": mon.species, "form": mon.form, "egg": mon.egg, "gender": Gen5Mon.gender(field.data, mon)}


func get_item_get_random_owned_tm_move(_values: PackedInt32Array) -> int:
	var machines: Array = state.item_counts().keys().filter(func(item: int) -> bool: return Gen5Machines.place(item) >= 0)
	return Gen5Machines.move_of(field.data, machines[field.below(machines.size())]) if not machines.is_empty() else 0


func get_start_count_other_ot_ids_task(_values: PackedInt32Array) -> int: ## How many trainers the boxed Pokémon come from.
	var seen: Dictionary = {}
	for box: Array in state.boxes:
		for mon: Dictionary in box:
			if not mon.is_empty() and int(mon.ot_id) != state.trainer_id:
				seen[int(mon.ot_id)] = true
	return seen.size()


func get_ruins_get_step_counter(_values: PackedInt32Array) -> int:
	return field.strides.in_ruins()


func get_tips_get_message(_values: PackedInt32Array) -> int:
	return field.strides.in_ruins()


func do_ruins_start_underwater_effect(_values: PackedInt32Array) -> void:
	field.put({"kind": "underwater"})


func do_lens_flare_request(_values: PackedInt32Array) -> void: ## For the next place.
	field.put({"kind": "lens_flare"})


func cmd_call_leaf_pile_stuck(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## `EventLeafPileStuck_Callback`
	field.run_task(_sink_in_leaves)
	return true


func _sink_in_leaves() -> void:
	var body: Gen5Actor = field.player.body
	field.put({"kind": "field_effect", "effect": "leaves", "object": body, "x": body.tile.x, "z": body.tile.z})
	for frame: int in STUCK_FOR:
		body.nudge.y = maxi(-(frame + 1) * SINKS_BY, -SINKS)
		var way: int = field.player.way_from(field.pad)
		if way >= 0 and body.finished():
			body.order(Gen4ObjectAction.SPOT_FAST + way)
		await field.wait(1)
	body.nudge.y = 0
	body.order(Gen4ObjectAction.JUMP_ON_SPOT_FAST + body.facing)
	while not body.finished():
		await field.wait(1)
	body.release()
