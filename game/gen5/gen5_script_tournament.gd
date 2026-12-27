class_name Gen5ScriptTournament
extends Gen5ScriptHall
## The commands of the Pokémon World Tournament (`world_tournament_script_command_*.c`): the lobby where a cup is chosen
## and the stadium where its rounds are fought. The rules are [Gen5Tournament]'s, the stadium's lights and screen the zone's
## machinery's. Tournaments to download came from a server.

const FORGETS: int = 2441
const STAYED_WHOLE: int = 0xFF
const POINTS_RECORD: int = 0x21
const CANNOT_ENTER: Dictionary = {29: 48, 30: 49, 31: 50, 32: 51, 33: 52, 34: 53, 35: 54, 36: 55, 37: 48} ## What the clerk says, by regulation.
const EXPERT_FURTHER: int = 4
const RIVAL_WORD: int = 1
const FREE_NAME: int = 54 ## A row of the lists of a Mix tournament; the next one is for who is picked already.

var games: Gen5Tournament
var _there: bool = false


func _init(on: Gen5ScriptHost) -> void:
	super(on)
	games = Gen5Tournament.new(on.field.data, on.field.state)


func do_tournament_create(_values: PackedInt32Array) -> void:
	_there = true
	games.open(state.flag(FORGETS))


func do_tournament_free(_values: PackedInt32Array) -> void:
	_there = false


func get_tournament_is_created(_values: PackedInt32Array) -> int:
	return int(_there)


# What is chosen.


func do_tournament_set_round(values: PackedInt32Array) -> void:
	games.stage = values[0]


func get_tournament_get_round(_values: PackedInt32Array) -> int:
	return games.stage


func do_tournament_set_style(values: PackedInt32Array) -> void:
	games.style = clampi(values[0], 0, Gen5Tournament.STYLES.size() - 1)


func get_tournament_get_style(_values: PackedInt32Array) -> int:
	return games.style


func do_tournament_set_tournament(values: PackedInt32Array) -> void:
	games.cup = values[0] as Gen5Tournament.Cup


func get_tournament_get_tournament(_values: PackedInt32Array) -> int:
	return games.cup


func do_tournament_set_type(values: PackedInt32Array) -> void:
	games.type = values[0]


func get_tournament_get_type(_values: PackedInt32Array) -> int:
	return games.type


func do_tournament_set_category(values: PackedInt32Array) -> void:
	games.category = values[0]


func get_tournament_get_category(_values: PackedInt32Array) -> int:
	return games.category


func get_tournament_is_tournament_available(values: PackedInt32Array) -> bool:
	return games.in_category(values[0]) and games.is_open(values[0])


func get_tournament_would_open_tournament(values: PackedInt32Array) -> bool:
	return games.would_open(values[0])


func do_tournament_set_tournament_name_word(values: PackedInt32Array) -> void:
	host.names[values[0]] = games.cup_name(values[1])


# Who enters.


func get_tournament_check_regulation(_values: PackedInt32Array) -> bool:
	return games.rules().can_pick(games.roster())


func get_tournament_get_regulation_id(_values: PackedInt32Array) -> int:
	return games.rules_number()


func get_tournament_get_cant_enter_message(_values: PackedInt32Array) -> int:
	return CANNOT_ENTER[games.rules_number()] + (EXPERT_FURTHER if games.is_expert() else 0)


func cmd_tournament_call_entry_party_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen5ScriptScenes) as Gen5ScriptScenes).choose_team(games.rules(), true, values[0])


func do_tournament_set_use_battle_box(values: PackedInt32Array) -> void:
	games.from_box = values[0] == 1


func do_tournament_make_rental_party(values: PackedInt32Array) -> void:
	games.rent(values[0])


func get_tournament_get_entry_count(_values: PackedInt32Array) -> int:
	return games.size()


func cmd_tournament_call_mon_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var row: Dictionary = {"level": games.rules().level, "type": games.type if games.is_expert() else Gen5Tournament.ANY_TYPE, "barred_move": games.barred_move()}
	if games.is_rental():
		row["party"] = games.rentals
	pick(games.rules_number(), games.from_box, row)
	return hold(func() -> bool:
		if not field.asking:
			host.set_variable(values[0], int(not picked.is_empty()))
		return not field.asking)


func do_tournament_make_match(_values: PackedInt32Array) -> void:
	games.enter(picked.map(func(at: Variant) -> Dictionary: return games.roster()[int(at)]))
	games.make_match()


func cmd_tournament_show_trainer_list(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return (host.helper(Gen5ScriptScreens) as Gen5ScriptScreens).show("tournament_tree", games.tree())


# The rounds.


func get_tournament_get_opponent_obj_code(_values: PackedInt32Array) -> int:
	return games.opponent()["look"]


func do_tournament_word_opponent_name(values: PackedInt32Array) -> void:
	host.names[values[0]] = games.opponent()["name"]


func do_tournament_make_opponent_party(_values: PackedInt32Array) -> void:
	games.make_foes_team()


func _words(which: int) -> String:
	host.names[RIVAL_WORD] = state.rival_name
	return host.fill(host.word(&"tournament_words", games.words_at(which)))


func cmd_tournament_show_opponent_line(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return says(_words(values[0]), values[1], Gen5ScriptTalk.Place.AUTO)


func cmd_tournament_show_opponent_line7(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen5ScriptTalk) as Gen5ScriptTalk).say(&"system", _words(Gen5Tournament.Words.GREETING), {"place": values[0]})


func cmd_tournament_call_battle(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var setup: Dictionary = games.setup()
	(setup["trainer_a"] as Dictionary).merge({"words_lost": _words(Gen5Tournament.Words.WON), "words_won": _words(Gen5Tournament.Words.LOST)}, true)
	fight(setup)
	return hold(func() -> bool:
		if field.battles.busy():
			return false
		host.set_variable(values[0], games.end_battle(setup, int(field.battles.results.get("result", 0))))
		return true)


func get_tournament_get_round_remaining(_values: PackedInt32Array) -> int:
	var standing: int = games.left[clampi(Gen5Tournament.Stage.FINAL - games.stage, 0, 2)]
	return STAYED_WHOLE if standing == games.size() else standing


func do_tournament_record_win(_values: PackedInt32Array) -> void:
	games.record_win()


func get_tournament_get_win_count(values: PackedInt32Array) -> int:
	return games.count_wins(values[0], values[1])


func get_tournament_award_battle_points(_values: PackedInt32Array) -> int:
	var points: int = games.pay(games.points())
	Gen5Counts.add(field.family, state, POINTS_RECORD, points)
	return points


# Who came before.


func get_tournament_get_slot(values: PackedInt32Array) -> int:
	return games.last(values[0])


func get_tournament_get_slot_trainer_obj_codes(_values: PackedInt32Array) -> Array:
	return range(3).map(func(place: int) -> int: return games.look_of(games.last(place)))


func get_tournament_get_slot_trainer_obj_codes_31(values: PackedInt32Array) -> Array:
	return get_tournament_get_slot_trainer_obj_codes(values)


func get_world_tournament_is_trainer_beaten(values: PackedInt32Array) -> bool:
	return games.has_met(values[0])


func cmd_tournament_show_win_record(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Its answer is whether X closed it.
	return (host.helper(Gen5ScriptScreens) as Gen5ScriptScreens).show("tournament_wins", {}, [values[0]])


# What a Mix tournament lends.


func do_tournament_reset_picks(_values: PackedInt32Array) -> void:
	games.reset_picks()


func do_tournament_reset_picks_31(_values: PackedInt32Array) -> void:
	games.reset_picks()


func do_tournament_random_pick(values: PackedInt32Array) -> void:
	games.pick_any(values[0])


func do_tournament_set_pick(values: PackedInt32Array) -> void:
	games.picks[values[0]] = values[1]


func do_tournament_word_pick_species(values: PackedInt32Array) -> void:
	(host.helper(Gen5ScriptWords) as Gen5ScriptWords).species_of(values[0], games.picked(values[1]))


func do_tournament_swap_picked_mon(_values: PackedInt32Array) -> void:
	games.swap_picked()


func _rows(context: Gen5ScriptContext, team: Array, of_foe: bool) -> Array:
	return range(team.size()).map(func(slot: int) -> String:
		(host.helper(Gen5ScriptWords) as Gen5ScriptWords).species_of(0, team[slot])
		return host.text(context.bank, FREE_NAME + int(games.is_picked(slot, of_foe))))


func cmd_tournament_list_party_mon(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var rows: Array = _rows(context, games.foes_team, true)
	for slot: int in rows.size():
		(host.helper(Gen5ScriptTalk) as Gen5ScriptTalk).add_row(rows[slot], games.size() if games.is_picked(slot, true) else slot)
	return false


func cmd_tournament_show_party_list(context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	field.put({"kind": "team_window", "rows": _rows(context, games.own, false)})
	return false


func do_tournament_close_party_list(_values: PackedInt32Array) -> void:
	field.put({"kind": "team_window", "rows": []})
