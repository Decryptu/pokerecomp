class_name Gen4BattleTypes
extends Gen4BattleLib

## The type chart, moves whose type depends on their user, and which script a move's side effect is.

const IMMUNE: int = 0 ## `TYPE_MULTI_*`.
const NOT_VERY: int = 5
const SUPER: int = 20
const BASE_MATCHUP: int = 40 ## `TYPE_MULTI_BASE_DAMAGE`.
const CHART_END: int = 0xFF
const CHART_FORESIGHT: int = 0xFE
const STRONG_AND_WEAK: int = MOVE_STATUS_SUPER_EFFECTIVE | MOVE_STATUS_NOT_VERY_EFFECTIVE
const UNGUARDED: Array[int] = [BATTLE_EFFECT_BIDE, BATTLE_EFFECT_CHARGE_TURN_HIGH_CRIT, BATTLE_EFFECT_CHARGE_TURN_HIGH_CRIT_FLINCH, BATTLE_EFFECT_CHARGE_TURN_DEF_UP,
	BATTLE_EFFECT_SKIP_CHARGE_TURN_IN_SUN, BATTLE_EFFECT_FLY, BATTLE_EFFECT_DIVE, BATTLE_EFFECT_DIG, BATTLE_EFFECT_BOUNCE, BATTLE_EFFECT_FLINCH_BURN_HIT] ## Fire Fang is among them by mistake, and always goes through Wonder Guard.
const REDIRECTED: Array[int] = [RANGE_SINGLE_TARGET, RANGE_RANDOM_OPPONENT]

var chart := PackedInt32Array() ## Rows of attacking type, defending type and tenths.
var side_effect_scripts := PackedInt32Array() ## `sSideEffectSubscripts`.


func _setup_tables() -> void:
	chart = data.gen4_type_chart()
	side_effect_scripts = files.member(&"table/side_effect_scripts").to_int32_array()


func _type_chart(move: int, in_type: int, from: int, to: int, amount: int, status: int) -> Vector2i: ## `BattleSystem_ApplyTypeChart`: the damage, and the `MOVE_STATUS_*` it now has.
	if move == MOVE_STRUGGLE:
		return Vector2i(amount, status)
	var ability: int = _ability(from)
	var type: int = TYPE_NORMAL if ability == ABILITY_NORMALIZE else (in_type if in_type != 0 else _move(move).type)
	var power: int = _move(move).power
	var unchecked: bool = status_mask & SYSCTL_IGNORE_TYPE_CHECKS != 0
	if not unchecked and _has_type(from, type):
		amount = amount * 2 if ability == ABILITY_ADAPTABILITY else amount * 15 / 10
	var grounded: bool = _item_effect(to) == HOLD_EFFECT_SPEED_DOWN_GROUNDED
	if _ignorable_ability(from, to, ABILITY_LEVITATE) and type == TYPE_GROUND and not grounded:
		status |= MOVE_STATUS_LEVITATED
	elif mons[to].fx.magnet_rise_turns != 0 and mons[to].effects & MOVE_EFFECT_INGRAIN == 0 and type == TYPE_GROUND and not grounded:
		status |= MOVE_STATUS_MAGNET_RISE
	else:
		var out: Vector2i = _walk_chart(type, from, to, amount, power, status)
		amount = out.x
		status = out.y
	if _ignorable_ability(from, to, ABILITY_WONDER_GUARD) and power != 0 and _wonder_guarded(move, status):
		return Vector2i(amount, status | MOVE_STATUS_WONDER_GUARD)
	if unchecked or status_mask & SYSCTL_IGNORE_IMMUNITIES != 0:
		return Vector2i(amount, status & ~STRONG_AND_WEAK)
	return Vector2i(_temper(from, to, amount, status) if power != 0 else amount, status)


func _temper(from: int, to: int, amount: int, status: int) -> int: ## What changes a hit that is, or is not, very effective.
	if status & MOVE_STATUS_SUPER_EFFECTIVE != 0:
		if _ignorable_ability(from, to, ABILITY_FILTER) or _ignorable_ability(from, to, ABILITY_SOLID_ROCK):
			amount = _divide(amount * 3, 4)
		if _item_effect(from) == HOLD_EFFECT_POWER_UP_SE:
			amount = amount * (100 + _item_power(from)) / 100
	if status & MOVE_STATUS_NOT_VERY_EFFECTIVE != 0 and _ability(from) == ABILITY_TINTED_LENS:
		amount *= 2
	return amount


func _wonder_guarded(move: int, status: int) -> bool:
	return _on_damaging_turn(move) and (status & MOVE_STATUS_SUPER_EFFECTIVE == 0 or status & STRONG_AND_WEAK == STRONG_AND_WEAK)


func _apply_type_chart(move: int, in_type: int, from: int, to: int, amount: int) -> int:
	var out: Vector2i = _type_chart(move, in_type, from, to, amount, move_status)
	move_status = out.y
	return out.x


func _walk_chart(type: int, from: int, to: int, amount: int, power: int, status: int) -> Vector2i:
	var first: int = _type_of(to, 0)
	var second: int = _type_of(to, 1)
	var scaled: bool = status_mask & (SYSCTL_IGNORE_TYPE_CHECKS | SYSCTL_IGNORE_IMMUNITIES) == 0
	for at: int in range(0, chart.size() - 2, 3):
		if chart[at] == CHART_END:
			break
		if chart[at] == CHART_FORESIGHT and (mons[to].volatile & VOLATILE_CONDITION_FORESIGHT != 0 or _ability(from) == ABILITY_SCRAPPY):
			break
		if chart[at] != type or chart[at + 1] != first and chart[at + 1] != second or not _matchup_counts(to, chart[at + 1], chart[at + 2]):
			continue
		if scaled and amount != 0:
			amount = _divide(amount * chart[at + 2], 10)
		status = _status_for(chart[at + 2], status, power != 0)
	return Vector2i(amount, status)


func _matchup_counts(to: int, against: int, tenths: int) -> bool: ## `BasicTypeMulApplies`.
	if against == TYPE_FLYING:
		if mons[to].turn.roosting:
			return false
		if tenths == IMMUNE and (_item_effect(to) == HOLD_EFFECT_SPEED_DOWN_GROUNDED or mons[to].effects & MOVE_EFFECT_INGRAIN != 0 \
				or field_mask & FIELD_CONDITION_GRAVITY != 0):
			return false
	return not (against == TYPE_DARK and tenths == IMMUNE and mons[to].effects & MOVE_EFFECT_MIRACLE_EYE != 0)


static func _status_for(tenths: int, status: int, update: bool) -> int:
	if tenths == IMMUNE:
		return (status | MOVE_STATUS_INEFFECTIVE) & ~STRONG_AND_WEAK
	if not update:
		return status
	var gained: int = MOVE_STATUS_SUPER_EFFECTIVE if tenths == SUPER else MOVE_STATUS_NOT_VERY_EFFECTIVE
	var undone: int = STRONG_AND_WEAK & ~gained
	return status & ~undone if status & undone != 0 else status | gained


func _on_damaging_turn(move: int) -> bool:
	return _effect_of(move) not in UNGUARDED or status_mask & SYSCTL_LAST_OF_MULTI_TURN != 0


## `BattleSystem_CalcEffectiveness`: the chart against a Pokémon that need not be on the field. Returns `MOVE_STATUS_*`.
func _effectiveness(move: int, in_type: int, from_ability: int, to_ability: int, to_item: int, first: int, second: int) -> int:
	if move == MOVE_STRUGGLE:
		return 0
	var status: int = 0
	var type: int = TYPE_NORMAL if from_ability == ABILITY_NORMALIZE else (in_type if in_type != 0 else _move(move).type)
	var grounded: bool = to_item == HOLD_EFFECT_SPEED_DOWN_GROUNDED or field_mask & FIELD_CONDITION_GRAVITY != 0
	if from_ability != ABILITY_MOLD_BREAKER and to_ability == ABILITY_LEVITATE and type == TYPE_GROUND and not grounded:
		status |= MOVE_STATUS_INEFFECTIVE
	else:
		status = _walk_status(type, from_ability == ABILITY_SCRAPPY, grounded, first, second)
	if from_ability != ABILITY_MOLD_BREAKER and to_ability == ABILITY_WONDER_GUARD and _wonder_guarded(move, status):
		status |= MOVE_STATUS_INEFFECTIVE
	return status


func _walk_status(type: int, scrappy: bool, grounded: bool, first: int, second: int) -> int:
	var status: int = 0
	for at: int in range(0, chart.size() - 2, 3):
		if chart[at] == CHART_END or chart[at] == CHART_FORESIGHT and scrappy:
			break
		if chart[at] == type and (chart[at + 1] == first or chart[at + 1] == second) \
				and not (grounded and chart[at + 1] == TYPE_FLYING and chart[at + 2] == IMMUNE):
			status = _status_for(chart[at + 2], status, true)
	return status


func _matchup(type: int, first: int, second: int) -> int: ## `BattleSystem_TypeMatchupMultiplier`: 40 is neutral.
	var out: int = BASE_MATCHUP
	for at: int in range(0, chart.size() - 2, 3):
		if chart[at] == type and (chart[at + 1] == first or chart[at + 1] == second):
			out = out * chart[at + 2] / 10
	return out


func _variable_type(battler: int, move: int) -> int: ## `CalcMoveType`: 0 for a move that goes by its own record.
	match move:
		MOVE_NATURAL_GIFT:
			return int(data.item(_usable_item(battler)).get("natural_gift_type", 0)) if _usable_item(battler) != 0 else 0
		MOVE_JUDGMENT:
			return PLATES.get(_item_effect(battler), TYPE_NORMAL)
		MOVE_HIDDEN_POWER:
			return _hidden_power_type(mons[battler].ivs)
		MOVE_WEATHER_BALL:
			return _weather_ball_type()
	return TYPE_NORMAL


static func _hidden_power_type(ivs: Array) -> int:
	var bits: int = 0
	for stat: int in 6:
		bits |= (int(ivs[stat]) & 1) << stat
	var type: int = bits * 15 / 63 + 1
	return type + 1 if type >= TYPE_MYSTERY else type


func _weather_ball_type() -> int:
	if not _weather_counts():
		return TYPE_NORMAL
	if field_mask & FIELD_CONDITION_HAILING != 0:
		return TYPE_ICE
	if field_mask & FIELD_CONDITION_SUNNY != 0:
		return TYPE_FIRE
	if field_mask & FIELD_CONDITION_SANDSTORM != 0:
		return TYPE_ROCK
	return TYPE_WATER if field_mask & FIELD_CONDITION_RAINING != 0 else TYPE_NORMAL


func _current_move_type() -> int:
	if _ability(attacker) == ABILITY_NORMALIZE:
		return TYPE_NORMAL
	return move_type if move_type != 0 else _move(move_cur).type


func _check_redirection_abilities(from: int, move: int) -> void: ## `BattleSystem_CheckRedirectionAbilities`: Lightning Rod and Storm Drain.
	if defender == BATTLER_NONE or _ability(from) == ABILITY_NORMALIZE or _ability(from) == ABILITY_MOLD_BREAKER or _followed(from) != BATTLER_NONE:
		return
	var type: int = _variable_type(from, move)
	if type == TYPE_NORMAL:
		type = _move(move).type
	if type != TYPE_ELECTRIC and type != TYPE_WATER or _move(move).range not in REDIRECTED or status_mask & SYSCTL_FIRST_OF_MULTI_TURN != 0:
		return
	var ability: int = ABILITY_LIGHTNING_ROD if type == TYPE_ELECTRIC else ABILITY_STORM_DRAIN
	for battler: int in speed_order.slice(0, battler_count):
		if battler != from and mons[battler].hp != 0 and _ability(battler) == ability:
			if battler != defender:
				mons[battler].self_turn.set(&"lightning_rod" if type == TYPE_ELECTRIC else &"storm_drain", true)
				defender = battler
			return


func _trigger_redirection_abilities() -> bool:
	var drawn: Gen4Battler.SelfTurn = _target().self_turn
	if defender == BATTLER_NONE or move_status & MOVE_STATUS_NO_EFFECTS != 0 or not (drawn.lightning_rod or drawn.storm_drain):
		return false
	drawn.lightning_rod = false
	drawn.storm_drain = false
	_interject(SUB_LIGHTNING_ROD_REDIRECTED)
	return true


func _side_effect(kind: int, flags: int) -> int: ## `MapSideEffectToSubscript`.
	side_effect_type = kind
	side_effect_param = flags & MOVE_SIDE_EFFECT_SUBSCRIPT_POINTER
	side_effect_flags = flags & MOVE_SIDE_EFFECT_FLAGS
	if flags & MOVE_SIDE_EFFECT_TO_ATTACKER != 0:
		side_effect_mon = attacker
	elif flags & MOVE_SIDE_EFFECT_TO_DEFENDER != 0:
		side_effect_mon = defender
	elif flags & (MOVE_SIDE_EFFECT_ON_HIT | MOVE_SIDE_EFFECT_CHECK_HP) != 0:
		side_effect_mon = 0
	return side_effect_scripts[side_effect_param]


func _primary_effect_script() -> int: ## `BattleSystem_TriggerPrimaryEffect`; 0 for none.
	var flags: int = direct_flags
	if flags == 0:
		return 0
	var script: int = _side_effect(SIDE_EFFECT_TYPE_DIRECT, flags)
	direct_flags = 0
	var works: bool = move_status & MOVE_STATUS_NO_EFFECTS == 0
	if flags & MOVE_SIDE_EFFECT_ON_HIT == 0:
		works = mons[side_effect_mon & 3].hp != 0 and (works \
				or flags & MOVE_SIDE_EFFECT_BREAK_SCREENS != 0 and move_status & MOVE_STATUS_DID_NOT_AFFECT != 0 \
				or flags & MOVE_SIDE_EFFECT_CHECK_HP != 0 and move_status & MOVE_STATUS_GENERAL_MISS != 0)
	return script if works else 0


func _effect_happens() -> bool:
	var chance: int = _move(move_cur).effect_chance
	return _next() % 100 < (chance * 2 if _ability(attacker) == ABILITY_SERENE_GRACE else chance)


func _secondary_effect_script() -> int: ## `BattleSystem_TriggerSecondaryEffect`.
	var flags: int = indirect_flags
	if flags == 0:
		return _ability_effect_script() if ability_flags != 0 else 0
	var sure: int = MOVE_SIDE_EFFECT_ON_HIT | MOVE_SIDE_EFFECT_CHECK_SUBSTITUTE | MOVE_SIDE_EFFECT_CHECK_HP_AND_SUBSTITUTE | MOVE_SIDE_EFFECT_CHECK_HP
	var happens: bool = flags & sure != 0 or _effect_happens()
	if flags & sure == 0 and flags & MOVE_SIDE_EFFECT_PROBABILISTIC != 0: # The script tells whether it worked by a flag.
		status_mask |= SYSCTL_APPLY_SECONDARY_EFFECT if happens else 0
	elif not happens:
		return 0
	var script: int = _side_effect(SIDE_EFFECT_TYPE_INDIRECT, flags)
	indirect_flags = 0
	return script if _side_effect_lands(flags, sure) else 0


func _ability_effect_script() -> int:
	var script: int = _side_effect(SIDE_EFFECT_TYPE_ABILITY, ability_flags)
	ability_flags = 0
	return script if mons[side_effect_mon & 3].hp != 0 else 0


func _side_effect_lands(flags: int, sure: int) -> bool:
	var on: Gen4Battler = mons[side_effect_mon & 3]
	var clear: bool = move_status & MOVE_STATUS_NO_EFFECTS == 0
	if flags & MOVE_SIDE_EFFECT_ON_HIT != 0:
		return clear
	if flags & MOVE_SIDE_EFFECT_CHECK_SUBSTITUTE != 0:
		return clear and not _substitute_hit(on.index)
	if flags & MOVE_SIDE_EFFECT_CHECK_HP_AND_SUBSTITUTE != 0 or flags & (sure | MOVE_SIDE_EFFECT_PROBABILISTIC) == 0:
		return on.hp != 0 and clear and not _substitute_hit(on.index)
	if flags & MOVE_SIDE_EFFECT_CHECK_HP != 0:
		return on.hp != 0
	if on.hp == 0:
		status_mask &= ~SYSCTL_APPLY_SECONDARY_EFFECT
	return true


func _substitute_hit(battler: int) -> bool:
	return mons[battler].self_turn.flags & SELF_TURN_FLAG_SUBSTITUTE_HIT != 0
