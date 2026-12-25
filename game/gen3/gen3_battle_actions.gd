class_name Gen3BattleActions
extends Gen3BattleSelection # Turns: the order battlers act in, `sTurnActionsFuncsTable`, and what runs between turns.

const HANDLERS: Dictionary = { # By `B_ACTION_*`; FireRed throws bait where the others throw a Pokéblock and a rock where they go near.
	B_ACTION_USE_MOVE: &"_act_move", B_ACTION_USE_ITEM: &"_act_item", B_ACTION_SWITCH: &"_act_switch", B_ACTION_RUN: &"_act_run", B_ACTION_SAFARI_WATCH_CAREFULLY: &"_act_watch",
	B_ACTION_SAFARI_BALL: &"_act_safari_ball", B_ACTION_SAFARI_POKEBLOCK: &"_act_block", B_ACTION_SAFARI_GO_NEAR: &"_act_near", B_ACTION_SAFARI_RUN: &"_act_safari_run",
	B_ACTION_WALLY_THROW: &"_act_tutor_throw", B_ACTION_EXEC_SCRIPT: &"_run_script", B_ACTION_TRY_FINISH: &"_act_try_finish", B_ACTION_FINISHED: &"_act_finished",
	B_ACTION_NOTHING_FAINTED: &"_act_nothing",
}
const FIRERED_HANDLERS: Dictionary = {B_ACTION_SAFARI_BAIT: &"_act_bait", B_ACTION_SAFARI_GO_NEAR: &"_act_rock"}
const ACTION_MARKERS: int = (HITMARKER_DESTINYBOND | HITMARKER_IGNORE_SUBSTITUTE | HITMARKER_ATTACKSTRING_PRINTED | HITMARKER_NO_PPDEDUCT | HITMARKER_STATUS_ABILITY_EFFECT | HITMARKER_IGNORE_ON_AIR
	| HITMARKER_IGNORE_UNDERGROUND | HITMARKER_IGNORE_UNDERWATER | HITMARKER_PASSIVE_HP_UPDATE | HITMARKER_OBEYS | HITMARKER_WAKE_UP_CLEAR | HITMARKER_SYNCHRONIZE_EFFECT | HITMARKER_CHARGING | HITMARKER_NEVER_SET)
const SAFARI_LIMIT: int = 20 # The most either Safari factor reaches.
const SAFARI_TURNS: int = 6
const TURN_LIMIT: int = 0xFF


func _clean_turn(partly: bool) -> void: # `TurnValuesCleanUp`.
	for who: Gen3Battler in mons.slice(0, battler_count):
		if partly:
			who.protect.protected = false
			who.protect.endured = false
		else:
			who.protect = Gen3Battler.Protect.new()
			who.disable.first_turn = maxi(0, who.disable.first_turn - 1)
			if who.disable.recharge_timer != 0:
				who.disable.recharge_timer -= 1
				if who.disable.recharge_timer == 0:
					who.status2 &= ~STATUS2_RECHARGE
		if who.disable.substitute_hp == 0:
			who.status2 &= ~STATUS2_SUBSTITUTE
	for side: SideTimers in sides:
		side.follow_me_timer = 0


func _clear_specials() -> void: # `SpecialStatusesClear`.
	for who: Gen3Battler in mons:
		who.special = Gen3Battler.Special.new()


func _reset_trackers() -> void:
	turn_effects_state = 0
	turn_effects_battler = 0
	wish_perish_state = 0
	wish_perish_battler = 0
	turn_counters_state = 0
	move_result = 0


func _await_actions() -> void:
	for who: Gen3Battler in mons:
		who.chosen_action = Gen3Battler.NO_ACTION
		who.chosen_move = 0
		who.switch_into = PARTY_SIZE
		who.action_state = BEFORE
	chosen_block = {}
	absent_at_start = absent
	random_turn = _next()
	main = &"_choose_actions"


func _before_first_turn() -> void: # `TryDoEventsBeforeFirstTurn`: goes on from its counters after each script.
	if switch_in_abilities == 0:
		for battler: int in battler_count:
			turn_order[battler] = battler
		_sort_by_speed(true)
	if not overworld_weather_done and _field_weather_starts(0):
		overworld_weather_done = true
		return
	while switch_in_abilities < battler_count:
		switch_in_abilities += 1
		if _ability_switches_in(turn_order[switch_in_abilities - 1]):
			return
	if _intimidates(false) or _traces():
		return
	while switch_in_items < battler_count:
		switch_in_items += 1
		if _item_switches_in(turn_order[switch_in_items - 1]):
			return
	_clean_turn(false)
	_clear_specials()
	for battler: int in [1, 3]:
		_reset_sent(battler)
	communication.fill(0)
	for who: Gen3Battler in mons.slice(0, battler_count):
		who.status2 &= ~STATUS2_FLINCHED
	_reset_trackers()
	moveend_state = 0
	faint_state = 0
	_await_actions()
	if arena != null:
		_execute(_script("ArenaTurnBeginning"))


func _reset_sent(battler: int) -> void: # `ResetSentPokesToOpponentValue`.
	var out: int = 0
	for own: int in _knows_battlers(PLAYER):
		out |= 1 << mons[own].party_index
	sent_in[battler >> 1] = out


func _order_actions() -> void: # `SetActionsAndBattlersTurnOrder`.
	var order: Array[int] = []
	var all: Array = range(battler_count)
	var runner: int = -1
	if not _is(Type.SAFARI):
		if mons[0].chosen_action == B_ACTION_RUN:
			runner = 0
		if engine == &"emerald" and battler_count > 2 and mons[2].chosen_action == B_ACTION_RUN:
			runner = 2
	if _is(Type.SAFARI):
		order.assign(all)
	elif runner >= 0:
		order.assign([runner] + all.filter(func(battler: int) -> bool: return battler != runner))
	else:
		var early: Array = all.filter(func(battler: int) -> bool: return _acts_early(battler))
		order.assign(early + all.filter(func(battler: int) -> bool: return not _acts_early(battler)))
	for at: int in battler_count:
		turn_order[at] = order[at]
		action_order[at] = mons[order[at]].chosen_action
	if not _is(Type.SAFARI) and runner < 0:
		for first: int in battler_count - 1:
			for second: int in range(first + 1, battler_count):
				if not _acts_early(turn_order[first]) and not _acts_early(turn_order[second]) and _strikes_first(turn_order[first], turn_order[second], false) != 0:
					_swap_order(first, second)
	main = &"_start_turn"
	focus_punch_battler = 0


func _acts_early(battler: int) -> bool:
	return mons[battler].chosen_action in [B_ACTION_USE_ITEM, B_ACTION_SWITCH]


func _start_turn() -> void: # `CheckFocusPunch_ClearVarsBeforeTurnStarts`.
	while hit_marker & HITMARKER_RUN == 0 and focus_punch_battler < battler_count:
		attacker = focus_punch_battler
		active = attacker
		focus_punch_battler += 1
		var who: Gen3Battler = mons[attacker]
		if who.chosen_move == MOVE_FOCUS_PUNCH and who.status1 & STATUS1_SLEEP == 0 and who.disable.truant == 0 and not who.protect.no_valid_moves:
			_execute(_script("FocusPunchSetUp"))
			return
	_clear_rage()
	turn_action = 0
	action = action_order[0]
	dynamic_power = 0
	dynamic_type = 0
	main = &"_run_turn"
	communication[EFFECT_BYTE] = 0
	communication[CONFIRMED] = 0
	multihit_effect = 0
	script_stack.clear()


func _run_turn() -> void: # `RunTurnActionsFunctions`.
	if battle_outcome != 0:
		action = B_ACTION_FINISHED
	var before: int = turn_action
	var handler: StringName = FIRERED_HANDLERS.get(action, HANDLERS[action]) if engine == &"firered" else HANDLERS[action]
	call(handler)
	if turn_action >= battler_count:
		hit_marker &= ~HITMARKER_PASSIVE_HP_UPDATE
		main = &"_continue_battle" if battle_outcome & 0x7F == 0 else &"_end_battle"
	elif turn_action != before:
		hit_marker &= ~(HITMARKER_NO_ATTACKSTRING | HITMARKER_UNABLE_TO_USE_MOVE)


func _continue_battle() -> void: # `HandleEndTurn_ContinueBattle`.
	main = &"_pass_turn"
	communication.fill(0)
	for who: Gen3Battler in mons.slice(0, battler_count):
		who.status2 &= ~STATUS2_FLINCHED
		if who.status1 & STATUS1_SLEEP != 0 and who.status2 & STATUS2_MULTIPLETURNS != 0:
			_cancel_multi_turn(who.index)
	_reset_trackers()


func _pass_turn() -> void: # `BattleTurnPassed`.
	_clean_turn(true)
	if battle_outcome == 0 and (_field_ends_turn() or _battlers_end_turn()):
		return
	if _fainted_actions():
		return
	faint_state = 0
	if _delayed_effects():
		return
	_clean_turn(false)
	hit_marker &= ~(HITMARKER_NO_ATTACKSTRING | HITMARKER_UNABLE_TO_USE_MOVE | HITMARKER_PLAYER_FAINTED | HITMARKER_PASSIVE_HP_UPDATE)
	anim_turn = 0
	anim_targets_hit = 0
	moveend_state = 0
	move_damage = 0
	move_result = 0
	for at: int in 5:
		communication[at] = 0
	if battle_outcome != 0:
		action = B_ACTION_FINISHED
		main = &"_run_turn"
		return
	if arena != null and turns < TURN_LIMIT:
		arena.turn += 1
	turns = mini(turns + 1, TURN_LIMIT)
	_await_actions()
	if _is(Type.PALACE):
		_execute(_script("PalacePrintFlavorText"))
	elif arena != null and arena.turn == 0:
		_execute(_script("ArenaTurnBeginning"))


func _begin_action() -> void:
	attacker = turn_order[turn_action]
	action = B_ACTION_EXEC_SCRIPT


func _act_move() -> void: # `HandleAction_UseMove`.
	_begin_action()
	if absent_at_start & _bit(attacker) != 0:
		action = B_ACTION_FINISHED
		return
	crit_multiplier = 1
	damage_multiplier = 1
	canceler_state = 0
	move_result = 0
	multihit_counter = 0
	communication[MISS] = 0
	_settle_move(mons[attacker])
	if mons[attacker].hp != 0 or engine != &"emerald":
		last_used_moves[_side(attacker)] = current_move
	_settle_target(mons[attacker].move_target)
	script_at = _effect_script(current_move)
	if mons[attacker].protect.incapable:
		_fails_to_act(mons[attacker])
	if arena != null:
		arena.count_try(attacker, _assets.bytes("mind_ratings").decode_s8(Gen3BattleAnimAssets.shown_as(data, current_move)))


func _settle_move(who: Gen3Battler) -> void:
	var slot: int = who.chosen_slot
	var move: int = who.moves[slot]
	var chosen: bool = move == who.chosen_move
	if who.protect.no_valid_moves:
		who.protect.no_valid_moves = false
		move = MOVE_STRUGGLE
		hit_marker |= HITMARKER_NO_PPDEDUCT
		chosen = false
	elif who.status2 & (STATUS2_MULTIPLETURNS | STATUS2_RECHARGE) != 0:
		move = who.locked_move
		chosen = true
	elif who.disable.encored_move != 0:
		slot = who.disable.encored_slot
		move = who.moves[slot]
		if move != who.disable.encored_move:
			who.disable.encored_move = 0
			who.disable.encored_slot = 0
			who.disable.encore_timer = 0
		chosen = false
	move_slot = slot
	chosen_slot = slot
	current_move = move
	chosen_move = move
	if not chosen:
		who.move_target = _pick_target(move)


func _settle_target(aimed: int) -> void:
	var foes: SideTimers = sides[_side(attacker) ^ 1]
	var row: Dictionary = _move(current_move)
	if foes.follow_me_timer != 0 and int(row["target"]) == MOVE_TARGET_SELECTED and _side(attacker) != _side(foes.follow_me_target) and mons[foes.follow_me_target].hp != 0:
		target = foes.follow_me_target
		return
	if _is_double() and foes.follow_me_timer == 0 and (int(row["power"]) != 0 or int(row["target"]) != MOVE_TARGET_USER) and int(row["type"]) == TYPE_ELECTRIC and mons[aimed].ability != ABILITY_LIGHTNING_ROD:
		var rod: int = _lightning_rod(aimed)
		if rod >= 0:
			_record_ability(rod, ABILITY_LIGHTNING_ROD)
			mons[rod].special.lightning_rod = true
			target = rod
			return
	if _is_double() and int(_move(chosen_move)["target"]) & MOVE_TARGET_RANDOM != 0:
		target = _side(attacker) ^ 1 ^ (0 if _next() & 1 != 0 else 2)
	else:
		target = aimed
	_avoid_absent()


func _avoid_absent() -> void:
	if not _gone(target):
		return
	if _side(attacker) == _side(target):
		target = attacker ^ 1
		if not _gone(target):
			return
	target ^= 2


func _lightning_rod(aimed: int) -> int: # The rod across the field that acts earliest, or -1.
	for battler: int in turn_order.slice(0, battler_count):
		if _side(battler) != _side(attacker) and battler != aimed and mons[battler].ability == ABILITY_LIGHTNING_ROD:
			return battler
	return -1


func _act_switch() -> void:
	_begin_action()
	_buff_nick(text_buffer_1, attacker, mons[attacker].party_index)
	script_battler = attacker
	script_at = _script("ActionSwitch")


func _forget_streaks(who: Gen3Battler) -> void: # `ClearFuryCutterDestinyBondGrudge`; Ruby forgets Fury Cutter alone.
	who.disable.fury_cutter = 0
	if engine != &"ruby":
		who.status2 &= ~STATUS2_DESTINY_BOND
		who.status3 &= ~STATUS3_GRUDGE


func _act_item() -> void:
	_begin_action()
	target = attacker
	var who: Gen3Battler = mons[attacker]
	_forget_streaks(who)
	last_item = who.chosen_item
	if last_item <= LAST_BALL:
		script_at = _script_table("ball_throw", last_item)
	elif last_item in ESCAPE_ITEMS:
		script_at = _script_table("running_by_item", 0)
	elif last_item == ITEM_POKE_FLUTE and engine == &"firered":
		script_at = _script_table("running_by_item", 1)
	elif who.side() == PLAYER:
		script_at = _script_table("using_item", 0)
	else:
		_name_trainer_item(who)
		script_at = _script_table("using_item", who.ai_item_type)


func _name_trainer_item(who: Gen3Battler) -> void: # What a trainer's item is said to do.
	script_battler = attacker
	var flags: int = who.ai_item_flags
	var first: int = 0
	while flags != 0 and flags >> first & 1 == 0:
		first += 1
	match who.ai_item_type:
		AI_ITEM_CURE_CONDITION:
			communication[CHOOSER] = first
			if flags & 1 != 0 and flags & 0x3E != 0:
				communication[CHOOSER] = AI_HEAL_SLEEP
		AI_ITEM_X_STAT:
			communication[CHOOSER] = B_MSG_STAT_ROSE_ITEM
			if flags & 0x80 != 0:
				communication[CHOOSER] = B_MSG_USED_DIRE_HIT
			else:
				_buff_stat(text_buffer_1, STAT_ATK + first)
				_buff_string(text_buffer_2, STRINGID_STATROSE)
				anim_arg_1 = STAT_ANIM_PLUS1 + STAT_ATK + first
				anim_arg_2 = 0
		AI_ITEM_GUARD_SPEC:
			communication[CHOOSER] = 2 if _is_double() else B_MSG_SET_MIST


func _act_run() -> void:
	attacker = turn_order[turn_action]
	var who: Gen3Battler = mons[attacker]
	if who.side() == PLAYER:
		if _runs(attacker):
			return
		_forget_streaks(who)
		communication[CHOOSER] = B_MSG_CANT_ESCAPE_2
	elif who.status2 & (STATUS2_WRAPPED | STATUS2_ESCAPE_PREVENTION) != 0:
		communication[CHOOSER] = B_MSG_ATTACKER_CANT_ESCAPE
	else:
		turn_action = battler_count
		battle_outcome = B_OUTCOME_MON_FLED
		return
	script_at = _script("PrintFailedToRunString")
	action = B_ACTION_EXEC_SCRIPT


func _act_watch() -> void:
	_begin_action()
	if engine == &"firered":
		communication[CHOOSER] = B_MSG_MON_WATCHING
		if safari_rocks != 0:
			safari_rocks -= 1
			if safari_rocks == 0:
				safari_catch = _safari_catch_rate()
			else:
				communication[CHOOSER] = B_MSG_MON_ANGRY
		elif safari_bait != 0:
			safari_bait -= 1
			if safari_bait != 0:
				communication[CHOOSER] = B_MSG_MON_EATING
	script_at = _script_table("safari", 0)


func _safari_catch_rate() -> int:
	return int(_species_info(int(parties[OPPONENT][0]["species"])).get("catch_rate", 0)) * 100 / 1275


func _act_safari_ball() -> void:
	_begin_action()
	safari_balls -= 1
	last_item = ITEM_SAFARI_BALL
	script_at = _script_table("ball_throw", ITEM_SAFARI_BALL)


func _act_block() -> void: # `HandleAction_ThrowPokeblock`, after `PokeblockAction_UseInBattle` has asked its nature.
	_begin_action()
	var flavors: Array = chosen_block.get("flavors", [])
	var gain: int = 0
	for flavor: int in mini(flavors.size(), FLAVOR_STATS.size()):
		gain += int(flavors[flavor]) * Gen3Mon.nature_effect(int(parties[OPPONENT][0]["personality"]) % 25, FLAVOR_STATS[flavor])
	_buff_words(text_buffer_1, String(chosen_block.get("name", "")))
	communication[CHOOSER] = 0 if gain == 0 else (1 if gain > 0 else 2)
	safari_blocks = mini(safari_blocks + 1, 3)
	if safari_escape > 1:
		var less: int = _table("block_escape", safari_blocks * 3 + communication[CHOOSER])
		safari_escape = 1 if safari_escape < less else safari_escape - less
	script_at = _script_table("safari", 2)


func _act_near() -> void:
	_begin_action()
	safari_catch = mini(safari_catch + _table("near_catch", safari_near), SAFARI_LIMIT)
	safari_escape = mini(safari_escape + _table("near_escape", safari_near), SAFARI_LIMIT)
	communication[CHOOSER] = B_MSG_CREPT_CLOSER if safari_near < 3 else B_MSG_CANT_GET_CLOSER
	safari_near = mini(safari_near + 1, 3)
	script_at = _script_table("safari", 1)


func _act_bait() -> void:
	_begin_action()
	safari_bait = mini(safari_bait + _next() % 5 + 2, SAFARI_TURNS)
	safari_rocks = 0
	safari_catch >>= 1
	if safari_catch <= 2:
		safari_catch = 3
	script_at = _script_table("safari", 2)


func _act_rock() -> void:
	_begin_action()
	safari_rocks = mini(safari_rocks + _next() % 5 + 2, SAFARI_TURNS)
	safari_bait = 0
	safari_catch = mini(safari_catch << 1, SAFARI_LIMIT)
	script_at = _script_table("safari", 1)


func _act_safari_run() -> void:
	attacker = turn_order[turn_action]
	_emit("sound", {"id": SE_FLEE})
	turn_action = battler_count
	battle_outcome = B_OUTCOME_RAN


func _act_tutor_throw() -> void: # `HandleAction_WallyBallThrow`.
	_begin_action()
	_buff_nick(text_buffer_1, attacker, mons[attacker].party_index)
	script_at = _script_table("safari", 3)
	action_order[1] = B_ACTION_FINISHED


func _act_try_finish() -> void:
	if not _fainted_actions():
		faint_state = 0
		action = B_ACTION_FINISHED


func _next_action() -> void:
	turn_action += 1
	action = action_order[turn_action] if turn_action < BATTLERS else B_ACTION_FINISHED
	hit_marker &= ~ACTION_MARKERS


func _act_nothing() -> void:
	_next_action()


func _act_finished() -> void: # `HandleAction_ActionFinished`.
	var who: Gen3Battler = mons[turn_order[turn_action]] if turn_action < BATTLERS else null
	if who != null and engine == &"emerald":
		who.switch_into = PARTY_SIZE
	_next_action()
	_clear_specials()
	current_move = 0
	move_damage = 0
	move_result = 0
	anim_turn = 0
	anim_targets_hit = 0
	mons[attacker].last_landed_move = 0
	mons[attacker].last_hit_type = 0
	dynamic_type = 0
	dynamic_power = 0
	moveend_state = 0
	communication[EFFECT_BYTE] = 0
	communication[CONFIRMED] = 0
	multihit_effect = 0
	script_stack.clear()
