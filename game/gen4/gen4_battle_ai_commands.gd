class_name Gen4BattleAiCommands
extends Gen4BattleAi

## Every command of the trainer AI's script. A command that only differs by its comparison shares a
## method with the others; [constant AI_COMMANDS] gives the method and the comparison of each opcode.

enum { LESS, MORE, EQUAL, OTHER, ANY, NONE }

const AI_COMMANDS: Array = [
	[&"if_random", LESS], [&"if_random", MORE], [&"if_random", EQUAL], [&"if_random", OTHER], [&"add_score"],
	[&"if_hp", LESS], [&"if_hp", MORE], [&"if_hp", EQUAL], [&"if_hp", OTHER],
	[&"if_status", ANY], [&"if_status", NONE], [&"if_volatile", ANY], [&"if_volatile", NONE], [&"if_effects", ANY], [&"if_effects", NONE], [&"if_side", ANY], [&"if_side", NONE],
	[&"if_loaded", LESS], [&"if_loaded", MORE], [&"if_loaded", EQUAL], [&"if_loaded", OTHER], [&"if_loaded", ANY], [&"if_loaded", NONE],
	[&"if_move", EQUAL], [&"if_move", OTHER], [&"if_in_table", true], [&"if_in_table", false], [&"if_attacks", true], [&"if_attacks", false],
	[&"load_turns"], [&"load_type"], [&"load_power"], [&"rate_damage"], [&"load_last_move"], [&"if_loaded", EQUAL], [&"if_loaded", OTHER],
	[&"if_speed", EQUAL], [&"if_speed", OTHER], [&"count_party"], [&"load_move"], [&"load_effect"], [&"load_ability"], [&"rate_best_type"], [&"if_type_rate"],
	[&"if_party_status", ANY], [&"if_party_status", NONE], [&"load_weather"], [&"if_effect", EQUAL], [&"if_effect", OTHER],
	[&"if_stage", LESS], [&"if_stage", MORE], [&"if_stage", EQUAL], [&"if_stage", OTHER], [&"if_kills", true], [&"if_kills", false],
	[&"if_knows", true], [&"if_knows", false], [&"if_knows_effect", true], [&"if_knows_effect", false], [&"if_held_back"], [&"if_barred"],
	[&"escape"], [&"nothing"], [&"nothing"], [&"load_item"], [&"load_item_effect"], [&"load_gender"], [&"load_first_turn"], [&"load_stockpile"],
	[&"load_battle_type"], [&"load_recycled"], [&"load_type_of_loaded"], [&"load_power_of_loaded"], [&"load_effect_of_loaded"], [&"load_protect_chain"],
	[&"call"], [&"go_to"], [&"end"], [&"if_level"], [&"if_taunted", true], [&"if_taunted", false], [&"if_ally"], [&"rate_type"], [&"rate_ability"], [&"if_flash_fire"],
	[&"if_item"], [&"if_field"], [&"load_spikes"], [&"if_party_hurt"], [&"if_party_spent"], [&"load_fling_power"], [&"load_pp"], [&"if_last_resort"],
	[&"load_class"], [&"load_foe_class"], [&"load_speed_rank"], [&"load_turns_out"], [&"if_party_stronger"], [&"if_strong_type"], [&"if_other_stronger"],
	[&"load_raises"], [&"load_stage_gap"], [&"if_stat", LESS], [&"if_stat", MORE], [&"if_stat", EQUAL], [&"rate_damage_with_partner"],
	[&"if_gone", true], [&"if_gone", false], [&"load_true_ability"],
]
const TYPE_RATES: Dictionary[int, int] = {120: 80, 240: 160, 30: 20, 15: 10} ## Undoes the bonus of a move of its user's own type.
const COMPARED_STATS: Dictionary[int, int] = {BATTLE_STAT_ATTACK: 1, BATTLE_STAT_DEFENSE: 2, BATTLE_STAT_SPEED: 3, BATTLE_STAT_SP_ATTACK: 4, BATTLE_STAT_SP_DEFENSE: 5}
const TELLTALE: Array[int] = [ABILITY_SHADOW_TAG, ABILITY_MAGNET_PULL, ABILITY_ARENA_TRAP] ## Abilities the AI knows about at once.
const LIST_END: int = -1

var _ai_methods: Array[Callable] = []


func _setup_ai() -> void:
	super()
	for row: Array in AI_COMMANDS:
		var method := Callable(self, "_ai_" + row[0])
		_ai_methods.append(method.bind(row[1]) if row.size() > 1 else method)


func _run_ai_script(from: int) -> void:
	ai_at = from
	ai_flags &= ~AI_STATUS_FLAG_DONE
	while ai_flags & AI_STATUS_FLAG_DONE == 0:
		ai_at += 1
		_ai_methods[ai_words[ai_at - 1]].call()
	ai_flags &= ~AI_STATUS_FLAG_DONE


func _ai_read() -> int:
	ai_at += 1
	return ai_words[ai_at - 1]


func _ai_read_who() -> int: ## `AIScript_Battler`.
	match _ai_read():
		AI_BATTLER_ATTACKER: return ai_attacker
		AI_BATTLER_ATTACKER_PARTNER: return ai_attacker ^ 2
		AI_BATTLER_DEFENDER_PARTNER: return ai_defender ^ 2
	return ai_defender


func _ai_jump_if(holds: bool) -> void:
	var by: int = _ai_read()
	if holds:
		ai_at += by


func _ai_test(op: int, left: int, right: int) -> void:
	var holds: bool = false
	match op:
		LESS: holds = left < right
		MORE: holds = left > right
		EQUAL: holds = left == right
		OTHER: holds = left != right
		ANY: holds = left & right != 0
		NONE: holds = left & right == 0
	_ai_jump_if(holds)


func _ai_if_random(op: int) -> void:
	_ai_test(op, _next() % 256, _ai_read())


func _ai_add_score() -> void:
	var sum: int = ai_scores[ai_move_slot] + _ai_read()
	ai_scores[ai_move_slot] = 0 if sum < 0 or sum > 127 else sum # A score is a signed byte.


func _ai_if_hp(op: int) -> void:
	var who: Gen4Battler = mons[_ai_read_who()]
	_ai_test(op, who.hp * 100 / maxi(1, who.max_hp()), _ai_read())


func _ai_if_status(op: int) -> void:
	_ai_test(op, mons[_ai_read_who()].status, _ai_read())


func _ai_if_volatile(op: int) -> void:
	_ai_test(op, mons[_ai_read_who()].volatile, _ai_read())


func _ai_if_effects(op: int) -> void:
	_ai_test(op, mons[_ai_read_who()].effects, _ai_read())


func _ai_if_side(op: int) -> void:
	_ai_test(op, sides[_side(_ai_read_who())].mask, _ai_read())


func _ai_if_loaded(op: int) -> void:
	_ai_test(op, ai_value, _ai_read())


func _ai_if_move(op: int) -> void:
	_ai_test(op, ai_move, _ai_read())


func _ai_if_in_table(inside: bool) -> void: ## The table is counted from the word after the command.
	var offset: int = _ai_read()
	var at: int = ai_at + 1 + offset
	var found: bool = false
	while ai_words[at] != LIST_END and not found:
		found = ai_words[at] == ai_value
		at += 1
	_ai_jump_if(found == inside)


func _ai_if_attacks(does: bool) -> void:
	_ai_jump_if(mons[ai_attacker].moves.any(func(move: int) -> bool: return move != 0 and _move(move).power != 0) == does)


func _ai_load_turns() -> void:
	ai_value = total_turns


func _ai_load_type() -> void:
	var from: int = _ai_read()
	match from:
		LOAD_ATTACKER_TYPE_1, LOAD_ATTACKER_TYPE_2: ai_value = _type_of(ai_attacker, int(from == LOAD_ATTACKER_TYPE_2))
		LOAD_DEFENDER_TYPE_1, LOAD_DEFENDER_TYPE_2: ai_value = _type_of(ai_defender, int(from == LOAD_DEFENDER_TYPE_2))
		LOAD_ATTACKER_PARTNER_TYPE_1, LOAD_ATTACKER_PARTNER_TYPE_2: ai_value = _type_of(_partner(ai_attacker), int(from == LOAD_ATTACKER_PARTNER_TYPE_2))
		LOAD_DEFENDER_PARTNER_TYPE_1, LOAD_DEFENDER_PARTNER_TYPE_2: ai_value = _type_of(_partner(ai_defender), 0) # The second one asks for the first as well.
		LOAD_MOVE_TYPE: ai_value = _move(ai_move).type


func _ai_load_power() -> void:
	ai_value = _move(ai_move).power


func _ai_rate_damage() -> void: ## `AICmd_FlagMoveDamageScore`.
	var varies: bool = _ai_read() == 1
	if not _ai_weighs(ai_move):
		ai_value = AI_NO_COMPARISON_MADE
		return
	var all: Array[int] = _ai_own_damage(ai_attacker, varies)
	ai_value = AI_MOVE_IS_HIGHEST_DAMAGE if all[ai_move_slot] >= int(all.max()) else AI_NOT_HIGHEST_DAMAGE


func _ai_load_last_move() -> void:
	ai_value = mons[_ai_read_who()].last_move


func _ai_if_speed(op: int) -> void:
	_ai_test(op, _compare_speed(ai_attacker, ai_defender, true), _ai_read())


func _ai_reserve(battler: int) -> Array[Dictionary]: ## Whoever could still come in for [param battler].
	var out: Array[Dictionary] = []
	var party: Array = _party(battler)
	for slot: int in party.size():
		if slot != mons[battler].party_slot and slot != mons[_partner(battler)].party_slot and _is_mon(party[slot]) and int(party[slot]["hp"]) != 0:
			out.append(party[slot])
	return out


func _ai_count_party() -> void:
	ai_value = _ai_reserve(_ai_read_who()).size()


func _ai_load_move() -> void:
	ai_value = ai_move


func _ai_load_effect() -> void:
	ai_value = _effect_of(ai_move)


func _ai_species_abilities(battler: int) -> Array[int]:
	var abilities: Array = data.species(mons[battler].species).get("abilities", [0, 0]) # Nobody stands there in a single battle.
	return [int(abilities[0]), int(abilities[1])]


func _ai_load_ability() -> void: ## What the AI believes it is: seen, given away by being trapped, or guessed.
	var selector: int = ai_words[ai_at]
	var battler: int = _ai_read_who()
	var who: Gen4Battler = mons[battler]
	if who.effects & MOVE_EFFECT_ABILITY_SUPPRESSED != 0:
		ai_value = ABILITY_NONE
	elif battler == ai_attacker or selector == AI_BATTLER_ATTACKER_PARTNER or who.known_ability == 0 and who.ability in TELLTALE:
		ai_value = who.ability
	elif who.known_ability != 0:
		ai_value = who.known_ability
	else:
		var may_be: Array[int] = _ai_species_abilities(battler)
		if may_be[0] != 0 and may_be[1] != 0:
			ai_value = may_be[0 if _next() & 1 != 0 else 1]
		else:
			ai_value = may_be[0] if may_be[0] != 0 else may_be[1]


func _ai_rate_ability() -> void: ## `AICmd_CheckBattlerAbility`.
	var selector: int = ai_words[ai_at]
	var battler: int = _ai_read_who()
	var expected: int = _ai_read()
	var who: Gen4Battler = mons[battler]
	var believed: int = who.ability
	if who.effects & MOVE_EFFECT_ABILITY_SUPPRESSED != 0:
		believed = ABILITY_NONE
	elif selector in [AI_BATTLER_DEFENDER, AI_BATTLER_DEFENDER_PARTNER] and (who.known_ability != 0 or who.ability not in TELLTALE):
		var may_be: Array[int] = _ai_species_abilities(battler)
		if who.known_ability != 0:
			believed = who.known_ability
		elif may_be[0] != 0 and may_be[1] != 0:
			believed = ABILITY_NONE if expected in may_be else may_be[0]
		else:
			believed = may_be[0] if may_be[0] != 0 else may_be[1]
	ai_value = AI_UNKNOWN if believed == ABILITY_NONE else (AI_HAVE if believed == expected else AI_NOT_HAVE)


func _ai_type_rate(move: int) -> int: ## 40 for a neutral hit, 0 for none.
	var out: Vector2i = _type_chart(move, _variable_type(ai_attacker, move), ai_attacker, ai_defender, 40, 0)
	return 0 if out.y & MOVE_STATUS_IMMUNE != 0 else int(TYPE_RATES.get(out.x, out.x))


func _ai_rate_best_type() -> void:
	ai_value = 0
	for move: int in mons[ai_attacker].moves:
		if move != 0:
			ai_value = maxi(ai_value, _ai_type_rate(move))


func _ai_if_type_rate() -> void:
	_ai_test(EQUAL, _ai_type_rate(ai_move), _ai_read())


func _ai_if_party_status(op: int) -> void:
	var reserve: Array[Dictionary] = _ai_reserve(_ai_read_who())
	var mask: int = _ai_read()
	_ai_jump_if(reserve.any(func(mon: Dictionary) -> bool: return (int(mon["status"]) & mask != 0) == (op == ANY)))


func _ai_load_weather() -> void:
	ai_value = AI_WEATHER_CLEAR
	for row: Array in [[FIELD_CONDITION_RAINING, AI_WEATHER_RAINING], [FIELD_CONDITION_SANDSTORM, AI_WEATHER_SANDSTORM], [FIELD_CONDITION_SUNNY, AI_WEATHER_SUNNY],
			[FIELD_CONDITION_HAILING, AI_WEATHER_HAILING], [FIELD_CONDITION_DEEP_FOG, AI_WEATHER_DEEP_FOG]]:
		if field_mask & int(row[0]) != 0:
			ai_value = row[1]


func _ai_if_effect(op: int) -> void:
	_ai_test(op, _effect_of(ai_move), _ai_read())


func _ai_if_stage(op: int) -> void:
	var stages: Array[int] = mons[_ai_read_who()].stages
	_ai_test(op, stages[_ai_read()], _ai_read())


func _ai_if_kills(does: bool) -> void:
	var roll: int = ai_rolls[ai_move_slot] if _ai_read() == 1 else FULL_ROLL
	if not _ai_weighs(ai_move):
		_ai_jump_if(false)
		return
	var who: Gen4Battler = mons[ai_attacker]
	var hurt: int = _ai_damage(ai_move, who.item, who.ivs, ai_attacker, _ability(ai_attacker), who.fx.embargo_turns != 0, roll)
	_ai_jump_if((mons[ai_defender].hp <= hurt) == does)


## The moves the AI knows of: all of its own side's, and what the target has shown.
func _ai_moves_of(selector: int, battler: int) -> Array[int]:
	return mons[battler].moves if selector != AI_BATTLER_DEFENDER else mons[battler].known_moves


func _ai_if_knows(does: bool) -> void:
	var selector: int = ai_words[ai_at]
	var battler: int = _ai_read_who()
	var move: int = _ai_read()
	var says: bool = selector != AI_BATTLER_DEFENDER_PARTNER and not (selector == AI_BATTLER_ATTACKER_PARTNER and mons[battler].hp == 0)
	_ai_jump_if(says and (move in _ai_moves_of(selector, battler)) == does)


func _ai_if_knows_effect(does: bool) -> void:
	var selector: int = ai_words[ai_at]
	var battler: int = _ai_read_who()
	var effect: int = _ai_read()
	var known: bool = _ai_moves_of(selector, battler).any(func(move: int) -> bool: return move != 0 and _effect_of(move) == effect)
	_ai_jump_if(selector in [AI_BATTLER_ATTACKER, AI_BATTLER_DEFENDER] and known == does)


func _ai_if_held_back() -> void: ## `AICmd_IfBattlerUnderEffect`.
	var fx: Gen4Battler.Effects = mons[_ai_read_who()].fx
	_ai_jump_if((fx.disabled_turns if _ai_read() == CHECK_DISABLE else fx.encored_turns) != 0)


func _ai_if_barred() -> void: ## `AICmd_IfCurrentMoveMatchesEffect`.
	var fx: Gen4Battler.Effects = mons[ai_attacker].fx
	_ai_jump_if((fx.disabled_move if _ai_read() == CHECK_DISABLE else fx.encored_move) == ai_move)


func _ai_escape() -> void:
	ai_flags |= AI_STATUS_FLAG_DONE | AI_STATUS_FLAG_ESCAPE | AI_STATUS_FLAG_BREAK


func _ai_nothing() -> void:
	pass


func _ai_load_item() -> void:
	ai_value = mons[_ai_read_who()].item


func _ai_load_item_effect() -> void:
	var battler: int = _ai_read_who()
	ai_value = _own_number(_hold_effect_of(mons[battler].item if battler == ai_attacker else mons[battler].known_item).x)


func _ai_load_gender() -> void:
	ai_value = mons[_ai_read_who()].gender


func _ai_load_first_turn() -> void:
	ai_value = int(mons[_ai_read_who()].fx.fake_out_turn >= total_turns)


func _ai_load_stockpile() -> void:
	ai_value = mons[_ai_read_who()].fx.stockpile_count


func _ai_load_battle_type() -> void:
	ai_value = battle_type


func _ai_load_recycled() -> void:
	ai_value = mons[_ai_read_who()].recycle_item


func _ai_load_type_of_loaded() -> void:
	ai_value = _move(ai_value).type


func _ai_load_power_of_loaded() -> void:
	ai_value = _move(ai_value).power


func _ai_load_effect_of_loaded() -> void:
	ai_value = _effect_of(ai_value)


func _ai_load_protect_chain() -> void:
	var who: Gen4Battler = mons[_ai_read_who()]
	ai_value = who.fx.protect_turns if who.move_protect in [MOVE_PROTECT, MOVE_DETECT, MOVE_ENDURE] else 0


func _ai_call() -> void:
	var by: int = _ai_read()
	ai_stack.append(ai_at)
	ai_at += by


func _ai_go_to() -> void:
	_ai_jump_if(true)


func _ai_end() -> void:
	if ai_stack.is_empty():
		ai_flags |= AI_STATUS_FLAG_DONE
	else:
		ai_at = ai_stack.pop_back()


func _ai_if_level() -> void:
	var op: int = {CHECK_HIGHER_THAN_TARGET: MORE, CHECK_LOWER_THAN_TARGET: LESS, CHECK_EQUAL_TO_TARGET: EQUAL}[_ai_read()]
	_ai_test(op, mons[ai_attacker].level, mons[ai_defender].level)


func _ai_if_taunted(is_so: bool) -> void:
	_ai_jump_if((mons[ai_defender].fx.taunted_turns != 0) == is_so)


func _ai_if_ally() -> void:
	_ai_jump_if(_side(ai_attacker) == _side(ai_defender))


func _ai_rate_type() -> void:
	var battler: int = _ai_read_who()
	ai_value = int(_has_type(battler, _ai_read()))


func _ai_if_flash_fire() -> void:
	_ai_jump_if(mons[_ai_read_who()].fx.flash_fire)


func _ai_if_item() -> void:
	var battler: int = _ai_read_who()
	_ai_test(EQUAL, mons[battler].item if _side(battler) == _side(ai_attacker) else mons[battler].known_item, _ai_read())


func _ai_if_field() -> void:
	_ai_test(ANY, field_mask, _ai_read())


func _ai_load_spikes() -> void:
	var side: Gen4Battler.Side = sides[_side(_ai_read_who())]
	ai_value = side.spikes if _ai_read() == SIDE_CONDITION_SPIKES else side.toxic_spikes


func _ai_rest_of_party(battler: int) -> Array:
	var out: Array = _party(battler).duplicate()
	if mons[battler].party_slot < out.size():
		out.remove_at(mons[battler].party_slot)
	return out


func _ai_if_party_hurt() -> void:
	_ai_jump_if(_ai_rest_of_party(_ai_read_who()).any(func(mon: Dictionary) -> bool: return int(mon["hp"]) != Gen4Mon.max_hp(mon)))


func _ai_if_party_spent() -> void:
	_ai_jump_if(_ai_rest_of_party(_ai_read_who()).any(func(mon: Dictionary) -> bool:
		return range((mon["moves"] as Array).size()).any(func(slot: int) -> bool: return int(mon["pp"][slot]) != Gen4Mon.slot_max_pp(data, mon, slot))))


func _ai_load_fling_power() -> void:
	var item: int = _usable_item(_ai_read_who())
	ai_value = int(data.item(item).get("fling_power", 0)) if item != 0 else 0


func _ai_load_pp() -> void:
	ai_value = mons[ai_attacker].pp[ai_move_slot]


func _ai_if_last_resort() -> void:
	var battler: int = _ai_read_who()
	var known: int = _count_moves(battler)
	_ai_jump_if(known > 1 and mons[battler].fx.last_resort_count >= known - 1)


func _ai_load_class() -> void:
	ai_value = _move(ai_move).kind


func _ai_load_foe_class() -> void:
	ai_value = _move(mons[ai_defender].last_move).kind


func _ai_load_speed_rank() -> void:
	var battler: int = _ai_read_who()
	var order: Array[int] = []
	order.assign(range(battler_count))
	for first: int in battler_count - 1:
		for later: int in range(first + 1, battler_count):
			if _compare_speed(order[first], order[later], true) != 0:
				var swapped: int = order[first]
				order[first] = order[later]
				order[later] = swapped
	ai_value = order.find(battler) if battler in order else ai_value


func _ai_load_turns_out() -> void:
	ai_value = total_turns - mons[_ai_read_who()].fx.fake_out_turn


func _ai_if_party_stronger() -> void: ## Party members are weighed as if they had the stats of the one on the field.
	var varies: bool = _ai_read() == 1
	var most: int = _ai_own_damage(ai_attacker, varies).max()
	var stronger: bool = false
	for mon: Dictionary in _ai_rest_of_party(ai_attacker):
		if not stronger and _is_mon(mon) and int(mon["hp"]) != 0:
			stronger = int(_ai_all_damage(ai_attacker, mon["moves"], int(mon["item"]), mon["ivs"], Gen4Mon.ability(data, mon), false, varies).max()) > most
	_ai_jump_if(stronger)


func _ai_if_strong_type() -> void:
	_ai_jump_if(_ai_has_strong_type(ai_attacker, true))


func _ai_has_strong_type(_battler: int, _surely: bool) -> bool:
	return false


func _ai_if_other_stronger() -> void:
	var battler: int = _ai_read_who()
	var varies: bool = _ai_read() == 1
	var most: int = _ai_own_damage(ai_attacker, varies).max()
	var who: Gen4Battler = mons[battler] # Its own last move, though with the IVs of the one that asks.
	var hurt: int = _ai_damage(who.last_move, who.item, mons[ai_attacker].ivs, battler, _ability(battler), who.fx.embargo_turns != 0, ai_rolls[ai_move_slot] if varies else FULL_ROLL)
	_ai_jump_if(hurt > most)


func _ai_load_raises() -> void:
	ai_value = 0
	for stage: int in mons[_ai_read_who()].stages:
		ai_value += maxi(0, stage - NEUTRAL)


func _ai_load_stage_gap() -> void:
	var battler: int = _ai_read_who()
	var stat: int = _ai_read()
	ai_value = mons[battler].stages[stat] - mons[ai_attacker].stages[stat]


func _ai_if_stat(op: int) -> void:
	var who: Gen4Battler = mons[_ai_read_who()]
	var own: Gen4Battler = mons[ai_attacker]
	var stat: int = _ai_read()
	if stat == BATTLE_STAT_HP:
		_ai_test(op, own.hp, who.hp)
	else:
		_ai_test(op, own.stats[COMPARED_STATS[stat]], who.stats[COMPARED_STATS[stat]])


func _ai_rate_damage_with_partner() -> void:
	var varies: bool = _ai_read() == 1
	if not _ai_weighs(ai_move):
		ai_value = AI_NO_COMPARISON_MADE
		return
	var own: Array[int] = _ai_own_damage(ai_attacker, varies)
	ai_value = AI_NOT_HIGHEST_DAMAGE
	if own[ai_move_slot] >= int(own.max()) and own[ai_move_slot] >= int(_ai_own_damage(_partner(ai_attacker), varies).max()):
		ai_value = AI_MOVE_IS_HIGHEST_DAMAGE


func _ai_if_gone(is_so: bool) -> void:
	_ai_jump_if((switching_mask & 1 << _ai_read_who() != 0) == is_so)


func _ai_load_true_ability() -> void:
	ai_value = _ability(_ai_read_who())
