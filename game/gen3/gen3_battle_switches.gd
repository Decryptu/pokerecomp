class_name Gen3BattleSwitches
extends Gen3BattleHits # Who stands on the field: recalling, sending out, replacing the fainted, running, and `various`.

const PASSED_STATUS2: int = STATUS2_CONFUSION | STATUS2_FOCUS_ENERGY | STATUS2_SUBSTITUTE | STATUS2_ESCAPE_PREVENTION | STATUS2_CURSED # What Baton Pass hands on.
const PASSED_STATUS3: int = STATUS3_LEECHSEED_BATTLER | STATUS3_LEECHSEED | STATUS3_ALWAYS_HITS | STATUS3_PERISH_SONG | STATUS3_ROOTED | STATUS3_MUDSPORT | STATUS3_WATERSPORT
const OPTIONAL: int = 0x80 # `PARTY_SCREEN_OPTIONAL` and `SWITCH_IGNORE_ESCAPE_PREVENTION`.
const NOT_SWITCHED: int = 6
const VARIOUS: Dictionary = { # `Cmd_various` by number; what is missing only waits.
	&"emerald": {0: &"_cancel_multi_turn", 1: &"_aim_back", 2: &"_check_running", 3: &"_aim_again", 4: &"_check_fainted", 5: &"_forget_entry", 6: &"_check_choice", 7: &"_forgive_faint",
		8: &"_show_mood", 9: &"_judge", 10: &"_judged_against_foe", 11: &"_judged_against_player", 12: &"_judged_against_both", 14: &"_open_referee_box", 15: &"_close_referee_box",
		16: &"_referee_says", 19: &"_recall_left", 20: &"_recall_right", 21: &"_turn_music_down", 22: &"_turn_music_up", 23: &"_note_ailing", 24: &"_shake_off_status",
		25: &"_teleport_out", 26: &"_play_trainer_defeated"},
	&"firered": {0: &"_cancel_multi_turn", 1: &"_aim_back", 2: &"_check_running", 3: &"_aim_again", 4: &"_check_fainted", 5: &"_forget_entry", 6: &"_check_choice", 7: &"_forgive_faint",
		8: &"_count_recalled", 9: &"_recall_left", 10: &"_recall_right", 11: &"_play_flute"},
	&"ruby": {0: &"_cancel_multi_turn", 1: &"_aim_back", 2: &"_check_running", 3: &"_aim_again", 4: &"_check_fainted", 5: &"_forget_entry", 6: &"_check_choice"},
}
const ASK_FORFEIT: int = 13
const REFEREE_SAYS: int = 16 # Its operand is a line of theirs, not a battler.
const CONFIRMED_ACTION: int = 3 # The last of [Gen3BattleSelection]'s states.
const RUNS: int = 0 # `IsRunningFromBattleImpossible`.
const CANNOT_RUN: int = 1
const PREVENTED: int = 2
const TRIES_WEIGHT: int = 30
const MUSIC: Dictionary = { # Songs the engine itself starts.
	&"emerald": {"wild": MUS_VICTORY_WILD, "trainer": MUS_VICTORY_TRAINER, "leader": MUS_VICTORY_GYM_LEADER, "league": MUS_VICTORY_LEAGUE, "villain": MUS_VICTORY_AQUA_MAGMA},
	&"firered": {"wild": 311, "trainer": 310, "leader": 312},
}

var switch_bar: int = 0 # What `PARTY_ACTION_*` says about leaving: 0 free, 1 held, 2 held by an ability.


func _load_battler(who: Gen3Battler) -> void: # `REQUEST_ALL_BATTLE` into `gBattleMons`.
	var row: Dictionary = parties[who.side()][who.party_index]
	who.species = int(row["species"])
	who.level = int(row["level"])
	who.hp = int(row["hp"])
	who.item = int(row["item"])
	who.status1 = int(row["status"])
	who.friendship = int(row["friendship"])
	who.experience = int(row["exp"])
	who.personality = int(row["personality"])
	who.ot_id = int(row["ot_id"])
	who.ot_name = String(row["ot_name"])
	who.nickname = String(row["nickname"])
	who.transformed_species = 0
	for stat: int in 6:
		who.stats[stat] = int(row["stats"][stat])
		who.ivs[stat] = int(row["ivs"][stat])
	for slot: int in 4:
		var known: bool = slot < (row["moves"] as Array).size()
		who.moves[slot] = int(row["moves"][slot]) if known else 0
		who.pp[slot] = int(row["pp"][slot]) if known else 0
		who.pp_ups[slot] = int(row["pp_ups"][slot]) if known else 0
	who.types = _types_of(who.species)
	who.ability = _ability_of(who.species, int(row["ability_num"]))
	hidden &= ~_bit(who.index)


func _release_foes(of: int, trapped: bool) -> void: # What a battler that leaves was holding on others.
	for battler: Gen3Battler in mons.slice(0, battler_count):
		if trapped and battler.status2 & STATUS2_ESCAPE_PREVENTION != 0 and battler.disable.preventing_escape == of:
			battler.status2 &= ~STATUS2_ESCAPE_PREVENTION
		battler.status2 &= ~(STATUS2_INFATUATION_BASE << of)
		if battler.status2 & STATUS2_WRAPPED != 0 and battler.wrapped_by == of:
			battler.status2 &= ~STATUS2_WRAPPED


func _forget_moves(who: Gen3Battler, ruby_alone: bool) -> void: # The records of moves used on and by a battler.
	who.last_hit_by = Gen3Battler.NO_BATTLER
	who.last_move = 0
	who.last_landed_move = 0
	who.last_hit_type = 0
	who.last_resulting_move = 0
	who.last_printed_move = 0
	who.last_taken_move = 0
	who.last_taken_from.fill(0)
	who.choice_move = 0
	who.flash_fire = false
	who.roused = false
	for other: Gen3Battler in mons.slice(0, battler_count):
		if ruby_alone and engine == &"ruby":
			break
		if other != who and (engine != &"emerald" or other.side() != who.side()):
			other.last_taken_move = 0
		other.last_taken_from[who.index] = 0
	if engine == &"emerald":
		who.known_moves.fill(0)
		who.known_ability = 0


func _clear_fainted(who: Gen3Battler) -> void: # `FaintClearSetData`.
	who.reset_stages()
	who.status2 = 0
	who.status3 = 0
	_release_foes(who.index, true)
	who.disable = Gen3Battler.Disable.new()
	who.disable.first_turn = 2
	var kept: Gen3Battler.Protect = who.protect
	who.protect = Gen3Battler.Protect.new()
	for key: StringName in [&"physical_damage", &"special_damage", &"physical_battler", &"special_battler"]:
		who.protect.set(key, kept.get(key))
	_forget_moves(who, true)
	who.types = _types_of(who.species)


func _enter_battler(who: Gen3Battler) -> void: # `SwitchInClearSetData`.
	var passed: bool = current_move != MOVE_UNAVAILABLE and _effect_of(current_move) == EFFECT_BATON_PASS
	var before: Gen3Battler.Disable = who.disable
	who.disable = Gen3Battler.Disable.new()
	for other: Gen3Battler in mons.slice(0, battler_count):
		if other.status3 & STATUS3_ALWAYS_HITS == 0 or (other.disable if other != who else before).sure_hit != who.index:
			continue
		if not passed:
			other.status3 &= ~STATUS3_ALWAYS_HITS
			other.disable.sure_hit = 0
		elif other.side() != who.side():
			other.status3 = other.status3 & ~STATUS3_ALWAYS_HITS | ALWAYS_HITS_TURN * 2
	_release_foes(who.index, not passed)
	if passed:
		who.status2 &= PASSED_STATUS2
		who.status3 &= PASSED_STATUS3
		who.disable.substitute_hp = before.substitute_hp
		who.disable.sure_hit = before.sure_hit
		who.disable.perish_timer = before.perish_timer
		who.disable.preventing_escape = before.preventing_escape if engine != &"ruby" else 0
	else:
		who.reset_stages()
		who.status2 = 0
		who.status3 = 0
	move_result = 0
	who.disable.first_turn = 2
	who.disable.truant_switch_in = before.truant_switch_in if engine == &"emerald" else 0
	if arena != null:
		arena.turn = -1
	_forget_moves(who, true)
	current_move = 0


func _c_cleareffectsonfaint(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	if arena == null or mons[active].hp == 0:
		_set_status(active, 0)
	_clear_fainted(mons[active])
	return true


func _team_hp(party: Array, slots: int) -> int:
	var total: int = 0
	for row: Dictionary in party.slice(0, slots):
		total += int(row["hp"]) if _row_alive(row) else 0
	return total


func _c_checkteamslost(_args: Array[int]) -> bool:
	if _team_hp(parties[PLAYER], PARTNER_START if _is(Type.INGAME_PARTNER) else PARTY_SIZE) == 0:
		battle_outcome |= B_OUTCOME_LOST
	if _team_hp(parties[OPPONENT], PARTY_SIZE) == 0:
		battle_outcome |= B_OUTCOME_WON
	return true


func _c_returnatktoball(_args: Array[int]) -> bool:
	active = attacker
	if hit_marker & _faint_marker(active) == 0:
		_emit("recall", {"battler": active, "mon": mon(active)})
	return true


func _c_returntoball(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_emit("recall", {"battler": active, "mon": mon(active)})
	return true


func _c_getswitchedmondata(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	mons[active].party_index = mons[active].switch_into
	return true


func _c_switchindataupdate(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var who: Gen3Battler = mons[active]
	_load_battler(who)
	if knocked_off[who.side()] & 1 << who.party_index != 0:
		who.item = 0
	_enter_battler(who)
	_rouses(who)
	script_battler = active
	_buff_nick(text_buffer_1, active, who.party_index)
	return true


func _c_switchinanim(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_see(active)
	absent &= ~_bit(active)
	_throw_out(active)
	if _side(active) == OPPONENT and engine != &"ruby":
		mons[active].switch_into = Gen3Battler.NO_PARTY_SLOT
	if arena != null:
		arena.open(mons[PLAYER].hp, mons[OPPONENT].hp)
	if args[1] != 0 and mons[active].status2 & STATUS2_SUBSTITUTE != 0:
		_emit("substitute", {"battler": active, "shown": true, "behind": true})
	return true


func _see(battler: int) -> void: # The Pokédex entry of a foe that came out, for whoever keeps the Pokédex: its personality by species, which Ruby notes at the catch alone.
	var unseen: int = Type.LINK | Type.EREADER_TRAINER
	if engine == &"firered":
		unseen |= Type.OLD_MAN_TUTORIAL | Type.POKEDUDE | (0 if _is(Type.GHOST_UNVEILED) else Type.GHOST)
	elif engine == &"ruby":
		unseen |= Type.BATTLE_TOWER
	else:
		unseen |= FRONTIER
	if _side(battler) == OPPONENT and type_flags & unseen == 0 and not (results["seen"] as Dictionary).has(mons[battler].species):
		results["seen"][mons[battler].species] = mons[battler].personality if engine != &"ruby" else -1


func _c_jumpifcantswitch(args: Array[int]) -> bool:
	active = _battler_for(args[0] & ~OPTIONAL)
	var who: Gen3Battler = mons[active]
	if args[0] & OPTIONAL == 0 and (who.status2 & (STATUS2_WRAPPED | STATUS2_ESCAPE_PREVENTION) != 0 or who.status3 & STATUS3_ROOTED != 0):
		return _jump(args[1])
	return _jump_if(not _has_reserve(who), args[1])


func _has_reserve(who: Gen3Battler) -> bool:
	var slots: Array = _slots(who.index)
	var out: Array[int] = [who.party_index]
	if slots.size() == PARTY_SIZE:
		out = [mons[who.side()].party_index, mons[who.side() + (2 if _is_double() else 0)].party_index]
	return slots.any(func(slot: int) -> bool: return _row_alive(parties[who.side()][slot]) and not slot in out)


func _c_openpartyscreen(args: Array[int]) -> bool:
	var battler: int = _battler_for(args[0] & ~OPTIONAL)
	var who: Gen3Battler = mons[battler]
	if args[0] in [BS_FAINTED_LINK_MULTIPLE_1, BS_FAINTED_LINK_MULTIPLE_2] or who.special.has_replacement and reply.is_empty():
		return true
	if reply.is_empty() and _none_to_switch(battler):
		active = battler
		absent |= _bit(active)
		hit_marker &= ~_faint_marker(active)
		return _jump(args[1])
	active = battler
	var reason: String = "shift" if args[0] & OPTIONAL != 0 else ("baton_pass" if hit_marker & _faint_marker(battler) == 0 else "fainted")
	var slot: int = _choose_replacement(battler, reason)
	if slot < 0:
		return false
	who.switch_answer = slot
	who.special.has_replacement = who.special.has_replacement or args[0] & OPTIONAL == 0 and reason == "fainted"
	return true


func _choose_replacement(battler: int, reason: String) -> int: # The party slot that comes in, 6 for none, or -1 while the player is asked.
	if not _known(battler):
		if engine == &"emerald":
			mons[battler].switch_into = Gen3Battler.NO_PARTY_SLOT
		return _ai_replacement(battler) if arena == null else mons[battler].party_index + 1
	if arena != null: # In the order they came in.
		return mons[battler].party_index + 1
	switch_bar = 0
	return _ask_switch(battler, reason)


func _ask_switch(battler: int, reason: String) -> int:
	var refusals: Dictionary = _switch_refusals(battler)
	if reply.is_empty():
		_ask({"kind": "switch", "battler": battler, "reason": reason, "blocked": refusals})
		return -1
	var slot: int = int(reply.get("party", NOT_SWITCHED))
	var cancelled: bool = bool(reply.get("cancel", false)) or slot < 0 or slot >= PARTY_SIZE
	reply = {}
	if cancelled and reason in ["choice", "shift"]:
		return NOT_SWITCHED
	if cancelled or refusals.has(slot) or (parties[_side(battler)][slot] as Dictionary).is_empty():
		if refusals.has(slot):
			_say(refusals[slot])
		_ask({"kind": "switch", "battler": battler, "reason": reason, "blocked": refusals})
		return -1
	return slot


func _switch_refusals(battler: int) -> Dictionary: # Why each party slot cannot come in, as `TrySwitchInPokemon` words it.
	var out: Dictionary = {}
	var slots: Array = _slots(battler)
	for slot: int in PARTY_SIZE:
		var words: String = _switch_refusal(battler, slot, slots) if not (parties[_side(battler)][slot] as Dictionary).is_empty() else ""
		if words != "":
			out[slot] = words
	return out


func _switch_refusal(battler: int, slot: int, slots: Array) -> String:
	var row: Dictionary = parties[_side(battler)][slot]
	if row.is_empty():
		return _text("no_energy")
	string_vars[0] = String(row["nickname"])
	if not slot in slots:
		string_vars[0] = String(_trainer_row("partner").get("name", ""))
		return _text("not_yours")
	if int(row["hp"]) == 0:
		return _text("no_energy")
	for other: int in _knows_battlers(_side(battler)):
		if mons[other].party_index == slot:
			return _text("already_in_battle")
	if bool(row["egg"]):
		return _text("egg_cannot_battle")
	if _is_double() and slots.size() == PARTY_SIZE and mons[battler ^ 2].switch_into == slot:
		return _text("already_selected")
	if switch_bar == PREVENTED:
		var held_by: Gen3Battler = mons[mons[battler].preventing_switch]
		last_ability = held_by.ability
		_buff_nick(text_buffer_1, held_by.index, held_by.party_index, true)
		_buff_nick(text_buffer_2, battler, mons[battler].party_index, true)
		return _text("prevents_switching")
	if switch_bar == CANNOT_RUN:
		string_vars[0] = _nickname(battler)
		return _text("cannot_switch_out")
	return ""


func _c_switchhandleorder(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	if args[1] == 0:
		for battler: int in battler_count:
			mons[battler].switch_into = mons[battler].switch_answer
	elif args[1] >= 2:
		communication[0] = mons[active].switch_answer
		mons[active].switch_into = mons[active].switch_answer
		_buff_species(text_buffer_1, mons[attacker].species)
		_buff_nick(text_buffer_2, active, mons[active].switch_answer)
	return true


func _c_switchineffects(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var who: Gen3Battler = mons[active]
	var side: int = who.side()
	_count_sent(active)
	hit_marker &= ~_faint_marker(active)
	who.special.has_replacement = false
	if side_statuses[side] & SIDE_STATUS_SPIKES_DAMAGED == 0 and side_statuses[side] & SIDE_STATUS_SPIKES != 0 and not who.has_type(TYPE_FLYING) and who.ability != ABILITY_LEVITATE:
		return _spike(who, args[0])
	if who.ability == ABILITY_TRUANT and who.disable.truant_switch_in == 0:
		who.disable.truant = 1
	who.disable.truant_switch_in = 0
	if _ability_switches_in(active) or _item_switches_in(active):
		return false
	side_statuses[side] &= ~SIDE_STATUS_SPIKES_DAMAGED
	for at: int in battler_count:
		if turn_order[at] == active:
			action_order[at] = B_ACTION_CANCEL_PARTNER
	for battler: int in battler_count:
		hp_on_switch_out[_side(battler)] = mons[battler].hp
	return true


func _spike(who: Gen3Battler, code: int) -> bool:
	side_statuses[who.side()] |= SIDE_STATUS_SPIKES_DAMAGED
	if engine == &"emerald":
		who.status2 &= ~STATUS2_DESTINY_BOND
		hit_marker &= ~HITMARKER_DESTINYBOND
	move_damage = maxi(1, who.max_hp() / ((5 - sides[who.side()].spikes) * 2))
	script_battler = who.index
	return _interrupt("SpikesOnTarget" if code == BS_TARGET else ("SpikesOnAttacker" if code == BS_ATTACKER else "SpikesOnFaintedBattler"))


func _c_resetsentmonsvalue(_args: Array[int]) -> bool:
	var bits: int = 0
	for battler: int in range(0, battler_count, 2):
		bits |= 1 << mons[battler].party_index
	for foe: int in range(1, battler_count, 2):
		sent_in[foe >> 1] = bits
	return true


func _c_setatktoplayer0(_args: Array[int]) -> bool:
	attacker = 0
	return true


func _c_atknameinbuff1(_args: Array[int]) -> bool:
	_buff_nick(text_buffer_1, attacker, mons[attacker].party_index)
	return true


func _c_cancelallactions(_args: Array[int]) -> bool:
	for at: int in battler_count:
		action_order[at] = B_ACTION_CANCEL_PARTNER
	return true


func _c_removeitem(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	mons[active].used_item = mons[active].item
	_set_item(active, 0)
	return true


func _c_jumpifplayerran(args: Array[int]) -> bool:
	return _jump_if(_runs(fainted_battler), args[0])


func _runs(battler: int) -> bool: # `TryRunFromBattle`.
	var who: Gen3Battler = mons[battler]
	var foe: Gen3Battler = mons[battler ^ 1]
	var away: bool = false
	potential_item_battler = battler
	if _hold(battler) == HOLD_EFFECT_CAN_ALWAYS_RUN:
		last_item = who.item
		who.protect.flee_type = 1
		away = true
	elif who.ability == ABILITY_RUN_AWAY:
		if house.has("run"):
			run_tries += 1
		away = not house.has("run") or _outruns(who, foe)
		if away:
			last_ability = ABILITY_RUN_AWAY
			who.protect.flee_type = 2
	elif _in_frontier() and _is(Type.TRAINER):
		away = true
	elif _is(Type.GHOST) and not _is(Type.GHOST_UNVEILED):
		away = _side(battler) == PLAYER
	else:
		if not _is_double():
			away = not house.has("run") and who.stats[STAT_SPEED] >= foe.stats[STAT_SPEED] or _outruns(who, foe)
		run_tries += 1
	if away:
		turn_action = battler_count
		battle_outcome = B_OUTCOME_RAN
	return away


func _outruns(who: Gen3Battler, foe: Gen3Battler) -> bool: # The Battle Pyramid's floors make it harder and harder, even for the faster one.
	return who.stats[STAT_SPEED] * int(house.get("run", 128)) / foe.stats[STAT_SPEED] + run_tries * TRIES_WEIGHT & 0xFF > _next() & 0xFF


func _running_impossible(battler: int) -> int: # `IsRunningFromBattleImpossible`.
	var who: Gen3Battler = mons[battler]
	potential_item_battler = battler
	if _hold(battler) == HOLD_EFFECT_CAN_ALWAYS_RUN or _is(Type.LINK) or who.ability == ABILITY_RUN_AWAY:
		return RUNS
	var grounded: bool = who.ability != ABILITY_LEVITATE and not who.has_type(TYPE_FLYING)
	var held_by: int = -1
	for other: int in battler_count:
		if _side(other) != who.side() and (mons[other].ability == ABILITY_SHADOW_TAG or grounded and mons[other].ability == ABILITY_ARENA_TRAP):
			held_by = other
			break
	if held_by < 0 and who.has_type(TYPE_STEEL):
		held_by = _ability_elsewhere(battler, ABILITY_MAGNET_PULL)
	if held_by >= 0:
		script_battler = held_by
		last_ability = mons[held_by].ability
		communication[CHOOSER] = B_MSG_PREVENTS_ESCAPE
		return PREVENTED
	if who.status2 & (STATUS2_ESCAPE_PREVENTION | STATUS2_WRAPPED) != 0 or who.status3 & STATUS3_ROOTED != 0:
		communication[CHOOSER] = B_MSG_CANT_ESCAPE
		return CANNOT_RUN
	if _is(Type.FIRST_BATTLE):
		communication[CHOOSER] = B_MSG_DONT_LEAVE_BIRCH
		return CANNOT_RUN
	return RUNS


func _c_various(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	if engine == &"emerald" and args[1] == ASK_FORFEIT:
		return _asks_forfeit(mons[active])
	var handler: StringName = (VARIOUS[engine] as Dictionary).get(args[1], &"")
	return handler == &"" or call(handler, args[0] if args[1] == REFEREE_SAYS else active) != false


func _asks_forfeit(who: Gen3Battler) -> bool: # `VARIOUS_EMIT_YESNOBOX`, whose yes `STATE_SELECTION_SCRIPT_MAY_RUN` takes for running.
	var yes: int = _ask_yes_no()
	if yes == 1:
		hit_marker |= HITMARKER_RUN
		who.chosen_action = B_ACTION_RUN
		who.state_after_script = CONFIRMED_ACTION
	return yes >= 0


func _aim_back(battler: int) -> void:
	attacker = target
	var timers: SideTimers = sides[1 - _side(attacker)]
	target = timers.follow_me_target if timers.follow_me_timer != 0 and mons[timers.follow_me_target].hp != 0 else battler


func _check_running(battler: int) -> void:
	communication[0] = _running_impossible(battler)


func _aim_again(_battler: int) -> void:
	target = _pick_target(current_move)


func _check_fainted(battler: int) -> void:
	communication[0] = 1 if hit_marker & _faint_marker(battler) != 0 else 0


func _forget_entry(battler: int) -> void:
	mons[battler].special.intimidate = false
	mons[battler].special.trace = false


func _check_choice(_battler: int) -> void:
	if exp_getter != mons[0].party_index and exp_getter != mons[2].party_index:
		return
	active = 0 if exp_getter == mons[0].party_index else 2
	if mons[active].slot_of(mons[active].choice_move) == 4:
		mons[active].choice_move = 0


func _forgive_faint(_battler: int) -> void:
	if not _is_double() and _is(Type.TRAINER) and mons[0].hp != 0 and mons[1].hp != 0:
		hit_marker &= ~HITMARKER_PLAYER_FAINTED


func _count_recalled(_battler: int) -> void:
	communication[CHOOSER] = 0
	for battler: int in range(1, battler_count, 2):
		communication[CHOOSER] |= 1 << (battler >> 1) if mons[battler].hp != 0 else 0


func _recall_foe(battler: int) -> void:
	if battler < battler_count and mons[battler].hp != 0:
		active = battler
		_emit("recall", {"battler": battler, "mon": mon(battler)})


func _recall_left(_battler: int) -> void:
	_recall_foe(1)


func _recall_right(_battler: int) -> void:
	_recall_foe(3)


func _teleport_out(battler: int) -> void:
	battle_outcome = B_OUTCOME_PLAYER_TELEPORTED if _side(battler) == PLAYER else B_OUTCOME_MON_TELEPORTED


func _play_trainer_defeated(_battler: int) -> void:
	_play_music("trainer")


func _play_music(song: String) -> void:
	var songs: Dictionary = MUSIC[&"firered" if engine == &"firered" else &"emerald"]
	_emit("music", {"id": int(songs.get(song, songs["trainer"]))})


func _play_flute(_battler: int) -> void: # `VARIOUS_CHECK_POKEFLUTE`: wakes both parties.
	communication[CHOOSER] = 0
	for battler: Gen3Battler in mons.slice(0, battler_count):
		if battler.ability != ABILITY_SOUNDPROOF:
			battler.status1 &= ~STATUS1_SLEEP
			battler.status2 &= ~STATUS2_NIGHTMARE
	for party: Array in parties:
		for row: Dictionary in party:
			if row.is_empty() or bool(row["egg"]) or int(row["status"]) & STATUS1_SLEEP == 0 or _ability_of(int(row["species"]), int(row["ability_num"])) == ABILITY_SOUNDPROOF:
				continue
			row["status"] = 0
			communication[CHOOSER] = 1
	for battler: int in battler_count:
		_show_status(battler)
