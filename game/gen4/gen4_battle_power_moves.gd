class_name Gen4BattlePowerMoves
extends Gen4BattleSideMoves

## Script commands that work out damage, power, hits, stat stages and side effects.

const FLAIL_POWERS: Array = [[1, 200], [5, 150], [12, 100], [21, 80], [42, 40], [64, 20]] ## `sHPPixelsToFlailPower`.
const WEIGHT_POWERS: Array = [[100, 20], [250, 40], [500, 60], [1000, 80], [2000, 100]] ## `sWeightToPower`.
const MAGNITUDES: Array = [[5, 10, 4], [15, 30, 5], [35, 50, 6], [65, 70, 7], [85, 90, 8], [95, 110, 9], [100, 150, 10]] ## [below, power, magnitude].
const TRUMP_POWERS: Array[int] = [200, 80, 60, 50, 40] ## `sCurrentPPScaledPower`, by the PP left.
const GAUGE_PIXELS: int = 64
const HIGHEST_STAGE: int = 12
const GUARD_NONE: int = 0
const GUARD_BLOCKED: int = 1
const GUARD_SUBSTITUTE: int = 2
const GUARD_LIMIT: int = 3 ## The stage cannot go further.
const CHATTER_CHANCES: Array[int] = [0, 10, 30]
const TURN_FLAGS: Dictionary[int, StringName] = {
	TURN_FLAG_STRUGGLING: &"struggling", TURN_FLAG_PP_DECREMENTED: &"pp_decremented", TURN_FLAG_PROTECTING: &"protecting",
	TURN_FLAG_HELPING_HAND: &"helping_hand", TURN_FLAG_MAGIC_COAT: &"magic_coat", TURN_FLAG_SNATCHING: &"snatching", TURN_FLAG_ROOSTING: &"roosting",
}


func _full_damage() -> void: ## `BattleScript_CalcMoveDamage`.
	var type: int = TYPE_NORMAL if _ability(attacker) == ABILITY_NORMALIZE else move_type if move_type != 0 else _move(move_cur).type
	damage = _calc_move_damage(move_cur, sides[_side(defender)].mask, field_mask, move_power, type, attacker, defender, critical_mul) * critical_mul
	var fx: Gen4Battler.Effects = _user().fx
	if _item_effect(attacker) == HOLD_EFFECT_HP_DRAIN_ON_ATK:
		damage = damage * (100 + _item_power(attacker)) / 100
	if _item_effect(attacker) == HOLD_EFFECT_BOOST_REPEATED:
		damage = damage * (10 + fx.metronome_turns) / 10
	if fx.me_first:
		if me_first_turn_order == fx.me_first_turn:
			fx.me_first_turn -= 1
		if me_first_turn_order - fx.me_first_turn < 2:
			damage = damage * 15 / 10
		else:
			fx.me_first = false


func _cmd_calc_crit() -> void:
	if battle_type & BATTLE_TYPE_CATCH_TUTORIAL != 0 or battle_status & BATTLE_STATUS_FIRST_BATTLE != 0:
		critical_mul = 1
	else:
		critical_mul = _critical_multiplier(attacker, defender, critical_boosts, sides[_side(defender)].mask)


func _cmd_calc_damage() -> void:
	_full_damage()
	damage = -_damage_variance(damage)


func _cmd_calc_max_damage() -> void:
	_full_damage()
	damage = -damage


func _cmd_apply_type_effectiveness() -> void:
	damage = _apply_type_chart(move_cur, move_type, attacker, defender, damage)


func _cmd_set_multi_hit() -> void:
	var hits: int = _read()
	var checks: int = _read()
	if multi_hit_hits != 0:
		return
	if hits == 0:
		hits = 5
		if _ability(attacker) != ABILITY_SKILL_LINK:
			hits = _next() & 3
			hits = (hits if hits < 2 else _next() & 3) + 2
	multi_hit_counter = hits
	multi_hit_hits = hits
	multi_hit_accuracy = checks


func _cmd_try_ohko_move() -> void:
	status_mask |= SYSCTL_NONSTANDARD_ACC_CHECK
	if _ignorable_ability(attacker, defender, ABILITY_STURDY):
		move_status |= MOVE_STATUS_STURDY
		return
	var gap: int = _user().level - _target().level
	var no_guard: bool = _ability(attacker) == ABILITY_NO_GUARD or _ability(defender) == ABILITY_NO_GUARD
	var locked: bool = _target().effects & MOVE_EFFECT_LOCK_ON != 0
	var sure: bool = gap >= 0 and (no_guard or locked and _target().fx.lock_on_target == attacker)
	var hits: bool = sure or _next() % 100 < (_move(move_cur).accuracy + gap & 0xFFFF) and gap >= 0
	if no_guard or locked:
		move_status |= MOVE_STATUS_BYPASSED_ACCURACY
	if hits:
		damage = -_target().hp
		move_status |= MOVE_STATUS_ONE_HIT_KO
	else:
		move_status |= MOVE_STATUS_MISSED if gap >= 0 else MOVE_STATUS_ONE_HIT_KO_FAILED


func _cmd_calc_flail_power() -> void:
	var who: Gen4Battler = _user()
	var pixels: int = maxi(who.hp * GAUGE_PIXELS / who.max_hp(), int(who.hp > 0))
	for row: Array in FLAIL_POWERS:
		if pixels <= int(row[0]):
			move_power = row[1]
			return


func _cmd_calc_rollout_power() -> void:
	var fx: Gen4Battler.Effects = _user().fx
	_user().self_turn.repeated_count = fx.rollout_count
	if _user().volatile & VOLATILE_CONDITION_MOVE_LOCKED == 0:
		_lock_move(attacker)
		fx.rollout_count = 5
	fx.rollout_count -= 1
	var left: int = fx.rollout_count
	if left == 0:
		_unlock_move(attacker)
	move_power = _move(move_cur).power << maxi(4 - left, 0)
	if _user().volatile & VOLATILE_CONDITION_DEFENSE_CURL != 0:
		move_power *= 2


func _cmd_calc_fury_cutter_power() -> void:
	var fx: Gen4Battler.Effects = _user().fx
	fx.fury_cutter_count = mini(fx.fury_cutter_count + 1, 5)
	move_power = _move(move_cur).power << fx.fury_cutter_count - 1


func _cmd_present() -> void:
	var heals: int = _read()
	var roll: int = _next() & 0xFF
	if roll >= 204:
		hp_calc = _divide(_target().max_hp(), 4)
		_jump(heals)
	else:
		move_power = 40 if roll < 102 else 80 if roll < 178 else 120


func _cmd_calc_magnitude_power() -> void:
	if magnitude == 0:
		var row: Array = _magnitude_of(_next() % 100)
		move_power = row[1]
		magnitude = row[2]
	msg_temp = magnitude


static func _magnitude_of(roll: int) -> Array: ## `[roll below, power, magnitude]`.
	for row: Array in MAGNITUDES:
		if roll < int(row[0]):
			return row
	return MAGNITUDES[-1]


func _cmd_calc_hidden_power_params() -> void:
	move_power = _hidden_power_power(_user().ivs)
	move_type = _hidden_power_type(_user().ivs)


static func _hidden_power_power(ivs: Array) -> int:
	var bits: int = 0
	for stat: int in 6:
		bits |= (int(ivs[stat]) >> 1 & 1) << stat
	return bits * 40 / 63 + 30


func _cmd_calc_revenge_power_mul() -> void:
	var turn: Gen4Battler.Turn = _user().turn
	var hurt: bool = turn.physical_from[defender] != 0 and turn.physical_mask & 1 << defender != 0 or turn.special_from[defender] != 0 and turn.special_mask & 1 << defender != 0
	power_mul = 20 if hurt else 10


func _cmd_calc_hp_falloff_power() -> void:
	if move_power == 0:
		move_power = maxi(_move(move_cur).power * _user().hp / _user().max_hp(), 1)


func _cmd_calc_weight_based_power() -> void:
	move_power = _power_by_weight(_target().weight)


static func _power_by_weight(weight: int) -> int:
	for row: Array in WEIGHT_POWERS:
		if int(row[0]) >= weight:
			return row[1]
	return 120


func _cmd_calc_weather_ball_params() -> void:
	if not _weather_counts():
		return
	move_power = _move(move_cur).power
	if field_mask & FIELD_CONDITION_WEATHER != 0:
		move_power *= 2
		var type: int = _weather_ball_type()
		move_type = type if type != 0 else move_type


func _cmd_calc_gyro_ball_power() -> void:
	move_power = mini(1 + 25 * _target().speed_value / maxi(_user().speed_value, 1), 150)


func _cmd_calc_payback_power() -> void:
	move_power = _move(move_cur).power * (2 if _target().actions[ACTION_PICK_COMMAND] == CONTROL_MOVE_END else 1)


func _cmd_calc_trump_card_power() -> void:
	move_power = TRUMP_POWERS[mini(_user().pp[_user().move_slot], 4)]


func _cmd_calc_wring_out_power() -> void:
	move_power = 1 + 120 * _target().hp / _target().max_hp()


func _cmd_calc_punishment_power() -> void:
	var raises: int = 0
	for stage: int in _target().stages:
		raises += maxi(stage - NEUTRAL, 0)
	move_power = mini(60 + 20 * raises, 200)


func _cmd_beat_up() -> void: ## Each hit goes by the bare Attack of one party member, against the target's bare Defense.
	var party: Array = _party(attacker)
	if multi_hit_hits == 0:
		multi_hit_hits = 2
		multi_hit_accuracy = SYSCTL_MULTI_HIT_MOVE
		beat_up_counter = _next_beater(party, 0)
	var mon: Dictionary = party[beat_up_counter]
	damage = int(Gen4Mon.record(data, int(mon["species"]), int(mon.get("form", 0)))["stats"]["attack"]) * _move(move_cur).power * (int(mon["level"]) * 2 / 5 + 2)
	damage = damage / int(Gen4Mon.record(data, _target().species, _target().form)["stats"]["defense"]) / 50 + 2
	damage *= critical_mul
	if _user().turn.helping_hand:
		damage = damage * 15 / 10
	damage = -_damage_variance(damage)
	_buffer(481, TAG_NICKNAME, [attacker | beat_up_counter << 8])
	beat_up_counter = _next_beater(party, beat_up_counter + 1)
	multi_hit_counter = 2 if beat_up_counter < party.size() else 1


func _next_beater(party: Array, from: int) -> int: ## `BeatUpEligibleMon`.
	for slot: int in range(from, party.size()):
		if slot == _user().party_slot or _is_mon(party[slot]) and int(party[slot]["hp"]) != 0 and int(party[slot]["status"]) == 0:
			return slot
	return party.size()


func _cmd_change_stat_stage() -> void: ## Stops with one of three jumps: nothing changed, it is blocked, or a substitute took it.
	var jumps: Array[int] = [_read(), _read(), _read()]
	status_mask_2 &= ~SYSCTL_FAIL_STAT_STAGE_CHANGE
	var change: Vector2i = _stage_change(side_effect_param)
	var stages: Array[int] = mons[side_effect_mon].stages
	script_temp = BATTLE_ANIMATION_STAT_DROP if change.y < 0 else BATTLE_ANIMATION_STAT_BOOST
	var guard: int = _stage_guard(change)
	if guard == GUARD_LIMIT:
		status_mask_2 |= SYSCTL_FAIL_STAT_STAGE_CHANGE
		if side_effect_type == SIDE_EFFECT_TYPE_INDIRECT or side_effect_type == SIDE_EFFECT_TYPE_ABILITY:
			_jump(jumps[1])
			return
		_buffer(145 if change.y < 0 else 142, TAG_NICKNAME_STAT, [_nickname_tag(side_effect_mon), change.x])
		_jump(jumps[0])
	elif guard == GUARD_SUBSTITUTE and side_effect_type == SIDE_EFFECT_TYPE_DIRECT:
		_jump(jumps[2])
	elif guard != GUARD_NONE:
		_jump(jumps[1 if side_effect_type == SIDE_EFFECT_TYPE_INDIRECT else 0])
	else:
		_say_stage_change(change)
		stages[change.x] = clampi(stages[change.x] + change.y, 0, HIGHEST_STAGE)


func _stage_guard(change: Vector2i) -> int: ## What stands in the way of a change of stage.
	var stage: int = mons[side_effect_mon].stages[change.x]
	if change.y > 0:
		return GUARD_LIMIT if stage == HIGHEST_STAGE else GUARD_NONE
	if side_effect_flags & MOVE_SIDE_EFFECT_CANNOT_PREVENT != 0:
		return GUARD_NONE
	if attacker == side_effect_mon:
		return GUARD_LIMIT if stage == 0 else GUARD_NONE
	if sides[_side(side_effect_mon)].mist_turns != 0:
		_buffer(273, TAG_NICKNAME, [_nickname_tag(side_effect_mon)])
		return GUARD_BLOCKED
	if _ability_keeps_stage(change.x):
		return GUARD_BLOCKED
	if stage == 0:
		return GUARD_LIMIT
	if side_effect_type == SIDE_EFFECT_TYPE_INDIRECT and _ignorable_ability(attacker, side_effect_mon, ABILITY_SHIELD_DUST):
		return GUARD_BLOCKED
	return GUARD_SUBSTITUTE if mons[side_effect_mon].volatile & VOLATILE_CONDITION_SUBSTITUTE != 0 else GUARD_NONE


func _ability_keeps_stage(stat: int) -> bool:
	var all: bool = _ignorable_ability(attacker, side_effect_mon, ABILITY_CLEAR_BODY) or _ignorable_ability(attacker, side_effect_mon, ABILITY_WHITE_SMOKE)
	var one: bool = stat == BATTLE_STAT_ACCURACY and _ignorable_ability(attacker, side_effect_mon, ABILITY_KEEN_EYE) \
			or stat == BATTLE_STAT_ATTACK and _ignorable_ability(attacker, side_effect_mon, ABILITY_HYPER_CUTTER)
	if not all and not one:
		return false
	var name_tag: int = _nickname_tag(side_effect_mon)
	var ability: int = mons[side_effect_mon].ability
	if side_effect_type == SIDE_EFFECT_TYPE_ABILITY:
		_buffer(727, TAG_NICKNAME_ABILITY_NICKNAME_ABILITY, [name_tag, ability, _nickname_tag(attacker), _user().ability])
	elif all:
		_buffer(669, TAG_NICKNAME_ABILITY, [name_tag, ability])
	else:
		_buffer(704, TAG_NICKNAME_ABILITY_STAT, [name_tag, ability, stat])
	return true


func _say_stage_change(change: Vector2i) -> void:
	var name_tag: int = _nickname_tag(side_effect_mon)
	if side_effect_type == SIDE_EFFECT_TYPE_ABILITY and change.y > 0:
		_buffer(622, TAG_NICKNAME_ABILITY_STAT, [name_tag, mons[side_effect_mon].ability, change.x])
	elif side_effect_type == SIDE_EFFECT_TYPE_ABILITY:
		_buffer(662, TAG_NICKNAME_ABILITY_NICKNAME_STAT, [_nickname_tag(attacker), _user().ability, name_tag, change.x])
	elif side_effect_type == SIDE_EFFECT_TYPE_HELD_ITEM and change.y > 0:
		_buffer(756, TAG_NICKNAME_ITEM_STAT, [name_tag, msg_item, change.x])
	else:
		_buffer({1: 750, 2: 753, -1: 762, -2: 765}[change.y], TAG_NICKNAME_STAT, [name_tag, change.x])


## The stat a `MOVE_SUBSCRIPT_PTR_*` names and by how many stages it moves.
static func _stage_change(kind: int) -> Vector2i:
	if kind >= MOVE_SUBSCRIPT_PTR_ATTACK_DOWN_2_STAGES:
		return Vector2i(BATTLE_STAT_ATTACK + kind - MOVE_SUBSCRIPT_PTR_ATTACK_DOWN_2_STAGES, -2)
	if kind >= MOVE_SUBSCRIPT_PTR_ATTACK_UP_2_STAGES:
		return Vector2i(BATTLE_STAT_ATTACK + kind - MOVE_SUBSCRIPT_PTR_ATTACK_UP_2_STAGES, 2)
	if kind >= MOVE_SUBSCRIPT_PTR_ATTACK_DOWN_1_STAGE:
		return Vector2i(BATTLE_STAT_ATTACK + kind - MOVE_SUBSCRIPT_PTR_ATTACK_DOWN_1_STAGE, -1)
	return Vector2i(BATTLE_STAT_ATTACK + kind - MOVE_SUBSCRIPT_PTR_ATTACK_UP_1_STAGE, 1)


func _cmd_reset_all_stat_changes() -> void:
	for who: Gen4Battler in mons.slice(0, battler_count):
		who.stages.fill(NEUTRAL)
		who.volatile &= ~VOLATILE_CONDITION_FOCUS_ENERGY


func _cmd_copy_stat_stages() -> void:
	_user().stages = _target().stages.duplicate()
	_user().volatile |= _target().volatile & VOLATILE_CONDITION_FOCUS_ENERGY


func _cmd_boost_random_stat_by2() -> void:
	var fail: int = _read()
	var room: Array[int] = []
	for stat: int in range(BATTLE_STAT_ATTACK, BATTLE_STAT_MAX):
		if _target().stages[stat] < HIGHEST_STAGE:
			room.append(stat - BATTLE_STAT_ATTACK)
	if room.is_empty():
		_jump(fail)
	else:
		direct_flags = MOVE_SUBSCRIPT_PTR_ATTACK_UP_2_STAGES + room[_next() % room.size()] | MOVE_SIDE_EFFECT_TO_DEFENDER


func _cmd_try_attract() -> void:
	var fail: int = _read()
	var who: Gen4Battler = mons[side_effect_mon]
	var from: int = mons[msg_battler].gender
	if from == who.gender or who.volatile & VOLATILE_CONDITION_ATTRACT != 0 or from == Gen4Mon.GENDERLESS or who.gender == Gen4Mon.GENDERLESS:
		_jump(fail)
	else:
		who.volatile |= 1 << msg_battler + VOLATILE_CONDITION_ATTRACT_SHIFT


func _cmd_try_yawn() -> void:
	var fail: int = _read()
	if _target().effects & MOVE_EFFECT_YAWN != 0:
		_jump(fail)
	else:
		_target().effects |= 2 << MOVE_EFFECT_YAWN_SHIFT


func _cmd_try_substitute() -> void:
	var fail: int = _read()
	var who: Gen4Battler = _user()
	var cost: int = _divide(who.max_hp(), 4)
	if who.hp <= cost:
		_jump(fail)
		return
	hp_calc = -cost
	who.fx.substitute_hp = cost
	who.volatile &= ~VOLATILE_CONDITION_BIND


func _cmd_try_whirlwind() -> void: ## Against a trainer it picks who comes in; a wild Pokémon just leaves.
	var fail: int = _read()
	if battle_type & BATTLE_TYPE_TRAINER == 0:
		_jump_if(not _can_whirlwind(), fail)
		return
	var party: Array = _party(defender)
	var shared: bool = battle_type & BATTLE_TYPE_DOUBLES != 0 and not _has_own_party(defender)
	var out: Array[int] = [_target().party_slot]
	if shared:
		out.append(mons[_partner(defender)].party_slot)
	var fit: Array[int] = []
	for slot: int in party.size():
		if _is_mon(party[slot]) and int(party[slot]["hp"]) != 0:
			fit.append(slot)
	if fit.size() <= out.size() or not _can_whirlwind():
		_jump(fail)
		return
	var picked: int = out[0]
	while picked in out or picked not in fit:
		picked = _next() % party.size()
	_target().switched_slot = picked


func _cmd_try_party_status_refresh() -> void: ## Heal Bell and Aromatherapy.
	var bell: bool = move_cur == MOVE_HEAL_BELL
	calc_temp = 0
	if bell:
		msg_move = move_cur
	if bell and _ability(attacker) == ABILITY_SOUNDPROOF:
		calc_temp |= SOUNDPROOF_SLOT_1 | NO_PARTNER_SLOT_1
	else:
		_cure_all(_user())
	var partner: int = _partner(attacker)
	if battle_type & BATTLE_TYPE_DOUBLES == 0:
		calc_temp |= NO_PARTNER_SLOT_2
	elif switching_mask & 1 << partner == 0:
		if bell and _ignorable_ability(attacker, partner, ABILITY_SOUNDPROOF):
			msg_battler = partner
			calc_temp |= SOUNDPROOF_SLOT_2 | NO_PARTNER_SLOT_2
		else:
			_cure_all(mons[partner])
	for mon: Dictionary in _party(attacker):
		if not bell or int(mon.get("ability", 0)) != ABILITY_SOUNDPROOF or _user().ability == ABILITY_MOLD_BREAKER:
			mon["status"] = 0


func _cure_all(who: Gen4Battler) -> void:
	who.status = 0
	who.volatile &= ~VOLATILE_CONDITION_NIGHTMARE


func _cmd_try_helping_hand() -> void:
	var fail: int = _read()
	var partner: int = _partner(attacker)
	if battle_type & BATTLE_TYPE_DOUBLES == 0 or switching_mask & 1 << partner != 0 or mons[partner].actions[ACTION_PICK_COMMAND] == CONTROL_MOVE_END \
			or mons[partner].hp == 0 or _user().turn.helping_hand or mons[partner].turn.helping_hand:
		_jump(fail)
		return
	msg_battler = partner
	mons[partner].turn.helping_hand = true


func _cmd_try_teleport() -> void:
	_jump_if(_trapped(attacker), _read())


func _cmd_try_feint() -> void:
	_jump_if(not _target().turn.protecting, _read())


func _cmd_check_can_share_status() -> void:
	_jump_if(_target().status != 0 or _target().volatile & VOLATILE_CONDITION_SUBSTITUTE != 0 or _user().status == 0, _read())


func _cmd_if_turn_flag() -> void:
	var turn: Gen4Battler.Turn = mons[_read_who()].turn
	var flag: StringName = TURN_FLAGS[_read()]
	var value: int = _read()
	_jump_if(int(turn.get(flag)) == value, _read())


func _cmd_set_turn_flag() -> void:
	var turn: Gen4Battler.Turn = mons[_read_who()].turn
	var flag: StringName = TURN_FLAGS[_read()]
	turn.set(flag, _read() != 0)


func _cmd_check_effect_activation() -> void:
	var chance: int = _move(move_cur).effect_chance * (2 if _ability(attacker) == ABILITY_SERENE_GRACE else 1)
	_jump_if(_next() % 100 >= chance or mons[side_effect_mon].hp == 0, _read())


func _cmd_check_chatter_activation() -> void: ## A recorded cry confuses more often the louder it is; `setup.chatter` holds 0 to 2.
	var fail: int = _read()
	if _user().species != SPECIES_CHATOT or _target().hp == 0 or _user().volatile & VOLATILE_CONDITION_TRANSFORM != 0:
		_jump(fail)
	else:
		var loudness: int = int(setup.get("chatter", 0)) if Gen4BattleSetup.says_own(setup, attacker) else 0
		_jump_if(_next() % 100 > CHATTER_CHANCES[clampi(loudness, 0, 2)], fail)


func _cmd_check_hold_on_with1_hp() -> void:
	var battler: int = _read_who()
	var who: Gen4Battler = mons[battler]
	var held: int = _item_effect(battler)
	var endures: bool = held == HOLD_EFFECT_MAYBE_ENDURE and _next() % 100 < _item_power(battler) or held == HOLD_EFFECT_ENDURE and who.hp == who.max_hp()
	if endures and who.hp + hp_calc <= 0:
		hp_calc = 1 - who.hp
		move_status |= MOVE_STATUS_ENDURED_ITEM
