class_name Gen4BattleAi
extends Gen4BattleScript

## The trainer AI (`trainer_ai.c`): scores each move against each target with the cartridge's own
## script, and picks among the best. See [Gen4BattleAiCommands] and [Gen4BattleAiChoice].

const FULL_ROLL: int = 100
const UNCOUNTED: Array[int] = [ ## `sNoDamageCalcMoveEffects`: moves with a drawback never pass for the strongest.
	BATTLE_EFFECT_FAINT_SELF_HALVE_TARGET_DEFENSE, BATTLE_EFFECT_RECOVER_DAMAGE_SLEEP, BATTLE_EFFECT_CHARGE_TURN_HIGH_CRIT,
	BATTLE_EFFECT_CHARGE_TURN_HIGH_CRIT_FLINCH, BATTLE_EFFECT_RECHARGE_AFTER, BATTLE_EFFECT_CHARGE_TURN_DEF_UP, BATTLE_EFFECT_SKIP_CHARGE_TURN_IN_SUN,
	BATTLE_EFFECT_SPIT_UP, BATTLE_EFFECT_HIT_LAST_FAIL_IF_HIT, BATTLE_EFFECT_LOWER_OWN_ATK_AND_DEF, BATTLE_EFFECT_DECREASE_POWER_WITH_LESS_USER_HP,
	BATTLE_EFFECT_HIT_FIRST_IF_TARGET_ATTACKING, BATTLE_EFFECT_RECOIL_HALF,
]
const WORKED_OUT: Array[int] = [ ## `sAltPowerMoveEffects`: moves whose record does not tell their power.
	BATTLE_EFFECT_RANDOM_POWER_BASED_ON_IVS, BATTLE_EFFECT_POWER_BASED_ON_LOW_SPEED, BATTLE_EFFECT_NATURAL_GIFT, BATTLE_EFFECT_JUDGMENT,
	BATTLE_EFFECT_40_DAMAGE_FLAT, BATTLE_EFFECT_LEVEL_DAMAGE_FLAT, BATTLE_EFFECT_RANDOM_DAMAGE_1_TO_150_LEVEL, BATTLE_EFFECT_POWER_BASED_ON_FRIENDSHIP,
	BATTLE_EFFECT_POWER_BASED_ON_LOW_FRIENDSHIP, BATTLE_EFFECT_20_DAMAGE_FLAT, BATTLE_EFFECT_INCREASE_POWER_WITH_WEIGHT,
]

var ai_words := PackedInt32Array() ## The whole script, whose first words say where each `AI_FLAG_*` starts.
var ai_at: int = 0
var ai_stack: Array[int] = []
var ai_attacker: int = 0
var ai_defender: int = 0
var ai_mask: int = 0
var ai_scores: Array[int] = [0, 0, 0, 0]
var ai_rolls: Array[int] = [0, 0, 0, 0]
var ai_move: int = 0
var ai_move_slot: int = 0
var ai_value: int = 0 ## `calcTemp`: what the last command loaded.
var ai_flags: int = 0 ## `AI_STATUS_FLAG_*`.
var ai_targets: Array[int] = [0, 0, 0, 0] ## `selectedTarget`.


func _run_ai_script(_from: int) -> void:
	pass


func _setup_ai() -> void:
	ai_words = (Gen4Tables.of(files, &"trainer_ai") if Gen4Tables.has(data.id, &"trainer_ai") else files.member(&"tr_ai_seq", 0)).to_int32_array()


func _ai_start(battler: int) -> void: ## `TrainerAI_Init`, every move being worth the same at first.
	ai_flags = 0
	ai_value = 0
	ai_stack.clear()
	var barred: int = _invalid_moves(battler, 0, CHECK_INVALID_ALL)
	for slot: int in 4:
		ai_scores[slot] = 0 if barred & 1 << slot != 0 else 100
		ai_rolls[slot] = FULL_ROLL - _next() % 16
	ai_mask = AI_FLAG_ROAMING_POKEMON if battle_type & BATTLE_TYPE_ROAMER != 0 else int(trainers[battler].get("ai_flags", 0))
	if battle_type & BATTLE_TYPE_DOUBLES != 0:
		ai_mask |= AI_FLAG_TAG_STRATEGY


func _ai_pick_move(battler: int) -> int: ## `TrainerAI_Main`: a move slot, or `AI_ENEMY_ESCAPE`. The target goes to [member ai_targets].
	ai_attacker = battler
	ai_defender = _random_opponent(battler)
	_ai_start(battler)
	return _ai_pick_single() if battle_type & BATTLE_TYPE_DOUBLES == 0 else _ai_pick_double()


func _ai_pick_single() -> int:
	_ai_remember_move()
	_ai_score_moves()
	ai_targets[ai_attacker] = ai_defender
	if ai_flags & AI_STATUS_FLAG_ESCAPE != 0:
		return AI_ENEMY_ESCAPE
	var best: Array[int] = _ai_best_slots()
	return best[_next() % best.size()]


func _ai_pick_double() -> int:
	var picks: Array[int] = [-1, -1, -1, -1]
	var most: Array[int] = [-1, -1, -1, -1]
	for battler: int in BATTLERS:
		if battler == ai_attacker or mons[battler].hp == 0:
			continue
		_ai_start(ai_attacker)
		ai_defender = battler
		if _side(battler) != _side(ai_attacker):
			_ai_remember_move()
		_ai_score_moves()
		if ai_flags & AI_STATUS_FLAG_ESCAPE != 0:
			picks[battler] = AI_ENEMY_ESCAPE
			continue
		var best: Array[int] = _ai_best_slots()
		picks[battler] = best[_next() % best.size()]
		most[battler] = ai_scores[best[0]]
		if battler == ai_attacker ^ 2 and most[battler] < 100: # An ally is only aimed at for its own good.
			most[battler] = -1
	return _ai_aim(picks, most)


func _ai_aim(picks: Array[int], most: Array[int]) -> int:
	var top: int = most.max()
	var targets: Array[int] = []
	for battler: int in BATTLERS:
		if most[battler] == top:
			targets.append(battler)
	var target: int = targets[_next() % targets.size()]
	var slot: int = picks[target]
	var move: int = mons[ai_attacker].moves[slot] if slot >= 0 and slot < 4 else 0
	if _move(move).range == RANGE_USER_OR_ALLY and _side(target) == 0 or move == MOVE_CURSE and not _is_ghost_curse(move, ai_attacker):
		target = ai_attacker
	ai_targets[ai_attacker] = target
	return slot


func _ai_best_slots() -> Array[int]:
	var best: Array[int] = [0]
	for slot: int in range(1, 4):
		if mons[ai_attacker].moves[slot] == 0 or ai_scores[slot] < ai_scores[best[0]]:
			continue
		if ai_scores[slot] > ai_scores[best[0]]:
			best.clear()
		best.append(slot)
	return best


func _ai_score_moves() -> void: ## `TrainerAI_EvalMoves` for every strategy the trainer follows.
	var who: Gen4Battler = mons[ai_attacker]
	var mask: int = ai_mask
	var strategy: int = 0
	while mask != 0:
		if mask & 1 != 0:
			for slot: int in 4:
				ai_move_slot = slot
				ai_move = who.moves[slot] if who.pp[slot] != 0 else 0
				if ai_move == 0:
					ai_scores[slot] = 0
				else:
					_run_ai_script(ai_words[strategy])
				if ai_flags & AI_STATUS_FLAG_BREAK != 0:
					break
		mask >>= 1
		strategy += 1


func _ai_remember_move() -> void: ## `TrainerAI_RecordLastMove`.
	var foe: Gen4Battler = mons[ai_defender]
	for slot: int in 4:
		if foe.known_moves[slot] == foe.last_move:
			return
		if foe.known_moves[slot] == 0:
			foe.known_moves[slot] = foe.last_move
			return


func _ai_weighs(move: int) -> bool: ## Whether a move's damage is worth working out.
	return _effect_of(move) in WORKED_OUT or move != 0 and _move(move).power > 1 and _effect_of(move) not in UNCOUNTED


## `TrainerAI_CalcAllDamage`: what each of [param moves] would do to the target, in the hands of [param from].
func _ai_all_damage(from: int, moves: Array, item: int, ivs: Array, ability: int, embargo: bool, varies: bool) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	for slot: int in mini(moves.size(), 4):
		if _ai_weighs(int(moves[slot])):
			out[slot] = _ai_damage(int(moves[slot]), item, ivs, from, ability, embargo, ai_rolls[slot] if varies else FULL_ROLL)
	return out


func _ai_own_damage(battler: int, varies: bool) -> Array[int]:
	var who: Gen4Battler = mons[battler]
	return _ai_all_damage(battler, who.moves, who.item, who.ivs, _ability(battler), who.fx.embargo_turns != 0, varies)


func _ai_damage(move: int, item: int, ivs: Array, from: int, ability: int, embargo: bool, roll: int) -> int: ## `TrainerAI_CalcDamage`.
	var amount: int = _ai_fixed_damage(move, from)
	var shape: Vector2i = Vector2i.ZERO if amount != 0 else _ai_power_and_type(move, item, ivs, from, ability == ABILITY_KLUTZ or embargo)
	if amount == 0:
		amount = _calc_move_damage(move, sides[_side(ai_defender)].mask, field_mask, shape.x, shape.y, from, ai_defender, 1)
	else:
		status_mask |= SYSCTL_IGNORE_TYPE_CHECKS
	var out: Vector2i = _type_chart(move, shape.y, from, ai_defender, amount, 0)
	status_mask &= ~SYSCTL_IGNORE_TYPE_CHECKS
	return 0 if out.y & MOVE_STATUS_IMMUNE != 0 else _divide(out.x * roll, 100)


func _ai_fixed_damage(move: int, from: int) -> int:
	match move:
		MOVE_DRAGON_RAGE: return 40
		MOVE_SONIC_BOOM: return 20
		MOVE_SEISMIC_TOSS, MOVE_NIGHT_SHADE: return mons[from].level
		MOVE_PSYWAVE: return mons[from].level * (_next() % 11 + 5) / 10
	return 0


func _ai_power_and_type(move: int, item: int, ivs: Array, from: int, useless: bool) -> Vector2i: ## Zeros for a move that goes by its record.
	match move:
		MOVE_NATURAL_GIFT:
			if not useless and item != 0 and int(data.item(item).get("natural_gift_power", 0)) != 0:
				return Vector2i(int(data.item(item)["natural_gift_power"]), int(data.item(item)["natural_gift_type"]))
		MOVE_JUDGMENT:
			return Vector2i(0, TYPE_NORMAL if useless else int(PLATES.get(_hold_effect_of(item).x, TYPE_NORMAL)))
		MOVE_HIDDEN_POWER:
			return Vector2i(_hidden_power_power(ivs), _hidden_power_type(ivs))
		MOVE_GYRO_BALL:
			return Vector2i(mini(1 + 25 * mons[ai_defender].speed_value / maxi(1, mons[from].speed_value), 150), TYPE_NORMAL)
		MOVE_RETURN:
			return Vector2i(mons[from].friendship * 10 / 25, TYPE_NORMAL)
		MOVE_FRUSTRATION:
			return Vector2i((255 - mons[from].friendship) * 10 / 25, TYPE_NORMAL)
		MOVE_MAGNITUDE:
			return Vector2i(int(_magnitude_of(_next() % 100)[1]), TYPE_NORMAL)
		MOVE_LOW_KICK, MOVE_GRASS_KNOT:
			return Vector2i(_power_by_weight(mons[ai_defender].weight), TYPE_NORMAL)
	return Vector2i.ZERO


func _ai_effectiveness(battler: int, target: int, move: int) -> int: ## The `MOVE_STATUS_*` of a move of [param battler], damage aside.
	return _type_chart(move, _variable_type(battler, move), battler, target, 0, 0).y
