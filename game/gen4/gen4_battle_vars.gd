class_name Gen4BattleVars
extends Gen4BattleText

## What a battle script reads and writes: its words, the battlers it names (`BTLSCR_*`), the variables
## (`BTLVAR_*`) and the parameters of its messages.

const GLOBALS: Dictionary = { ## `BattleScript_VarAddress`: the variables that belong to the battle.
	BTLVAR_BATTLE_TYPE: &"battle_type", BTLVAR_CRITICAL_BOOSTS: &"critical_boosts", BTLVAR_SIDE_EFFECT_FLAGS_DIRECT: &"direct_flags",
	BTLVAR_SIDE_EFFECT_FLAGS_INDIRECT: &"indirect_flags", BTLVAR_SIDE_EFFECT_FLAGS_ABILITY: &"ability_flags", BTLVAR_SIDE_EFFECT_TYPE: &"side_effect_type",
	BTLVAR_BATTLE_CTX_STATUS: &"status_mask", BTLVAR_FIELD_CONDITIONS: &"field_mask", BTLVAR_POWER_MULTI: &"power_mul", BTLVAR_CALC_TEMP: &"calc_temp",
	BTLVAR_MOVE_STATUS_FLAGS: &"move_status", BTLVAR_DAMAGE: &"damage", BTLVAR_ATTACKER: &"attacker", BTLVAR_DEFENDER: &"defender",
	BTLVAR_SIDE_EFFECT_MON: &"side_effect_mon", BTLVAR_FAINTED_MON: &"fainted_mon", BTLVAR_SWITCHED_MON: &"switched_mon", BTLVAR_MSG_BATTLER_TEMP: &"msg_battler",
	BTLVAR_MSG_TEMP: &"msg_temp", BTLVAR_PAY_DAY_COUNT: &"pay_day", BTLVAR_CURRENT_MOVE: &"move_cur", BTLVAR_TOTAL_TURNS: &"total_turns",
	BTLVAR_MSG_ATTACKER: &"msg_attacker", BTLVAR_MSG_DEFENDER: &"msg_defender", BTLVAR_MOVE_TEMP: &"move_temp", BTLVAR_LAST_BATTLER_ID: &"last_battler",
	BTLVAR_MOVE_POWER: &"move_power", BTLVAR_AFTER_MOVE_MESSAGE_TYPE: &"after_message_type", BTLVAR_HP_CALC_TEMP: &"hp_calc", BTLVAR_RESULT_MASK: &"result_mask",
	BTLVAR_SIDE_EFFECT_PARAM: &"side_effect_param", BTLVAR_MSG_MOVE_TEMP: &"msg_move", BTLVAR_MSG_ITEM_TEMP: &"msg_item", BTLVAR_MSG_ABILITY_TEMP: &"msg_ability",
	BTLVAR_WEATHER_TURNS: &"weather_turns", BTLVAR_BATTLER_SPEED_TEMP: &"speed_temp", BTLVAR_MULTI_HIT_LOOP: &"multi_hit_loop", BTLVAR_SCRIPT_TEMP: &"script_temp",
	BTLVAR_CRITICAL_MUL: &"critical_mul", BTLVAR_FLING_TEMP: &"fling_temp", BTLVAR_FLING_SCRIPT: &"fling_script", BTLVAR_BATTLE_SYS_STATUS: &"battle_status",
	BTLVAR_HIT_DAMAGE: &"hit_damage", BTLVAR_NUM_SAFARI_BALLS: &"safari_balls", BTLVAR_SWITCHED_MON_TEMP: &"switched_mon_temp", BTLVAR_MOVE_TYPE: &"move_type",
	BTLVAR_MOVE_EFFECT_CHANCE: &"move_effect_chance", BTLVAR_REGULATION_FLAG: &"ruleset", BTLVAR_BATTLE_CTX_STATUS_2: &"status_mask_2",
	BTLVAR_TURN_ORDER_COUNTER: &"turn_counter", BTLVAR_MAX_BATTLERS: &"battler_count", BTLVAR_ATTACKER_TEMP: &"attacker_temp",
	BTLVAR_DEFENDER_TEMP: &"defender_temp", BTLVAR_WAITING_BATTLERS: &"wait_counter",
}
const OWNED: Dictionary = { ## Those that belong to a battler: who it is, which part of it, and the value.
	BTLVAR_ATTACKER_STORED_DAMAGE: [&"attacker", &"", &"stored_damage"], BTLVAR_ATTACKER_LOCKED_MOVE: [&"attacker", &"", &"locked_move"],
	BTLVAR_ATTACKER_PHYSICAL_DAMAGE_MASK: [&"attacker", &"turn", &"physical_mask"], BTLVAR_ATTACKER_SPECIAL_DAMAGE_MASK: [&"attacker", &"turn", &"special_mask"],
	BTLVAR_ATTACKER_LAST_DAMAGE_TAKEN: [&"attacker", &"turn", &"last_damage"], BTLVAR_DEFENDER_LAST_DAMAGE_TAKEN: [&"defender", &"turn", &"last_damage"],
	BTLVAR_MSG_BATTLER_TEMP_ASSURANCE_DAMAGE_MASK: [&"msg_battler", &"turn", &"assurance_mask"],
	BTLVAR_DEFENDER_ASSURANCE_DAMAGE_MASK: [&"defender", &"turn", &"assurance_mask"],
	BTLVAR_ATTACKER_SELF_TURN_STATUS_FLAGS: [&"attacker", &"self_turn", &"flags"], BTLVAR_DEFENDER_SELF_TURN_STATUS_FLAGS: [&"defender", &"self_turn", &"flags"],
	BTLVAR_SIDE_EFFECT_MON_SELF_TURN_STATUS_FLAGS: [&"side_effect_mon", &"self_turn", &"flags"],
	BTLVAR_DEFENDER_PHYSICAL_DAMAGE_TAKEN: [&"defender", &"self_turn", &"physical_taken"],
	BTLVAR_ATTACKER_SHELL_BELL_DAMAGE_DEALT: [&"attacker", &"self_turn", &"shell_bell_damage"],
}
const SIDE_MASKS: Dictionary = {
	BTLVAR_SIDE_CONDITIONS_ATTACKER: &"attacker", BTLVAR_SIDE_CONDITIONS_DEFENDER: &"defender", BTLVAR_SIDE_CONDITIONS_EFFECT_MON: &"side_effect_mon",
}
const MONS: Dictionary = {
	BTLSCR_ATTACKER: &"attacker", BTLSCR_DEFENDER: &"defender", BTLSCR_FAINTED_MON: &"fainted_mon", BTLSCR_SWITCHED_MON: &"switched_mon",
	BTLSCR_SWITCHED_MON_AFTER: &"switched_mon", BTLSCR_SIDE_EFFECT_MON: &"side_effect_mon", BTLSCR_ABILITY_MON: &"ability_mon",
	BTLSCR_MSG_ATTACKER: &"msg_attacker", BTLSCR_MSG_DEFENDER: &"msg_defender", BTLSCR_MSG_TEMP: &"msg_battler", BTLSCR_MSG_BATTLER_TEMP: &"msg_battler",
}
const UNTAGGED: Dictionary = {TAG_NONE_SIDE_CONSCIOUS: 1, TAG_NICKNAME_POFFIN: 2, TAG_MOVE_SIDE: 2} ## Tags with a parameter that fills no gap.
const WORD: int = 0xFFFFFFFF


func _read() -> int: ## `BattleScript_Read`.
	script_at += 1
	return script_words[script_at - 1]


func _read_who() -> int:
	return _who(_read())


func _jump(by: int) -> void: ## `BattleScript_Iter`: counted from the word after the command.
	script_at += by


func _jump_if(holds: bool, by: int) -> void:
	if holds:
		script_at += by


func _who(selector: int) -> int: ## `BattleScript_Battler`.
	if MONS.has(selector):
		return get(MONS[selector])
	match selector:
		BTLSCR_PLAYER, BTLSCR_PLAYER_SLOT_1: return 0
		BTLSCR_ENEMY, BTLSCR_ENEMY_SLOT_1: return 1
		BTLSCR_PLAYER_SLOT_2: return 2 if battler_count > 2 else 0
		BTLSCR_ENEMY_SLOT_2: return 3 if battler_count > 2 else 1
		BTLSCR_ATTACKER_PARTNER: return attacker ^ 2 if battler_count > 2 else 0
		BTLSCR_DEFENDER_PARTNER: return defender ^ 2 if battler_count > 2 else 0
		BTLSCR_ATTACKER_ENEMY: return _side(attacker) ^ 1
		BTLSCR_DEFENDER_ENEMY: return _side(defender) ^ 1
	return attacker


## The battlers a display command speaks to: everybody, a side, or the one [param selector] names.
func _group(selector: int) -> Array[int]:
	var out: Array[int] = []
	match selector:
		BTLSCR_ALL_BATTLERS: out.assign(range(battler_count))
		BTLSCR_PLAYER: out.assign(range(0, battler_count, 2))
		BTLSCR_ENEMY: out.assign(range(1, battler_count, 2))
		_: out.append(_who(selector))
	return out


func _var(number: int) -> int:
	if GLOBALS.has(number):
		return int(get(GLOBALS[number]))
	if SIDE_MASKS.has(number):
		return sides[_side(int(get(SIDE_MASKS[number])))].mask
	var place: Array = OWNED[number]
	return int(_owner(place).get(place[2]))


func _set_var(number: int, value: int) -> void:
	if GLOBALS.has(number):
		set(GLOBALS[number], value)
	elif SIDE_MASKS.has(number):
		sides[_side(int(get(SIDE_MASKS[number])))].mask = value
	else:
		var place: Array = OWNED[number]
		_owner(place).set(place[2], value)


func _owner(place: Array) -> Object:
	var who: Gen4Battler = mons[int(get(place[0])) & 3]
	return who if place[1] == &"" else who.get(place[1])


func _mon_value(battler: int, param: int) -> int: ## `BattleMon_Get`.
	var who: Gen4Battler = mons[battler]
	if param == PARAM_TEMP:
		param = script_temp
	if param == PARAM_TYPE_1 or param == PARAM_TYPE_2:
		return _type_of(battler, param - PARAM_TYPE_1)
	if param >= PARAM_MAX_PP_1 and param <= PARAM_MAX_PP_4:
		return _max_pp(who, param - PARAM_MAX_PP_1)
	return int(who.read(param))


func _set_mon_value(battler: int, param: int, value: int) -> void:
	if param == PARAM_TEMP:
		param = script_temp
	if param == PARAM_ABILITY:
		mons[battler].known_ability = value
	mons[battler].write(param, value)
	_copy_to_party(battler)


## Whether [param op] holds. Two variables are compared as unsigned words, everything else as signed ones.
static func _holds(op: int, left: int, right: int, unsigned: bool = false) -> bool:
	match op:
		OPCODE_FLAG_SET: return left & right & WORD != 0
		OPCODE_FLAG_NOT: return left & right & WORD == 0
		OPCODE_AND: return left & right & WORD == right & WORD
	left = left & WORD if unsigned else _signed(left)
	right = right & WORD if unsigned else _signed(right)
	match op:
		OPCODE_EQU: return left == right
		OPCODE_NEQ: return left != right
		OPCODE_GT: return left > right
	return left <= right


static func _signed(value: int) -> int:
	value &= WORD
	return value - 0x100000000 if value & 0x80000000 != 0 else value


static func _operate(op: int, value: int, by: int) -> int:
	match op:
		OPCODE_ADD: return value + by
		OPCODE_SUB: return value - by
		OPCODE_FLAG_ON: return (value | by) & WORD
		OPCODE_FLAG_OFF: return value & ~by & WORD
		OPCODE_MUL: return value * by
		OPCODE_DIV: return value / by
		OPCODE_LEFT_SHIFT: return value << by & WORD
		OPCODE_RIGHT_SHIFT: return (value & WORD) >> by
		OPCODE_FLAG_INDEX: return 1 << by
		OPCODE_SUB_TO_ZERO: return maxi(value - by, 0)
		OPCODE_BITWISE_XOR: return (value ^ by) & WORD
		OPCODE_BITWISE_AND: return value & by & WORD
	return by


static func gaps_of(tag: int) -> int: ## How many values follow a message with it.
	return int(UNTAGGED.get(tag, TAG_FORMATS[tag].length())) if tag >= 0 and tag < TAG_FORMATS.size() else -1


func _read_message() -> Dictionary: ## `BattleMessageParams_Make` and `BattleMessage_Make`: a text, its tag and what stands in its gaps now.
	var id: int = _read()
	var tag: int = _read()
	var format: String = TAG_FORMATS[tag]
	var params: Array = []
	for index: int in gaps_of(tag):
		params.append(_message_value(format[index] if index < format.length() else "u", _read()))
	return {"id": id, "tags": tag, "params": params}


func _message_value(kind: String, selector: int) -> int:
	match kind:
		"n": return _who(selector) | (mons[_who(selector)].switched_slot if selector == BTLSCR_SWITCHED_MON_AFTER else mons[_who(selector)].party_slot) << 8
		"p": return _nickname_tag(_who(selector))
		"m": return move_cur if selector == BTLSCR_ATTACKER else msg_move
		"i": return _item_tag(selector)
		"a": return _ability_tag(selector)
		"t", "k", "u": return _who(selector)
		"b": return selector
	return msg_temp


func _item_tag(selector: int) -> int: ## Naming an item shows it to the trainer AI.
	if selector == BTLSCR_MSG_TEMP:
		return msg_item
	var who: Gen4Battler = mons[_who(selector)]
	who.known_item = who.item
	return who.item


func _ability_tag(selector: int) -> int:
	if selector == BTLSCR_MSG_TEMP:
		return msg_ability
	var who: Gen4Battler = mons[_who(selector)]
	who.known_ability = who.ability
	return who.ability


## Whether one move of [param from] reaches [param to]; the answer is in [member move_status].
func check_move_hit(_from: int, _to: int, _number: int) -> void:
	pass


## How a battler looks on the field, for the rows that draw it.
func _look(battler: int) -> Dictionary:
	var who: Gen4Battler = mons[battler]
	var transformed: bool = who.volatile & VOLATILE_CONDITION_TRANSFORM != 0
	return {
		"species": who.species, "form": who.form, "shiny": who.shiny, "gender": who.fx.transformed_gender if transformed else who.gender,
		"personality": who.fx.transformed_personality if transformed else who.personality, "transformed": transformed,
		"substitute": who.volatile & VOLATILE_CONDITION_SUBSTITUTE != 0, "vanished": who.effects & MOVE_EFFECT_SEMI_INVULNERABLE != 0, "ball": who.ball, "slot": who.party_slot, "weak": _is_weak(battler),
		"nickname": who.nickname, "seals": Gen4Mon.seals_of(_party_mon(battler, who.party_slot)),
	}


func _panel(battler: int) -> Dictionary: ## What its health box shows.
	var who: Gen4Battler = mons[battler]
	var mon: Dictionary = _party_mon(battler, who.party_slot)
	var number: int = int(mon.get("species", who.species))
	var unmarked: bool = (who.species == SPECIES_NIDORAN_F or who.species == SPECIES_NIDORAN_M) and not who.has_nickname
	var from: int = Gen4Mon.exp_for_level(data, number, who.level)
	return {
		"name": who.nickname, "level": who.level, "hp": who.hp, "max": who.max_hp(), "gender": Gen4Mon.GENDERLESS if unmarked else who.gender,
		"condition": _condition_animation(battler), "exp": who.exp - from, "exp_next": Gen4Mon.exp_for_level(data, number, who.level + 1) - from,
		"caught": _has_caught(who.species), "safari_balls": safari_balls,
	}


func _has_caught(species: int) -> bool: ## `BattleSystem_HasCaughtSpecies`.
	return (setup.get("caught", {}) as Dictionary).has(species)
