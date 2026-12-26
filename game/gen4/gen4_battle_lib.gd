class_name Gen4BattleLib
extends Gen4BattleState

## The questions of `battle_lib.c`: who is faster, who is hit, what a battler may do, and the
## bookkeeping when a Pokémon enters, leaves or a turn starts.

const SPEED_HALVING: Array[int] = [HOLD_EFFECT_EVS_UP_SPEED_DOWN, HOLD_EFFECT_SPEED_DOWN_GROUNDED, HOLD_EFFECT_LVLUP_HP_EV_UP, HOLD_EFFECT_LVLUP_ATK_EV_UP,
	HOLD_EFFECT_LVLUP_DEF_EV_UP, HOLD_EFFECT_LVLUP_SPEED_EV_UP, HOLD_EFFECT_LVLUP_SPATK_EV_UP, HOLD_EFFECT_LVLUP_SPDEF_EV_UP]
const OWN_EFFECTS: StringName = &"own_effects" ## The scripts of `be_seq` that mods have not written.
const FASTER: int = 0 ## `COMPARE_SPEED_*`.
const SLOWER: int = 1
const TIE: int = 2
const CHOICE_ITEMS: Array[int] = [HOLD_EFFECT_CHOICE_ATK, HOLD_EFFECT_CHOICE_SPEED, HOLD_EFFECT_CHOICE_SPATK]
const MULTI_TURN: Array[int] = [BATTLE_EFFECT_BIDE, BATTLE_EFFECT_CHARGE_TURN_HIGH_CRIT, BATTLE_EFFECT_CHARGE_TURN_HIGH_CRIT_FLINCH, BATTLE_EFFECT_CHARGE_TURN_DEF_UP,
	BATTLE_EFFECT_SKIP_CHARGE_TURN_IN_SUN, BATTLE_EFFECT_FLY, BATTLE_EFFECT_DIVE, BATTLE_EFFECT_DIG, BATTLE_EFFECT_BOUNCE, BATTLE_EFFECT_SHADOW_FORCE]
const INVOKERS: Array[int] = [0, MOVE_SLEEP_TALK, MOVE_COPYCAT, MOVE_ASSIST, MOVE_ME_FIRST, MOVE_MIRROR_MOVE, MOVE_METRONOME]
const GROUNDED_MOVES: Array[int] = [MOVE_FLY, MOVE_BOUNCE, MOVE_JUMP_KICK, MOVE_HI_JUMP_KICK, MOVE_SPLASH, MOVE_MAGNET_RISE]
const HEALING_MOVES: Array[int] = [MOVE_RECOVER, MOVE_SOFTBOILED, MOVE_REST, MOVE_MILK_DRINK, MOVE_MORNING_SUN, MOVE_SYNTHESIS, MOVE_MOONLIGHT, MOVE_SWALLOW,
	MOVE_HEAL_ORDER, MOVE_SLACK_OFF, MOVE_ROOST, MOVE_LUNAR_DANCE, MOVE_HEALING_WISH, MOVE_WISH]
const PLATES: Dictionary = {
	HOLD_EFFECT_ARCEUS_FIRE: TYPE_FIRE, HOLD_EFFECT_ARCEUS_WATER: TYPE_WATER, HOLD_EFFECT_ARCEUS_ELECTRIC: TYPE_ELECTRIC, HOLD_EFFECT_ARCEUS_GRASS: TYPE_GRASS,
	HOLD_EFFECT_ARCEUS_ICE: TYPE_ICE, HOLD_EFFECT_ARCEUS_FIGHTING: TYPE_FIGHTING, HOLD_EFFECT_ARCEUS_POISON: TYPE_POISON, HOLD_EFFECT_ARCEUS_GROUND: TYPE_GROUND,
	HOLD_EFFECT_ARCEUS_FLYING: TYPE_FLYING, HOLD_EFFECT_ARCEUS_PSYCHIC: TYPE_PSYCHIC, HOLD_EFFECT_ARCEUS_BUG: TYPE_BUG, HOLD_EFFECT_ARCEUS_ROCK: TYPE_ROCK,
	HOLD_EFFECT_ARCEUS_GHOST: TYPE_GHOST, HOLD_EFFECT_ARCEUS_DRAGON: TYPE_DRAGON, HOLD_EFFECT_ARCEUS_DARK: TYPE_DARK, HOLD_EFFECT_ARCEUS_STEEL: TYPE_STEEL,
}
const FIRST_MAIL: int = 137 ## `ITEM_GRASS_MAIL`.
const LAST_MAIL: int = 148

var _scripts: Dictionary = {}
var script_words := PackedInt32Array()
var script_archive: StringName = &""
var script_file: int = 0
var script_at: int = 0
var script_stack: Array = []


func _load_script(archive: StringName, file: int) -> void:
	script_archive = archive
	script_file = file
	script_at = 0
	var name := "%s/%d" % [archive, file]
	if not _scripts.has(name):
		_scripts[name] = _words_of(archive, file)
	script_words = _scripts[name]


func _words_of(archive: StringName, file: int) -> PackedInt32Array: ## A mod's script where it has one, and its moves go to their effect.
	var written: PackedInt32Array = Gen4MoveScripts.words(archive, file)
	if not written.is_empty():
		return written
	if archive == &"waza_seq" and file >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		file = Gen4MoveScripts.PLAIN
	return files.member(&"be_seq" if archive == OWN_EFFECTS else archive, file).to_int32_array()


func _call_script(archive: StringName, file: int) -> void:
	script_stack.append([script_archive, script_file, script_at])
	_load_script(archive, file)


func _pop_script() -> bool: ## True where nothing is left to go back to.
	if script_stack.is_empty():
		return true
	var back: Array = script_stack.pop_back()
	_load_script(back[0], back[1])
	script_at = back[2]
	return false


func _start_sub(script: int, next: int) -> void: ## `LOAD_SUBSEQ`, then goes on with [param next].
	_load_script(&"sub_seq", script)
	command = CONTROL_EXEC_SCRIPT
	command_next = next


func _interject(script: int) -> void: ## The same, coming back to the step the engine is on.
	_start_sub(script, command)


func _buffer(id: int, tags: int, params: Array = []) -> void: ## `msgBuffer`.
	msg_buffer = {"id": id, "tags": tags, "params": params}


func _nickname_tag(battler: int) -> int:
	return battler | mons[battler & 3].party_slot << 8


func _ability(battler: int) -> int: ## `Battler_Ability`.
	var who: Gen4Battler = mons[battler & 3]
	if who.effects & MOVE_EFFECT_ABILITY_SUPPRESSED != 0 and who.ability != ABILITY_MULTITYPE:
		return ABILITY_NONE
	if who.ability == ABILITY_LEVITATE and (field_mask & FIELD_CONDITION_GRAVITY != 0 or who.effects & MOVE_EFFECT_INGRAIN != 0):
		return ABILITY_NONE
	return who.ability


func _ignorable_ability(from: int, to: int, ability: int) -> bool: ## `Battler_IgnorableAbility`: Mold Breaker sees through it.
	if _ability(to) != ability:
		return false
	if _ability(from) != ABILITY_MOLD_BREAKER:
		return true
	if not mons[from].self_turn.mold_breaker:
		mons[from].self_turn.mold_breaker = true
		status_mask |= SYSCTL_APPLY_MOLD_BREAKER
	return false


func _count_ability(mode: int, battler: int, ability: int) -> int: ## `BattleSystem_CountAbility`.
	var count: int = 0
	var own: int = _side(battler)
	for other: int in battler_count:
		if _ability(other) != ability:
			continue
		var alive: bool = mons[other].hp != 0
		var same: bool = _side(other) == own
		match mode:
			COUNT_ALL_BATTLERS_OUR_SIDE: count += int(same)
			COUNT_ALIVE_BATTLERS_OUR_SIDE: count += int(same and alive)
			COUNT_ALL_BATTLERS_THEIR_SIDE: count += int(not same)
			COUNT_ALIVE_BATTLERS_THEIR_SIDE: count += int(not same and alive)
			COUNT_ALIVE_BATTLERS_THEIR_SIDE_FLAG: count |= int(not same and alive) << other
			COUNT_ALL_BATTLERS: count += 1
			COUNT_ALL_BATTLERS_EXCEPT_ME: count += int(other != battler)
			COUNT_ALL_BATTLERS_EXCEPT_ME_RETURN_BATTLER:
				if other != battler:
					return other + 1
			COUNT_ALIVE_BATTLERS: count += int(alive)
			COUNT_ALIVE_BATTLERS_EXCEPT_ME: count += int(alive and other != battler)
	return count


func _weather_counts() -> bool: ## `NO_CLOUD_NINE`.
	for battler: int in battler_count:
		if mons[battler].hp != 0 and _ability(battler) in [ABILITY_CLOUD_NINE, ABILITY_AIR_LOCK]:
			return false
	return true


func _count_alive(same_side: bool, battler: int) -> int: ## `BattleSystem_CountAliveBattlers`: everyone but [param battler], or its side with it.
	var count: int = 0
	for other: int in battler_count:
		if mons[other].hp != 0 and (_side(other) == _side(battler) if same_side else other != battler):
			count += 1
	return count


func _item_effect(battler: int) -> int: ## `Battler_HeldItemEffect`.
	return _hold_effect_of(_usable_item(battler)).x


func _item_power(battler: int) -> int:
	return _hold_effect_of(_usable_item(battler)).y


func _usable_item(battler: int) -> int: ## `Battler_HeldItem`: nothing under Klutz or Embargo.
	var who: Gen4Battler = mons[battler & 3]
	if who.item == 0 or _ability(battler) == ABILITY_KLUTZ or who.fx.embargo_turns != 0:
		return 0
	return who.item


func _staged(value: int, stage: int) -> int:
	var by: Array = STAT_STAGES[stage]
	return value * int(by[0]) / int(by[1])


func _speed_for_order(battler: int, only_speed: bool) -> Vector3i: ## Its speed, whether it jumps the queue, and whether it drags behind.
	var who: Gen4Battler = mons[battler]
	var ability: int = _ability(battler)
	var held: int = _item_effect(battler)
	var power: int = _item_power(battler)
	var stage: int = who.stages[BATTLE_STAT_SPEED]
	if ability == ABILITY_SIMPLE:
		stage = clampi(NEUTRAL + (stage - NEUTRAL) * 2, 0, 12)
	var speed: int = _staged(who.stats[3], stage)
	if (ability == ABILITY_SWIFT_SWIM and field_mask & FIELD_CONDITION_RAINING != 0 \
			or ability == ABILITY_CHLOROPHYLL and field_mask & FIELD_CONDITION_SUNNY != 0) and _weather_counts():
		speed *= 2
	speed = _speed_with_item(who, held, speed)
	if ability == ABILITY_QUICK_FEET and who.status & MON_CONDITION_ANY != 0:
		speed = speed * 15 / 10
	elif who.status & MON_CONDITION_PARALYSIS != 0:
		speed /= 4
	if ability == ABILITY_SLOW_START and total_turns - who.fx.slow_start_turn < 5:
		speed /= 2
	if ability == ABILITY_UNBURDEN and who.fx.can_unburden and who.item == 0:
		speed *= 2
	if sides[_side(battler)].mask & SIDE_CONDITION_TAILWIND != 0:
		speed *= 2
	who.speed_value = speed
	return Vector3i(speed, int(_jumps_queue(who, held, power, only_speed)), int(held == HOLD_EFFECT_PRIORITY_DOWN))


func _speed_with_item(who: Gen4Battler, held: int, speed: int) -> int:
	if _hold_effect_of(who.item).x in SPEED_HALVING: # Even where the item does nothing else.
		speed /= 2
	if held == HOLD_EFFECT_CHOICE_SPEED:
		speed = speed * 15 / 10
	if held == HOLD_EFFECT_DITTO_SPEED_UP and who.species == SPECIES_DITTO:
		speed *= 2
	return speed


func _jumps_queue(who: Gen4Battler, held: int, power: int, only_speed: bool) -> bool: ## Quick Claw and Custap Berry.
	if held == HOLD_EFFECT_SOMETIMES_PRIORITY and who.speed_rand % (100 / power) == 0:
		who.fx.quick_claw = who.fx.quick_claw or not only_speed
		return true
	if held == HOLD_EFFECT_PINCH_PRIORITY and who.hp <= who.max_hp() / (power / 2 if _ability(who.index) == ABILITY_GLUTTONY else power):
		who.fx.custap_berry = who.fx.custap_berry or not only_speed
		return true
	return false


func _order_priority(battler: int) -> int:
	var who: Gen4Battler = mons[battler]
	if who.actions[ACTION_SELECTED_COMMAND] != PLAYER_INPUT_FIGHT:
		return _move(0).priority
	return _move(MOVE_STRUGGLE if who.turn.struggling else who.moves[who.move_slot]).priority


func _compare_speed(one: int, two: int, only_speed: bool) -> int: ## `BattleSystem_CompareBattlerSpeed`: how [param one] fares against [param two].
	if mons[one].hp == 0 and mons[two].hp != 0:
		return SLOWER
	if mons[one].hp != 0 and mons[two].hp == 0:
		return FASTER
	var first: Vector3i = _speed_for_order(one, only_speed)
	var second: Vector3i = _speed_for_order(two, only_speed)
	if not only_speed:
		var priorities := Vector2i(_order_priority(one), _order_priority(two))
		if priorities.x != priorities.y:
			return SLOWER if priorities.x < priorities.y else FASTER
	return _compare_within_priority(one, two, first, second)


func _compare_within_priority(one: int, two: int, first: Vector3i, second: Vector3i) -> int: ## Speed, then a Quick Claw, then a Lagging Tail, as [method _speed_for_order] gives them.
	if first.y != second.y:
		return FASTER if first.y != 0 else SLOWER
	if first.y == 0 and first.z != second.z:
		return SLOWER if first.z != 0 else FASTER
	var backwards: bool = first.y == 0 and first.z != 0
	if first.y == 0 and first.z == 0:
		var stalls := Vector2i(int(_ability(one) == ABILITY_STALL), int(_ability(two) == ABILITY_STALL))
		if stalls.x != stalls.y:
			return SLOWER if stalls.x != 0 else FASTER
		backwards = stalls.x != 0 or field_mask & FIELD_CONDITION_TRICK_ROOM != 0
	if first.x == second.x:
		return TIE if _next() & 1 != 0 else FASTER
	return SLOWER if (first.x > second.x) == backwards else FASTER


func _sort_speed_order() -> void: ## `BattleSystem_SortMonSpeedOrder`.
	for place: int in battler_count:
		speed_order[place] = place
	for place: int in battler_count - 1:
		for other: int in range(place + 1, battler_count):
			if _compare_speed(speed_order[place], speed_order[other], true) != FASTER:
				var moved: int = speed_order[place]
				speed_order[place] = speed_order[other]
				speed_order[other] = moved


func _clear_side_exp(battler: int) -> void:
	exp_masks[battler >> 1 & 1] = 0


func _flag_exp(battler: int) -> void: ## `BattleSystem_FlagBattlerExpGain`: whoever stands against [param battler] will share its experience.
	for own: int in [0, 2]:
		if switching_mask & (1 << own | 1 << battler) == 0 and mons[battler].hp != 0:
			exp_masks[battler >> 1 & 1] |= 1 << mons[own].party_slot
		if battle_type == BATTLE_TYPE_AI_PARTNER or battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER:
			break


func _random_opponent(battler: int) -> int:
	if battle_type & BATTLE_TYPE_DOUBLES == 0:
		return battler ^ 1
	var foes: Array[int] = [_foe_in_slot(battler, 0), _foe_in_slot(battler, 2)]
	var picked: int = _next() & 1
	return foes[picked] if mons[foes[picked]].hp != 0 else foes[picked ^ 1]


func _followed(battler: int) -> int: ## The foe that asked to be hit with Follow Me, or `BATTLER_NONE`.
	var side: Gen4Battler.Side = sides[_side(battler) ^ 1]
	return side.follow_me_user if side.follow_me and mons[side.follow_me_user].hp != 0 else BATTLER_NONE


func _defender_of(battler: int, move: int, randomize: bool, in_range: int) -> int: ## `BattleSystem_Defender`.
	var reach: int = _move(move).range if move != 0 else in_range
	var doubles: bool = battle_type & BATTLE_TYPE_DOUBLES != 0
	match reach:
		RANGE_ADJACENT_OPPONENTS, RANGE_ALL_ADJACENT:
			return _first_of_many(battler, reach == RANGE_ADJACENT_OPPONENTS)
		RANGE_USER_OR_ALLY:
			var ally: int = battler
			if doubles and randomize:
				ally = _partner(battler) if _next() % 2 == 0 else battler
			elif doubles:
				ally = mons[battler].actions[ACTION_CHOOSE_TARGET]
			return ally if mons[ally & 3].hp != 0 else battler
		RANGE_OPPONENT_SIDE:
			return _random_opponent(battler)
		RANGE_USER, RANGE_USER_SIDE, RANGE_SINGLE_TARGET_SPECIAL, RANGE_FIELD:
			return battler
		RANGE_ALLY:
			return _partner(battler)
	if reach == RANGE_SINGLE_TARGET_ME_FIRST and randomize:
		return _random_opponent(battler)
	if reach == RANGE_RANDOM_OPPONENT or randomize:
		return _any_foe(battler)
	var target: int = _followed(battler)
	if target == BATTLER_NONE:
		target = mons[battler].actions[ACTION_CHOOSE_TARGET] & 3
		if mons[target].hp == 0:
			target = _random_opponent(battler)
	return target if mons[target].hp != 0 else BATTLER_NONE


func _first_of_many(battler: int, only_foes: bool) -> int:
	battler_counter = 0
	while battler_counter < battler_count:
		var other: int = speed_order[battler_counter]
		battler_counter += 1
		if mons[other].hp != 0 and (_side(other) != _side(battler) if only_foes else other != battler):
			return other
	return BATTLER_NONE


func _any_foe(battler: int) -> int:
	if battle_type & BATTLE_TYPE_DOUBLES == 0:
		return battler ^ 1 if mons[battler ^ 1].hp != 0 else BATTLER_NONE
	if _followed(battler) != BATTLER_NONE:
		return _followed(battler)
	var alive: Array[int] = []
	for slot: int in [0, 2]:
		if mons[_foe_in_slot(battler, slot)].hp != 0:
			alive.append(_foe_in_slot(battler, slot))
	if alive.is_empty():
		return BATTLER_NONE
	return alive[_next() & 1] if alive.size() == 2 else alive[0]


func _selected_move(battler: int) -> int: ## `Battler_SelectedMove`.
	var who: Gen4Battler = mons[battler]
	var slot: int = who.actions[ACTION_TEMP_VALUE]
	var known: bool = slot in range(1, 5) # An item's number stays there when the next turn brings a Struggle.
	return who.moves[slot - 1] if who.actions[ACTION_SELECTED_COMMAND] == PLAYER_INPUT_FIGHT and known else 0


func _is_multi_turn(move: int) -> bool:
	return _effect_of(move) in MULTI_TURN


func _is_ghost_curse(move: int, battler: int) -> bool:
	return move == MOVE_CURSE and _has_type(battler, TYPE_GHOST)


func _type_of(battler: int, place: int) -> int: ## `Battler_MonType`: a Multitype Pokémon goes by its plate.
	var who: Gen4Battler = mons[battler]
	if who.ability == ABILITY_MULTITYPE and who.species == SPECIES_ARCEUS:
		return PLATES.get(_hold_effect_of(who.item).x, who.types[place])
	return who.types[place]


func _has_type(battler: int, type: int) -> bool:
	return _type_of(battler, 0) == type or _type_of(battler, 1) == type


static func _is_mail(item: int) -> bool:
	return item >= FIRST_MAIL and item <= LAST_MAIL


func _can_lose_item(battler: int) -> bool: ## `BattleSystem_CanStealItem`.
	var who: Gen4Battler = mons[battler]
	return who.item != 0 and sides[_side(battler)].knocked_off & 1 << who.party_slot == 0 and not _is_mail(who.item)


func _can_whirlwind() -> bool:
	var own: int = _user().level
	var foe: int = _target().level
	return own >= foe or ((_next() & 0xFF) * (own + foe) >> 8) + 1 > foe / 4


func _any_replacement(battler: int) -> bool: ## `BattleSystem_AnyReplacementMons`.
	var shared: bool = battle_type & BATTLE_TYPE_DOUBLES != 0 and not _has_own_party(battler)
	var out: Array[int] = [mons[battler].party_slot, mons[_partner(battler) if shared else battler].party_slot]
	var party: Array = _party(battler)
	for slot: int in party.size():
		if _is_mon(party[slot]) and int(party[slot]["hp"]) != 0 and slot not in out:
			return true
	return false


func _trapped(battler: int, tells: bool = false) -> bool: ## `Battler_IsTrappedMsg`; [param tells] leaves the reason in [member msg_buffer].
	var held: int = _item_effect(battler)
	if held == HOLD_EFFECT_FLEE or battle_type & BATTLE_TYPE_NO_EXPERIENCE != 0 or _ability(battler) == ABILITY_RUN_AWAY:
		return false
	var by: Vector2i = _trapping_ability(battler, held) # The number of them stands where the message expects a battler: the cartridge's own slip.
	if by.x != 0:
		if tells:
			_buffer(39, TAG_NICKNAME_ABILITY, [_nickname_tag(by.x), by.y])
		return true
	if mons[battler].volatile & VOLATILE_CONDITION_TRAPPED == 0 and mons[battler].effects & MOVE_EFFECT_INGRAIN == 0:
		return false
	if tells:
		_buffer(794, TAG_NONE)
	return true


func _trapping_ability(battler: int, held: int) -> Vector2i:
	var count: int = _count_ability(COUNT_ALIVE_BATTLERS_EXCEPT_ME, battler, ABILITY_SHADOW_TAG)
	if count != 0 and _ability(battler) != ABILITY_SHADOW_TAG:
		return Vector2i(count, ABILITY_SHADOW_TAG)
	count = _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE, battler, ABILITY_ARENA_TRAP)
	var grounded: bool = field_mask & FIELD_CONDITION_GRAVITY != 0 or held == HOLD_EFFECT_SPEED_DOWN_GROUNDED
	if count != 0 and (grounded or _ability(battler) != ABILITY_LEVITATE and mons[battler].fx.magnet_rise_turns == 0 and not _has_type(battler, TYPE_FLYING)):
		return Vector2i(count, ABILITY_ARENA_TRAP)
	count = _count_ability(COUNT_ALIVE_BATTLERS_THEIR_SIDE, battler, ABILITY_MAGNET_PULL)
	return Vector2i(count, ABILITY_MAGNET_PULL) if count != 0 and _has_type(battler, TYPE_STEEL) else Vector2i.ZERO


func _can_escape(battler: int) -> bool: ## `Battler_CanEscape`.
	if _item_effect(battler) == HOLD_EFFECT_FLEE:
		mons[battler].turn.fleeing = 1
		return true
	if battle_type & BATTLE_TYPE_NO_EXPERIENCE != 0:
		return true
	if _ability(battler) == ABILITY_RUN_AWAY:
		mons[battler].turn.fleeing = 2
		return true
	var foe: int = mons[battler ^ 1].stats[3]
	var away: bool = mons[battler].stats[3] >= foe or (mons[battler].stats[3] * 128 / foe + run_attempts * 30 & 0xFF) > _next() % 256
	if not away:
		_record(battler, BATTLER_TYPE_SOLO_PLAYER, RECORDS[family][Counted.FAILED_ESCAPE])
	run_attempts = run_attempts + 1 & 0xFF
	return away


func _is_truant(battler: int) -> bool:
	return _ability(battler) == ABILITY_TRUANT and mons[battler].fx.truant != total_turns & 1


func _move_imprisoned(battler: int, move: int) -> bool:
	for other: int in battler_count:
		if _side(other) != _side(battler) and mons[other].effects & MOVE_EFFECT_IMPRISON != 0 and move in mons[other].moves:
			return true
	return false


func _any_with_effect(mask: int) -> bool:
	return mons.slice(0, battler_count).any(func(who: Gen4Battler) -> bool: return who.effects & mask != 0)


func _setup_loop() -> void:
	move_status = 0
	critical_mul = 1
	status_mask &= ~SYSCTL_REUSE_LAST_MOVE


func _fails_in_gravity(move: int) -> bool:
	return field_mask & FIELD_CONDITION_GRAVITY != 0 and move in GROUNDED_MOVES


func _move_heal_blocked(battler: int, move: int) -> bool:
	return mons[battler].fx.heal_block_turns != 0 and move in HEALING_MOVES


func _update_last_resort() -> void:
	var fx: Gen4Battler.Effects = _user().fx
	if move_temp == MOVE_LAST_RESORT or fx.last_resort_count == 4 or move_temp in fx.last_resort_moves.slice(0, fx.last_resort_count):
		return
	fx.last_resort_moves[fx.last_resort_count] = move_temp
	fx.last_resort_count += 1


func _count_moves(battler: int) -> int:
	var empty: int = mons[battler].moves.find(0)
	return empty if empty >= 0 else 4


func _lock_move(battler: int) -> void: ## `Battler_LockMoveChoice`.
	mons[battler].volatile |= VOLATILE_CONDITION_MOVE_LOCKED
	mons[battler].locked_move = move_cur


func _unlock_move(battler: int) -> void:
	var who: Gen4Battler = mons[battler]
	who.volatile &= ~(VOLATILE_CONDITION_MOVE_LOCKED | VOLATILE_CONDITION_BIDE)
	who.effects &= ~MOVE_EFFECT_SEMI_INVULNERABLE
	who.fx.rollout_count = 0
	who.fx.fury_cutter_count = 0


func _setup_next_turn() -> void: ## `BattleSystem_SetupNextTurn`.
	for who: Gen4Battler in mons:
		who.turn = Gen4Battler.Turn.new()
		who.failed = false
		who.volatile &= ~VOLATILE_CONDITION_FLINCH
		if who.fx.recharge_turn + 1 < total_turns:
			who.volatile &= ~VOLATILE_CONDITION_RECHARGING
		if who.status & MON_CONDITION_SLEEP != 0:
			if who.volatile & VOLATILE_CONDITION_MOVE_LOCKED != 0:
				_unlock_move(who.index)
			who.volatile &= ~VOLATILE_CONDITION_THRASH
	sides[0].follow_me = false
	sides[1].follow_me = false


func _invalid_moves(battler: int, mask: int, checks: int) -> int: ## `BattleSystem_CheckInvalidMoves`: a bit for each slot that may not be used.
	for slot: int in 4:
		if _move_barred(mons[battler], slot, checks):
			mask |= 1 << slot
	return mask


func _move_barred(who: Gen4Battler, slot: int, checks: int) -> bool:
	var move: int = who.moves[slot]
	if move == 0 and checks & CHECK_INVALID_NO_MOVE != 0 or who.pp[slot] == 0 and checks & CHECK_INVALID_NO_PP != 0:
		return true
	if move == who.fx.disabled_move and checks & CHECK_INVALID_DISABLED != 0:
		return true
	if move == who.last_move and checks & CHECK_INVALID_TORMENTED != 0 and who.volatile & VOLATILE_CONDITION_TORMENT != 0:
		return true
	if who.fx.taunted_turns != 0 and checks & CHECK_INVALID_TAUNTED != 0 and _move(move).power == 0:
		return true
	if _move_sealed(who.index, move, checks) or who.fx.encored_move != 0 and who.fx.encored_move != move:
		return true
	return checks & CHECK_INVALID_CHOICE_ITEM != 0 and _item_effect(who.index) in CHOICE_ITEMS and _locked_on_another(who, move)


func _move_sealed(battler: int, move: int, checks: int) -> bool:
	return checks & CHECK_INVALID_IMPRISONED != 0 and _move_imprisoned(battler, move) or checks & CHECK_INVALID_GRAVITY != 0 and _fails_in_gravity(move) \
			or checks & CHECK_INVALID_HEAL_BLOCK != 0 and _move_heal_blocked(battler, move)


func _locked_on_another(who: Gen4Battler, move: int) -> bool:
	if who.fx.choice_move not in who.moves:
		who.fx.choice_move = 0
	return who.fx.choice_move != 0 and who.fx.choice_move != move


func _can_use_move(battler: int, slot: int) -> bool: ## `BattleSystem_CanUseMove`: leaves the reason in [member msg_buffer] when it may not.
	var who: Gen4Battler = mons[battler]
	var tag: int = _nickname_tag(battler)
	var move: int = who.moves[slot]
	var reasons: Array = [
		[CHECK_INVALID_DISABLED, 609, TAG_NICKNAME_MOVE, [tag, move]], [CHECK_INVALID_TORMENTED, 612, TAG_NICKNAME, [tag]],
		[CHECK_INVALID_TAUNTED, 613, TAG_NICKNAME_MOVE, [tag, move]], [CHECK_INVALID_IMPRISONED, 616, TAG_NICKNAME_MOVE, [tag, move]],
		[CHECK_INVALID_GRAVITY, 1001, TAG_NICKNAME_MOVE, [tag, move]], [CHECK_INVALID_HEAL_BLOCK, 1057, TAG_NICKNAME_MOVE_MOVE, [tag, MOVE_HEAL_BLOCK, move]],
		[CHECK_INVALID_CHOICE_ITEM, 911, TAG_ITEM_MOVE, [who.item, who.fx.choice_move]], [CHECK_INVALID_NO_PP, 823, TAG_NONE, []],
	]
	for reason: Array in reasons:
		if _invalid_moves(battler, 0, reason[0]) & 1 << slot != 0:
			_buffer(reason[1], reason[2], reason[3])
			return false
	return true
