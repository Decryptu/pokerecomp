class_name Gen4BattleCopyMoves
extends Gen4BattleStage

## Script commands of the moves that call, copy, bind or answer other moves.

const NO_SLEEP_TALK: Array[int] = [MOVE_FOCUS_PUNCH, MOVE_UPROAR, MOVE_CHATTER]
const NO_SKETCH: Array[int] = [MOVE_NONE, MOVE_STRUGGLE, MOVE_SKETCH, MOVE_CHATTER]
const PROTECTIONS: Array[int] = [MOVE_PROTECT, MOVE_DETECT, MOVE_ENDURE]
const PROTECT_ODDS: Array[int] = [0xFFFF, 0x7FFF, 0x3FFF, 0x1FFF]
const COPIED_PP: int = 5
const CHART_TRIES: int = 1000
const TERRAIN_MOVES: Array[int] = [ ## `sTerrainMove`, by `TERRAIN_*`.
	MOVE_EARTHQUAKE, MOVE_EARTHQUAKE, MOVE_SEED_BOMB, MOVE_SEED_BOMB, MOVE_ROCK_SLIDE, MOVE_ROCK_SLIDE, MOVE_BLIZZARD, MOVE_HYDRO_PUMP, MOVE_ICE_BEAM,
	MOVE_TRI_ATTACK, MOVE_MUD_BOMB, MOVE_AIR_SLASH, MOVE_TRI_ATTACK,
]


func _slot_of(who: Gen4Battler, move: int) -> int: ## `Battler_SlotForMove`: 4 when it does not know it.
	var slot: int = who.moves.find(move)
	return slot if slot >= 0 else 4


func _chosen_move(battler: int) -> int: ## What it is about to use: an Encore comes first.
	var who: Gen4Battler = mons[battler]
	return who.fx.encored_move if who.fx.encored_move != 0 and who.fx.encored_move == who.moves[who.fx.encored_slot] else _selected_move(battler)


## Goes to the script of a move called by another; without a target the action is over.
func _run_called_move(move: int) -> void:
	if defender == BATTLER_NONE:
		command_next = CONTROL_UPDATE_MOVE_BUFFERS
		_load_script(&"sub_seq", SUB_NO_TARGET)
	else:
		_load_script(&"waza_seq", move)


func _cmd_go_to_move_script() -> void:
	var aimed: bool = _read() != 0
	status_mask &= ~(SYSCTL_SKIP_ATTACK_MESSAGE | SYSCTL_PLAYED_MOVE_ANIMATION)
	move_cur = msg_move
	if not aimed:
		defender = _defender_of(attacker, msg_move, true, RANGE_SINGLE_TARGET)
		_check_redirection_abilities(attacker, msg_move)
		_user().actions[ACTION_CHOOSE_TARGET] = defender
	_run_called_move(move_cur)


func _cmd_set_mirror_move() -> void:
	var move: int = _user().copied_move
	var from: Array[int] = _user().copied_from
	if move == 0 and battle_type & BATTLE_TYPE_DOUBLES != 0 and from != [0, 0, 0, 0]:
		while move == 0:
			move = from[_next() & 3]
	if move == 0 or not _can_be_encored(move):
		_user().self_turn.skip_pressure = true
		return
	status_mask &= ~(SYSCTL_SKIP_ATTACK_MESSAGE | SYSCTL_PLAYED_MOVE_ANIMATION)
	move_cur = move
	defender = _defender_of(attacker, move, true, RANGE_SINGLE_TARGET)
	if defender != BATTLER_NONE:
		_user().actions[ACTION_CHOOSE_TARGET] = defender
	_run_called_move(move)


func _cmd_lock_move_choice() -> void:
	_lock_move(_read_who())


func _cmd_unlock_move_choice() -> void:
	_unlock_move(_read_who())


func _cmd_try_mimic() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _user()
	var move: int = _target().last_move
	var slot: int = _slot_of(who, MOVE_MIMIC)
	if move == 0 or not _can_be_mimicked(move) or who.volatile & VOLATILE_CONDITION_TRANSFORM != 0 or _target().volatile & VOLATILE_CONDITION_SUBSTITUTE != 0 \
			or move in who.moves or slot == 4:
		_jump(fail)
		return
	msg_move = move
	who.moves[slot] = move
	who.pp[slot] = mini(_move(move).pp, COPIED_PP)
	who.fx.mimicked_slots |= 1 << slot
	if move == MOVE_LAST_RESORT:
		who.fx.last_resort_count = 0


func _cmd_metronome() -> void:
	while true:
		var move: int = _next() % NUM_VALID_MOVES + 1
		if move not in _user().moves and _can_be_metronomed(attacker, move):
			msg_move = move
			return


func _cmd_try_disable() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _target()
	var slot: int = _slot_of(who, who.last_move)
	if who.fx.disabled_move != 0 or slot == 4 or who.pp[slot] == 0 or who.last_move == 0:
		_jump(fail)
		return
	msg_move = who.last_move
	who.fx.disabled_move = msg_move
	who.fx.disabled_turns = _next() % 4 + 3


func _cmd_try_encore() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _target()
	var slot: int = _slot_of(who, who.last_move) if _can_be_encored(who.last_move) else 4
	if who.fx.encored_move != 0 or slot == 4 or who.pp[slot] == 0 or who.last_move == 0:
		move_status |= MOVE_STATUS_FAILED
		_jump(fail)
		return
	msg_move = who.last_move
	who.fx.encored_move = msg_move
	who.fx.encored_slot = slot
	who.fx.encored_turns = _next() % 5 + 3


func _cmd_try_spite() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _target()
	var slot: int = _slot_of(who, who.last_move) if who.last_move != 0 else 4
	if slot == 4 or who.pp[slot] == 0:
		_jump(fail)
		return
	msg_move = who.last_move
	msg_temp = mini(who.pp[slot], 4)
	who.pp[slot] -= msg_temp
	_copy_to_party(defender)


func _cmd_counter() -> void:
	var turn: Gen4Battler.Turn = _user().turn
	_strike_back(turn.physical_attacker, turn.physical_from[turn.physical_attacker] * 2)


func _cmd_mirror_coat() -> void:
	var turn: Gen4Battler.Turn = _user().turn
	_strike_back(turn.special_attacker, turn.special_from[turn.special_attacker] * 2)


func _strike_back(at: int, amount: int) -> void:
	if not _can_strike_back(at, amount):
		_user().self_turn.skip_pressure = true
		move_status |= MOVE_STATUS_FAILED
		return
	_aim_back(at, amount)


func _can_strike_back(at: int, amount: int) -> bool:
	return amount != 0 and _side(at) != _side(attacker) and mons[at].hp != 0


func _aim_back(at: int, amount: int) -> void: ## At whoever hurt the user, or at whoever asks for it with Follow Me.
	damage = amount
	var side: Gen4Battler.Side = sides[_side(at)]
	defender = side.follow_me_user if side.follow_me and mons[side.follow_me_user].hp != 0 else at
	if _target().hp == 0:
		defender = _random_opponent(attacker)
		if _target().hp == 0:
			command_next = CONTROL_UPDATE_MOVE_BUFFERS
			_load_script(&"sub_seq", SUB_NO_TARGET)
	_dec_pp_for_pressure(attacker, defender)


func _cmd_try_metal_burst() -> void:
	var fail: int = _read()
	var turn: Gen4Battler.Turn = _user().turn
	if _can_strike_back(turn.last_attacker, turn.last_damage):
		_aim_back(turn.last_attacker, turn.last_damage * 15 / 10)
	else:
		_jump(fail)


func _conversion_type(move: int) -> int:
	var type: int = _move(move).type
	if type != TYPE_MYSTERY:
		return type
	return TYPE_GHOST if _has_type(attacker, TYPE_GHOST) else TYPE_NORMAL


func _become_type(type: int) -> void:
	_user().types = [type, type]
	msg_temp = type


func _cmd_try_conversion() -> void:
	var fail: int = _read()
	var known: Array[int] = _user().moves.slice(0, _count_moves(attacker))
	var fits: Callable = func(move: int) -> bool: return move != MOVE_CONVERSION and not _has_type(attacker, _conversion_type(move))
	if _ability(attacker) == ABILITY_MULTITYPE or not known.any(fits):
		_jump(fail)
		return
	var move: int = MOVE_CONVERSION
	while not fits.call(move):
		move = known[_next() % known.size()]
	_become_type(_conversion_type(move))


func _cmd_try_conversion2() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _user()
	var hit: bool = who.conversion2_move != 0 and who.conversion2_battler != BATTLER_NONE
	if _ability(attacker) == ABILITY_MULTITYPE or not hit \
			or _is_multi_turn(who.conversion2_move) and mons[who.conversion2_battler].volatile & VOLATILE_CONDITION_MOVE_LOCKED != 0:
		_jump(fail)
		return
	var rows: int = chart.size() / 3
	for turn: int in CHART_TRIES:
		if _resists(who.conversion2_type, _next() % rows):
			return
	for row: int in rows:
		if _resists(who.conversion2_type, row):
			return
	_jump(fail)


func _resists(type: int, row: int) -> bool: ## Takes the type of a chart row that resists [param type] and is new.
	if chart[row * 3] != type or chart[row * 3 + 2] > NOT_VERY or _has_type(attacker, chart[row * 3 + 1]):
		return false
	_become_type(chart[row * 3 + 1])
	return true


func _cmd_try_sketch() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _user()
	var move: int = _target().sketched_move
	var slot: int = _slot_of(who, MOVE_SKETCH)
	if who.volatile & VOLATILE_CONDITION_TRANSFORM != 0 or move in NO_SKETCH or move in who.moves or slot == 4:
		_jump(fail)
		return
	who.moves[slot] = move
	who.pp[slot] = _move(move).pp
	_copy_to_party(attacker)
	msg_move = move
	if move == MOVE_LAST_RESORT:
		who.fx.last_resort_count = 0


func _cmd_try_sleep_talk() -> void:
	var fail: int = _read()
	var barred: int = 0
	for slot: int in 4:
		var move: int = _user().moves[slot]
		if move in INVOKERS or move in NO_SLEEP_TALK or _is_multi_turn(move):
			barred |= 1 << slot
	barred = _invalid_moves(attacker, barred, ~CHECK_INVALID_NO_PP)
	if barred == STRUGGLING_ALL:
		_jump(fail)
		return
	var slot: int = _next() & 3
	while barred & 1 << slot != 0:
		slot = _next() & 3
	msg_move = _user().moves[slot]


func _cmd_try_assist() -> void:
	var fail: int = _read()
	var party: Array = _party(attacker)
	var pool: Array[int] = []
	for slot: int in party.size():
		if slot == _user().party_slot or not _is_mon(party[slot]):
			continue
		for move: int in party[slot]["moves"]:
			if move not in INVOKERS and _can_be_metronomed(attacker, move):
				pool.append(move)
	if pool.is_empty():
		_jump(fail)
	else:
		msg_move = pool[_next() % pool.size()]


func _cmd_try_copycat() -> void:
	var fail: int = _read()
	if move_prev == 0 or move_prev in INVOKERS or not _can_be_metronomed(attacker, move_prev):
		_jump(fail)
	else:
		msg_move = move_prev


func _cmd_get_terrain_move() -> void:
	msg_move = TERRAIN_MOVES[mini(terrain, TERRAIN_SPECIAL)]


func _cmd_try_me_first() -> void:
	var fail: int = _read()
	var move: int = _chosen_move(defender)
	if _target().actions[ACTION_PICK_COMMAND] == CONTROL_MOVE_END or _target().turn.struggling or not _me_first_can_copy(move) or _move(move).power == 0:
		_jump(fail)
		return
	_user().fx.me_first = true
	_user().fx.me_first_turn = me_first_turn_order
	msg_move = move


func _cmd_try_sucker_punch() -> void:
	var fail: int = _read()
	var move: int = _chosen_move(defender)
	_jump_if(_target().actions[ACTION_PICK_COMMAND] == CONTROL_MOVE_END or _move(move).power == 0 and not _target().turn.struggling, fail)


func _cmd_try_last_resort() -> void:
	var fail: int = _read()
	var known: int = _count_moves(attacker)
	_jump_if(_user().fx.last_resort_count < known - 1 or known < 2, fail)


func _cmd_transform() -> void:
	var who: Gen4Battler = _user()
	var model: Gen4Battler = _target()
	who.volatile |= VOLATILE_CONDITION_TRANSFORM
	who.fx.disabled_move = 0
	who.fx.disabled_turns = 0
	who.fx.transformed_personality = model.personality
	who.fx.transformed_gender = model.gender
	who.fx.mimicked_slots = 0
	who.fx.last_resort_count = 0
	who.become(model)
	who.fx.truant = total_turns & 1
	who.fx.slow_start_turn = total_turns + 1
	for slot: int in 4:
		who.pp[slot] = mini(_move(who.moves[slot]).pp, COPIED_PP)


func _cmd_try_protection() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _user()
	if who.move_protect not in PROTECTIONS:
		who.fx.protect_turns = 0
	if PROTECT_ODDS[who.fx.protect_turns] < _next() or wait_counter == 1:
		who.fx.protect_turns = 0
		_jump(fail)
		return
	if _effect_of(move_cur) == BATTLE_EFFECT_PROTECT:
		who.turn.protecting = true
		_buffer(282, TAG_NICKNAME, [_nickname_tag(attacker)])
	elif _effect_of(move_cur) == BATTLE_EFFECT_SURVIVE_WITH_1_HP:
		who.turn.enduring = true
		_buffer(442, TAG_NICKNAME, [_nickname_tag(attacker)])
	who.fx.protect_turns = mini(who.fx.protect_turns + 1, PROTECT_ODDS.size() - 1)


func _cmd_try_set_magic_coat() -> void:
	var fail: int = _read()
	if wait_counter == 1:
		_jump(fail)
	else:
		_user().turn.magic_coat = true


func _cmd_try_snatch() -> void:
	var fail: int = _read()
	if wait_counter == 1:
		_jump(fail)
	else:
		_user().turn.snatching = true


func _cmd_magic_coat() -> void: ## The target sends the move back.
	var from: int = attacker
	var side: Gen4Battler.Side = sides[_side(attacker)]
	magic_coat_mon = attacker
	attacker = defender
	if side.follow_me and mons[side.follow_me_user].hp != 0:
		defender = side.follow_me_user
	elif _move(move_cur).range in [RANGE_ADJACENT_OPPONENTS, RANGE_ALL_ADJACENT]:
		defender = from
	else:
		var target: int = _defender_of(attacker, move_cur, true, RANGE_SINGLE_TARGET)
		var drawn: bool = target != BATTLER_NONE and (mons[target].self_turn.lightning_rod or mons[target].self_turn.storm_drain)
		defender = target if drawn else from
	status_mask_2 |= SYSCTL_MAGIC_COAT_REFLECTED


func _cmd_try_imprison() -> void: ## Both foes are marked even when it fails.
	var fail: int = _read()
	var who: Gen4Battler = _user()
	var shares: bool = false
	for foe: Gen4Battler in mons:
		if _side(foe.index) == _side(attacker) or foe.index >= battler_count:
			continue
		foe.effects |= MOVE_EFFECT_IMPRISONED
		shares = shares or who.moves.any(func(move: int) -> bool: return move != 0 and move in foe.moves)
	if who.effects & MOVE_EFFECT_IMPRISON != 0 or not shares:
		_jump(fail)
	else:
		who.effects |= MOVE_EFFECT_IMPRISON


func _cmd_try_grudge() -> void:
	var fail: int = _read()
	if mons[fainted_mon].effects & MOVE_EFFECT_GRUDGE == 0 or _side(attacker) == _side(fainted_mon) or _user().hp == 0 or move_temp == MOVE_STRUGGLE:
		_jump(fail)
		return
	var slot: int = _user().move_slot
	_user().pp[slot] = 0
	msg_move = _user().moves[slot]
	_copy_to_party(attacker)


func _cmd_try_pursuit() -> void: ## Someone with Pursuit chosen strikes [member switched_mon] before it leaves.
	var fail: int = _read()
	for battler: int in battler_count:
		var who: Gen4Battler = mons[battler]
		if who.actions[ACTION_PICK_COMMAND] == CONTROL_MOVE_END or who.hp == 0 or who.status & (MON_CONDITION_SLEEP | MON_CONDITION_FREEZE) != 0 \
				or _is_truant(battler) or _side(battler) == _side(switched_mon):
			continue
		var move: int = _chosen_move(battler)
		var slot: int = _slot_of(who, move) if move != 0 else 4
		if slot == 4 or _effect_of(move) != BATTLE_EFFECT_HIT_BEFORE_SWITCH or who.pp[slot] == 0:
			continue
		who.pp[slot] -= 1
		if _ability(switched_mon) == ABILITY_PRESSURE and who.pp[slot] != 0:
			who.pp[slot] -= 1
		_setup_loop()
		attacker = battler
		defender = switched_mon
		power_mul = 20
		move_cur = move
		who.last_move = move
		who.actions[ACTION_PICK_COMMAND] = CONTROL_MOVE_END
		_copy_to_party(battler)
		if _item_effect(attacker) in CHOICE_ITEMS:
			who.fx.choice_move = move
		return
	_jump(fail)


func _cmd_set_random_target() -> void:
	defender = _random_opponent(_read_who())
