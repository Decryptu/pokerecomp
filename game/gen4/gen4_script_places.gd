class_name Gen4ScriptPlaces
extends Gen4ScriptCommands
## The script commands of single places and of what changes from day to day: Pokémon that wander or swarm, the Great
## Marsh, the lottery, the ruins of the Regis, Turnback Cave, and the moving parts [Gen4FieldFeatures] runs.

const FLOORS_ABOVE: Dictionary[int, int] = { ## `FieldMenu_GetFloorsAbove`; one anywhere else.
	0x68: 0, 0xA4: 0, 0x71: 0, 0x1CE: 0, 0x89: 4, 0x8A: 3, 0x8B: 2, 0x8D: 0, 0x236: 5, 0x0B: 3, 0x0C: 2, 0x0E: 0,
}
const FLOORS_IN_JOHTO: Dictionary[int, int] = { ## `MapNumToFloorNo`; the first anywhere else.
	0xBE: 1, 0xE1: 1, 0x193: 1, 0xBF: 1, 0xC0: 2, 0xC1: 3, 0xC2: 4, 0xC3: 5, 0xC4: 6, 0x173: 1, 0x174: 2, 0x175: 3, 0x176: 4, 0x177: 5, 0x179: 1, 0x17A: 2, 0x17B: 3,
}
const GARDEN_MONS: int = 16 ## `NUM_TROPHY_GARDEN_SPECIAL_MONS`
const SAFARI_BALLS: int = 30
const LOOKOUTS: int = 11 ## The member of `encdata_ex` with 36 squares of the marsh.
const LOOKOUT_SQUARES: int = 36
const MARSH: int = 240 ## Its matrix.
const LOOKOUT_STOPS: int = 5
const BONUS_STREAK: int = 10
const TOUGH_WORDS: int = 32
const NO_WORD: int = 0xFFFF
const EVENTS: Array[int] = [0x1209, 0x1112, 0x1123, 0x1103] ## `GetDistributionEventMagicNumber`: Darkrai, Shaymin, Arceus, Rotom.
const JOHTO_EVENTS: Array[int] = [0x06F2, 0xAD7C] ## `sub_02066BC0`: the first is the Enigma Stone's.
const VAR_EVENTS: int = 0x4043
const CAVE_PILLARS: int = 3
const CAVE_ROOMS: int = 30
const CAVE_ENTRANCE: int = 268
const PILLAR_ROOM: int = 269
const GIRATINA_ROOM: int = 270
const FIRST_ROOMS: Array[int] = [271, 272, 273] ## The other fifteen follow [constant LATER_ROOMS].
const LATER_ROOMS: int = 518
const CAVE_DOORS: Dictionary[Vector2i, int] = {Vector2i(11, 1): 0, Vector2i(11, 20): 2}
const ALL_DOTS: int = 0x7F
const DOTS_DONE: int = 260 ## `RUINS_STATE_ACTIVATED_ALL_DOTS`
const DOTS: Dictionary[int, Array] = { ## The floor's lights in the ruins of Iron Island, the iceberg and the rocky peak.
	588: [Vector2i(4, 7), Vector2i(5, 5), Vector2i(5, 9), Vector2i(7, 7), Vector2i(9, 5), Vector2i(9, 9), Vector2i(10, 7)],
	590: [Vector2i(3, 7), Vector2i(5, 7), Vector2i(7, 5), Vector2i(7, 7), Vector2i(7, 9), Vector2i(9, 7), Vector2i(11, 7)],
	592: [Vector2i(5, 5), Vector2i(5, 7), Vector2i(5, 9), Vector2i(7, 7), Vector2i(9, 5), Vector2i(9, 7), Vector2i(9, 9)],
}


# --- Where things are ------------------------------------------------------------------------------------------

func cmd_get_floors_above(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var map: int = int(field.places.recall("special").get("map", 0))
	set_result(values[0], FLOORS_IN_JOHTO.get(map, 0) if field.is_heartgold() else FLOORS_ABOVE.get(map, 1))
	return false


func cmd_set_hidden_location(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FieldFlags.reveal_place(state, values[0], values[1] != 0)
	return false


func cmd_check_distribution_event(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var marks: Array[int] = JOHTO_EVENTS if field.is_heartgold() else EVENTS
	set_result(values[1], values[0] < marks.size() and state.variable(VAR_EVENTS + values[0]) == marks[values[0]])
	return false


static func cave_rooms() -> Array[int]: ## All that Turnback Cave can lead to.
	var out: Array[int] = [CAVE_ENTRANCE, PILLAR_ROOM, GIRATINA_ROOM]
	out.append_array(FIRST_ROOMS)
	out.append_array(range(LATER_ROOMS, LATER_ROOMS + CAVE_PILLARS * 6 - FIRST_ROOMS.size()))
	return out


func cmd_init_turnback_cave(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Every way out but the one the player came by leads to the same room.
	var to: int = PILLAR_ROOM
	if values[0] >= CAVE_PILLARS:
		to = GIRATINA_ROOM
	elif values[1] >= CAVE_ROOMS:
		to = CAVE_ENTRANCE
	elif state.random.next() % 100 >= 25:
		var room: int = state.random.next() % 6 + values[0] * 6
		to = FIRST_ROOMS[room] if room < FIRST_ROOMS.size() else LATER_ROOMS + room - FIRST_ROOMS.size()
	var tile: Vector3i = field.player.body.tile
	var came_by: int = CAVE_DOORS.get(Vector2i(tile.x, tile.z), 5 if tile.x == 11 else (1 if tile.x == 20 else 3))
	for warp: int in mini(field.events.warps.size(), 4):
		if warp != came_by:
			field.events.warps[warp].map = to
	return false


func cmd_activate_regi_ruins_dot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var lit: int = host.variable(values[0])
	var dot: int = DOTS.get(values[1], []).find(Vector2i(values[2], values[3]))
	if dot >= 0:
		field.sound(&"SEQ_SE_PL_JUMP2")
		lit |= 1 << dot
	set_result(values[0], DOTS_DONE if lit == ALL_DOTS else lit)
	return false


# --- Every day's -----------------------------------------------------------------------------------------------

func cmd_get_swarm_map_and_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.encounters.wild.swarm_map())
	set_result(values[1], field.encounters.wild.swarm_species())
	return false


func cmd_enable_swarms(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.memory["swarms"] = true
	return false


func cmd_activate_roaming_pokemon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.roamers.activate(values[0])
	return false


func cmd_add_trophy_garden_mon(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `TrophyGarden_AddNewMon`
	var mons: PackedByteArray = field.files.member(&"encdata_ex", 8)
	var guests: Array = field.memory.get_or_add("garden", [])
	var known: Array = guests.map(func(index: Variant) -> int: return mons.decode_u32(int(index) * 4))
	var drawn: int = field.below(GARDEN_MONS)
	while mons.decode_u32(drawn * 4) in known:
		drawn = field.below(GARDEN_MONS)
	guests.push_front(drawn)
	guests.resize(mini(guests.size(), 2))
	return false


func cmd_get_trophy_garden_slot1_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.files.member(&"encdata_ex", 8).decode_u32(int(field.memory.garden[0]) * 4))
	return false


func cmd_get_spiritomb_counter(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_SPIRITOMB))
	return false


func cmd_clear_spiritomb_counter(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_variable(Gen4FieldFlags.VAR_SPIRITOMB, 0)
	return false


func cmd_set_news_press_deadline(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.set_variable(Gen4FieldFlags.VAR_DEADLINE, values[0])
	return false


func cmd_get_news_press_deadline(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_DEADLINE))
	return false


func cmd_get_daily_random_level(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_DAILY_LEVEL))
	return false


func cmd_init_daily_random_level(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.clock.draw_level()
	return false


func cmd_check_bonus_round_streak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_BONUS_WINS) >= BONUS_STREAK)
	return false


func cmd_get_jubilife_lottery_trainer_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.variable(Gen4FieldFlags.VAR_LOTTERY))
	return false


func cmd_randomize_jubilife_lottery(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `SystemVars_RandomizeJubilifeLotteryTrainerID`
	field.clock.draw_lottery(state.random.next())
	return false


static func _alike(one: int, other: int) -> int: ## Digits from the last on (`CheckTrainerIdForMatch`).
	var out: int = 0
	while out < 5 and one % 10 == other % 10:
		one /= 10
		other /= 10
		out += 1
	return out


func cmd_check_for_jubilife_lottery_winner(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Of equals the first, and the party before the boxes.
	var best: Vector3i = Vector3i.ZERO
	var kept: Array = [state.party] + state.boxes
	for box: int in kept.size():
		for slot: int in kept[box].size():
			var mon: Dictionary = kept[box][slot]
			var digits: int = _alike(values[3], int(mon.ot_id) & 0xFFFF) if not mon.is_empty() and not mon.egg else 0
			if digits > best.x:
				best = Vector3i(digits, maxi(box - 1, 0) * Gen4State.BOX_SLOTS + slot, mini(box, 1))
	set_result(values[0], best.y)
	set_result(values[1], best.x)
	set_result(values[2], best.z)
	return false


func cmd_get_pc_boxes_free_slot_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var kept: int = 0
	for box: Array in state.boxes:
		kept += box.size() - box.count({})
	set_result(values[0], Gen4State.BOXES * Gen4State.BOX_SLOTS - kept)
	return false


func cmd_try_buffer_and_unlock_random_tough_word(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var words: Array = state.extra.get_or_add("tough_words", [])
	var locked: Array = range(TOUGH_WORDS).filter(func(word: int) -> bool: return word not in words)
	if locked.is_empty():
		set_result(values[0], NO_WORD)
		return false
	var word: int = locked[state.random.next() % locked.size()]
	words.append(word)
	set_result(values[0], word)
	return (host.helper(Gen4ScriptNames) as Gen4ScriptNames).write(values[1], (host.helper(Gen4ScriptNames) as Gen4ScriptNames).of(&"tough_words", word))


func cmd_check_all_tough_words_unlocked(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], state.extra.get("tough_words", []).size() >= TOUGH_WORDS)
	return false


# --- The Great Marsh and Pal Park ------------------------------------------------------------------------------

func cmd_start_end_safari_game(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var starts: bool = values[0] == 0
	state.set_flag(Gen4FieldFlags.SAFARI, starts)
	field.memory["safari_balls"] = SAFARI_BALLS if starts else 0
	field.memory["safari_steps"] = 0
	if starts:
		field.memory["safari_caught"] = 0
		Gen4TelevisionNews.safari_begun(state)
	else:
		field.journal.note(Gen4Journal.Place.SAFARI)
		Gen4TelevisionNews.safari_over(state)
	return false


func cmd_get_current_safari_game_caught_num(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.memory.get("safari_caught", 0))
	return false


func cmd_start_great_marsh_lookout(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `GreatMarshBinoculars_InitData`: five squares of the marsh, and who lives there.
	var squares: PackedByteArray = field.files.member(&"encdata_ex", LOOKOUTS)
	var marsh: Gen4Matrix = Gen4Matrix.parse(field.files.member(&"map_matrix", MARSH))
	var stops: Array = []
	for stop: int in LOOKOUT_STOPS:
		var at: int = field.below(LOOKOUT_SQUARES) * 4
		var square := Vector2i(squares.decode_u16(at), squares.decode_u16(at + 2))
		var map: int = marsh.header(square.x / Gen4Matrix.BLOCK, square.y / Gen4Matrix.BLOCK, field.map)
		stops.append({"map": map, "x": square.x, "z": square.y, "species": field.encounters.wild.sighted(map)})
	field.run_task(field.ask.bind({"kind": "lookout", "stops": stops}))
	return true


func cmd_use_vista_lighthouse_binoculars(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.ask.bind({"kind": "binoculars"}))
	return true


func cmd_set_clear_in_catching_show_flag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.park.act(values[0] as Gen4FieldPark.Act)
	return false


func cmd_check_has_enough_mon_for_catching_show(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Six brought over from the Game Boy Advance's cartridges.
	set_result(values[0], field.park.migrants().size() == Gen4FieldPark.MONS)
	return false


func cmd_move_catching_show_mons_to_pc_boxes(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.park.settle()
	return false


func cmd_calc_catching_show_points(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], field.park.points(values[0]))
	return false


# --- Moving parts ----------------------------------------------------------------------------------------------

func _begin(what: StringName, how: int = 0) -> bool:
	field.features.begin(what, how)
	return false


func _work(what: Callable) -> bool: ## Something moves before the script goes on.
	field.run_task(what)
	return true


func cmd_init_persisted_map_features_for_pastoria_gym(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"pastoria")


func cmd_press_pastoria_gym_button(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _work(field.features.press)


func cmd_init_persisted_map_features_for_hearthome_gym(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"hearthome")


func cmd_move_hearthome_gym_dp_lift(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _work(field.features.press)


func cmd_init_persisted_map_features_for_canalave_gym(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"canalave")


func cmd_init_persisted_map_features_for_veilstone_gym(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"veilstone")


func cmd_init_persisted_map_features_for_sunyshore_gym(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _begin(&"sunyshore", values[0])


func cmd_press_sunyshore_gym_button(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _work(field.features.press.bind(values[0]))


func cmd_init_persisted_map_features_for_eterna_gym(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"eterna")


func cmd_advance_eterna_gym_clock(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _work(field.features.press)


func cmd_init_persisted_map_features_for_villa(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"villa")


func cmd_init_persisted_map_features_for_distortion_world(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if Gen4FieldPuzzleDistortionFloor.open(field.files, field.map) == null: # Map 578, which nothing leads to.
		return false
	return _begin(&"distortion")


func cmd_do_dw_warp(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "cinematic", "what": "abyss_warp", "part": 0, "leaves": true})


func _tell(what: StringName, value: int = 0) -> bool:
	field.features.tell(what, value)
	return false


func cmd_add_distortion_world_map_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _tell(&"add", values[0])


func cmd_delete_distortion_world_map_object(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _tell(&"delete", values[0])


func cmd_reset_distortion_world_persisted_camera_angles(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _tell(&"camera")


func cmd_start_distortion_world_giratina_shadow_event(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _tell(&"shadow", values[0])


func cmd_finish_distortion_world_giratina_shadow_event(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _tell(&"shadow_ends")


func cmd_init_persisted_map_features_for_platform_lift(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"lift")


func cmd_trigger_platform_lift(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _work(field.features.press)


func cmd_check_platform_lift_not_used_when_entered_map(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.features.unused())
	return false


func cmd_init_great_marsh_tram(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"tram")


func cmd_move_great_marsh_tram(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _work(field.features.ride_tram.bind(host.variable(values[0]), values[1]))


func cmd_check_great_marsh_tram_location(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], field.features.tram_is_at(values[0]))
	return false
