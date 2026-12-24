class_name Gen3BattleAi
extends Gen3BattleTurnEffects # The move scoring machine: runs `gBattleAI_ScriptsTable` over a battler's four moves.

const AI_COMMANDS: Array[String] = [ # Each opcode's handler, what it tests for and the widths of its operands; the last five are Emerald's alone.
	"random < 14", "random > 14", "random = 14", "random ! 14", "score . 1", "hp < 114", "hp > 114", "hp = 114", "hp ! 114",
	"status + 144", "status - 144", "volatile + 144", "volatile - 144", "status3 + 144", "status3 - 144", "side_status + 144", "side_status - 144",
	"result < 14", "result > 14", "result = 14", "result ! 14", "result_at < 44", "result_at > 44", "result_at = 44", "result_at ! 44",
	"move = 24", "move ! 24", "in_bytes + 44", "in_bytes - 44", "in_words + 44", "in_words - 44", "can_attack + 4", "can_attack - 4",
	"get_turns . .", "get_type . 1", "get_power . .", "get_power_rank . .", "get_last_move . 1", "result = 14", "result ! 14", "goes + 14", "goes - 14",
	"nothing . .", "nothing . .", "get_reserves . 1", "get_move . .", "get_effect . .", "get_ability . 1", "get_effectiveness . .", "effectiveness = 14",
	"nothing . .", "nothing . .", "party_status + 144", "party_status - 144", "get_weather . .", "effect = 14", "effect ! 14",
	"stage < 1114", "stage > 1114", "stage = 1114", "stage ! 1114", "faints + 4", "faints - 4", "has_move + 124", "has_move - 124",
	"has_effect + 114", "has_effect - 114", "any_sealed + 114", "sealed + 14", "flee . .", "safari_flees + 4", "watch . .",
	"get_hold_effect . 1", "get_gender . 1", "get_first_turn . 1", "get_stockpile . 1", "get_double . .", "get_used_item . 1",
	"get_result_type . .", "get_result_power . .", "get_result_effect . .", "get_protects . 1",
	"nothing . .", "nothing . .", "nothing . .", "nothing . .", "nothing . .", "nothing . .", "call . 4", "goto . 4", "end . .",
	"level + 14", "taunted + 4", "taunted - 4", "targets_ally + 4", "get_is_type . 11", "get_has_ability . 11", "flash_fired + 14", "holds + 1114",
]
const AI_SHARED_COMMANDS: int = 94
const AI_TARGET: int = 0
const AI_USER: int = 1
const AI_TARGET_PARTNER: int = 2
const AI_USER_PARTNER: int = 3
const AI_DONE: int = 1
const AI_FLEE: int = 2
const AI_WATCH: int = 4
const AI_DO_NOT_ATTACK: int = 8
const AI_WEATHERS: Dictionary = {B_WEATHER_RAIN: 1, B_WEATHER_SANDSTORM: 2, B_WEATHER_SUN: 0, B_WEATHER_HAIL: 3}
const AI_EFFECTIVENESS: Dictionary = {120: 80, 240: 160, 30: 20, 15: 10} # What a move of the user's own type brings 40 to, as one of another.
const AI_UNCHANGED: int = 40
const AI_NEUTRAL_SCORE: int = 100
const AI_STEPS: int = 20000
const AI_GENDERS: Array[int] = [0, 0xFE, 0xFF]
const TRAPPERS: Array[int] = [ABILITY_SHADOW_TAG, ABILITY_MAGNET_PULL, ABILITY_ARENA_TRAP]

var ai_user: int = 0
var ai_scores: Array[int] = [0, 0, 0, 0]
var ai_rolls: Array[int] = [100, 100, 100, 100]
var ai_moves: int = 0xF # The slots it may think of, a bit each.
var ai_slot: int = 0
var ai_move: int = 0
var ai_result: int = 0
var ai_state: int = 0
var ai_at: int = 0
var ai_stack: Array[int] = []

var _ai_commands: Array = []
var _ai_test: String = ""


func _open(from: GameData, options: Dictionary) -> void:
	super(from, options)
	for command: String in AI_COMMANDS.slice(0, AI_COMMANDS.size() if engine == &"emerald" else AI_SHARED_COMMANDS):
		var parts: PackedStringArray = command.split(" ")
		var widths: Array[int] = []
		for digit: String in parts[2].replace(".", ""):
			widths.append(int(digit))
		_ai_commands.append([StringName("_ai_" + parts[0]), parts[1], widths])


func _ai_scores_moves(flags: int) -> void: # Every script the flags name, each over the four moves.
	for logic: int in 32:
		if flags >> logic & 1 != 0:
			_ai_run(_long(_script_base + Gen3BattleAssets.AI_SCRIPTS[column] + logic * 4))


func _ai_run(script: int) -> void: # `BattleAI_DoAIProcessing`.
	for slot: int in 4:
		ai_slot = slot
		ai_move = mons[ai_user].moves[slot] if mons[ai_user].pp[slot] != 0 else 0
		if ai_move == 0:
			ai_scores[slot] = 0
		else:
			ai_at = script
			_ai_scores_one()
		ai_state &= ~AI_DONE
		if ai_state & AI_DO_NOT_ATTACK != 0:
			return


func _ai_scores_one() -> void:
	for step: int in AI_STEPS:
		var opcode: int = _rom_byte(ai_at)
		if opcode >= _ai_commands.size():
			break
		var command: Array = _ai_commands[opcode]
		var args: Array[int] = []
		ai_at += 1
		for size: int in command[2]:
			args.append(_rom_number(ai_at, size))
			ai_at += size
		_ai_test = command[1]
		call(command[0], args)
		if ai_state & AI_DONE != 0:
			return
	push_error("%s: an AI script went astray at 0x%08X." % [game, ai_at])


func _rom_number(address: int, size: int) -> int:
	var value: int = 0
	for at: int in size:
		value |= _rom_byte(address + at) << at * 8
	return value


func _ai_if(holds: bool, address: int) -> void: # The `+` and `-` halves of a pair of commands.
	if holds == (_ai_test == "+"):
		ai_at = address


func _ai_compare(value: int, against: int, address: int) -> void:
	var holds: bool = value == against
	match _ai_test:
		"<":
			holds = value < against
		">":
			holds = value > against
		"!":
			holds = value != against
	if holds:
		ai_at = address


func _ai_battler(code: int) -> int:
	return ai_user if code == AI_USER else target


func _ai_wanted(code: int) -> int: # `BattleAI_GetWantedBattler`.
	match code:
		AI_USER:
			return ai_user
		AI_USER_PARTNER:
			return ai_user ^ 2
		AI_TARGET_PARTNER:
			return target ^ 2
	return target


func _ai_nothing(_args: Array[int]) -> void:
	pass


func _ai_random(args: Array[int]) -> void:
	_ai_compare(_next() % 256, args[0], args[1])


func _ai_score(args: Array[int]) -> void:
	var score: int = ai_scores[ai_slot] + args[0] & 0xFF
	ai_scores[ai_slot] = score if score < 0x80 else 0


func _ai_hp(args: Array[int]) -> void:
	var who: Gen3Battler = mons[_ai_battler(args[0])]
	_ai_compare(100 * who.hp / maxi(who.max_hp(), 1), args[1], args[2])


func _ai_status(args: Array[int]) -> void:
	_ai_if(mons[_ai_battler(args[0])].status1 & args[1] != 0, args[2])


func _ai_volatile(args: Array[int]) -> void:
	_ai_if(mons[_ai_battler(args[0])].status2 & args[1] != 0, args[2])


func _ai_status3(args: Array[int]) -> void:
	_ai_if(mons[_ai_battler(args[0])].status3 & args[1] != 0, args[2])


func _ai_side_status(args: Array[int]) -> void:
	_ai_if(side_statuses[_side(_ai_battler(args[0]))] & args[1] != 0, args[2])


func _ai_result(args: Array[int]) -> void:
	_ai_compare(ai_result, args[0], args[1])


func _ai_result_at(args: Array[int]) -> void:
	_ai_compare(ai_result, _cell(args[0]), args[1])


func _ai_move(args: Array[int]) -> void:
	_ai_compare(ai_move, args[0], args[1])


func _ai_in_bytes(args: Array[int]) -> void:
	_ai_if(_ai_listed(args[0], 1), args[1])


func _ai_in_words(args: Array[int]) -> void:
	_ai_if(_ai_listed(args[0], 2), args[1])


func _ai_listed(address: int, size: int) -> bool: # Whether the last answer is in a list that all ones end.
	for at: int in 0x100:
		var entry: int = _rom_number(address + at * size, size)
		if entry == (1 << size * 8) - 1:
			break
		if entry == ai_result:
			return true
	return false


func _ai_can_attack(args: Array[int]) -> void:
	_ai_if(mons[ai_user].moves.any(func(move: int) -> bool: return move != 0 and _power_of(move) != 0), args[0])


func _ai_get_turns(_args: Array[int]) -> void:
	ai_result = turns & 0xFF


func _ai_get_type(args: Array[int]) -> void:
	ai_result = int(_move(ai_move)["type"]) if args[0] >= 4 else mons[_ai_battler(args[0] & 1)].types[args[0] >> 1]


func _ai_get_power(_args: Array[int]) -> void:
	ai_result = _power_of(ai_move)


func _ai_ranks(move: int) -> bool: # Whether a move's damage is worth comparing: `sIgnoredPowerfulMoveEffects` are not.
	if move == 0 or _power_of(move) <= 1:
		return false
	for at: int in _assets.bytes("ignored_effects").size() / 2:
		if _table_word("ignored_effects", at) == _effect_of(move):
			return false
	return true


func _ai_get_power_rank(_args: Array[int]) -> void: # 2 for the strongest of its moves, 1 for a lesser one, 0 for one with no plain damage.
	ai_result = 0
	if not _ai_ranks(ai_move):
		return
	_ai_forget_damage()
	var damages: Array[int] = []
	for slot: int in 4:
		var move: int = mons[ai_user].moves[slot]
		damages.append(maxi(_ai_estimates(move, slot), 1) if _ai_ranks(move) else 0)
	ai_result = 2 if damages.max() == damages[ai_slot] else 1


func _ai_forget_damage() -> void:
	dynamic_power = 0
	dynamic_type = 0
	damage_multiplier = 1
	move_result = 0
	crit_multiplier = 1


func _ai_estimates(move: int, slot: int) -> int:
	current_move = move
	_ai_damage(ai_user, target)
	_type_calc(move, ai_user, target)
	return move_damage * ai_rolls[slot] / 100


func _ai_get_last_move(args: Array[int]) -> void:
	ai_result = mons[_ai_battler(args[0])].last_move


func _ai_goes(args: Array[int]) -> void:
	_ai_if(_strikes_first(ai_user, target, true) == args[0], args[1])


func _ai_get_reserves(args: Array[int]) -> void:
	var battler: int = _ai_battler(args[0])
	var out: Array[int] = [mons[battler].party_index]
	if _is_double():
		out.append(mons[battler ^ 2].party_index)
	ai_result = 0
	for slot: int in PARTY_SIZE:
		ai_result += 1 if not slot in out and _row_alive(_party(battler)[slot]) else 0


func _ai_get_move(_args: Array[int]) -> void:
	ai_result = ai_move


func _ai_get_effect(_args: Array[int]) -> void:
	ai_result = _effect_of(ai_move)


func _ai_guesses(battler: int) -> bool: # Whether the user only knows of a battler what it has seen.
	return battler != active if engine == &"emerald" else _side(battler) == PLAYER


func _ai_get_ability(args: Array[int]) -> void:
	var battler: int = _ai_battler(args[0])
	var who: Gen3Battler = mons[battler]
	ai_result = who.ability
	if not _ai_guesses(battler) or who.ability in TRAPPERS and _history(battler).known_ability == 0:
		return
	var own: Array[int] = [_ability_of(who.species, 0), _ability_of(who.species, 1)]
	if _history(battler).known_ability != 0:
		ai_result = _history(battler).known_ability
	elif own[0] != 0 and own[1] != 0:
		ai_result = own[0] if _next() & 1 != 0 else own[1]
	else:
		ai_result = own[0] if own[0] != 0 else own[1]


func _ai_measures(move: int) -> int:
	move_damage = AI_UNCHANGED
	current_move = move
	_type_calc(move, ai_user, target)
	move_damage = AI_EFFECTIVENESS.get(move_damage, move_damage)
	return move_damage


func _ai_get_effectiveness(_args: Array[int]) -> void:
	_ai_forget_damage()
	ai_result = 0
	for move: int in mons[ai_user].moves:
		if move != 0:
			ai_result = maxi(ai_result, _ai_measures(move))


func _ai_effectiveness(args: Array[int]) -> void:
	_ai_forget_damage()
	_ai_compare(_ai_measures(ai_move) & 0xFF, args[0], args[1])


func _ai_party_status(args: Array[int]) -> void:
	var rows: Array = parties[_side(ai_user if args[0] == AI_USER else target) if engine == &"emerald" else int(args[0] == AI_USER)]
	_ai_if(rows.any(func(row: Dictionary) -> bool: return _row_alive(row) and int(row["status"]) == args[1]), args[2])


func _ai_get_weather(_args: Array[int]) -> void: # The answer stays what it was in clear weather.
	for mask: int in AI_WEATHERS:
		if weather & mask != 0:
			ai_result = AI_WEATHERS[mask]


func _ai_effect(args: Array[int]) -> void:
	_ai_compare(_effect_of(ai_move), args[0], args[1])


func _ai_stage(args: Array[int]) -> void:
	_ai_compare(mons[_ai_battler(args[0])].stages[args[1]], args[2], args[3])


func _ai_faints(args: Array[int]) -> void:
	if _power_of(ai_move) < 2:
		return
	_ai_forget_damage()
	var damage: int = _ai_estimates(ai_move, ai_slot)
	_ai_if(mons[target].hp <= (maxi(damage, 1) if _ai_test == "+" else damage), args[0])


func _ai_seen_moves() -> Array[int]: # Emerald remembers four moves of each battler, the others eight for each place.
	return mons[target].known_moves.slice(0, 4) if engine == &"emerald" else mons[target >> 1].known_moves


func _ai_has_move(args: Array[int]) -> void:
	var moves: Array[int] = _ai_seen_moves()
	if args[0] == AI_USER_PARTNER and engine == &"emerald" and _ai_test == "+":
		if mons[ai_user ^ 2].hp == 0:
			return
		moves = mons[ai_user ^ 2].moves
	elif args[0] & 1 == AI_USER:
		moves = mons[ai_user].moves
	_ai_if(args[1] in moves, args[2])


func _ai_has_effect(args: Array[int]) -> void: # Before Emerald the answer about the target is always the first command's yes and the second's no.
	var found: bool = false
	if args[0] & 1 == AI_USER:
		found = mons[ai_user].moves.any(func(move: int) -> bool: return move != 0 and _effect_of(move) == args[1])
	elif engine != &"emerald":
		found = true
	else:
		var seen: Array[int] = _ai_seen_moves()
		for slot: int in 4:
			var asked: int = mons[ai_user].moves[slot] if _ai_test == "+" else seen[slot]
			found = found or asked != 0 and _effect_of(seen[slot]) == args[1]
	_ai_if(found, args[2])


func _ai_any_sealed(args: Array[int]) -> void:
	var disable: Gen3Battler.Disable = mons[_ai_battler(args[0])].disable
	_ai_if(args[1] == 0 and disable.disabled_move != 0 or args[1] == 1 and disable.encored_move != 0, args[2])


func _ai_sealed(args: Array[int]) -> void:
	var disable: Gen3Battler.Disable = mons[active].disable
	_ai_if(args[0] == 0 and disable.disabled_move == ai_move or args[0] == 1 and disable.encored_move == ai_move, args[1])


func _ai_flee(_args: Array[int]) -> void:
	ai_state |= AI_DONE | AI_FLEE | AI_DO_NOT_ATTACK


func _ai_watch(_args: Array[int]) -> void:
	ai_state |= AI_DONE | AI_WATCH | AI_DO_NOT_ATTACK


func _ai_safari_flees(args: Array[int]) -> void:
	var rate: int = safari_escape
	if engine == &"firered" and safari_rocks != 0:
		rate = mini(rate * 2, 20)
	elif engine == &"firered" and safari_bait != 0:
		rate = maxi(rate / 4, 1)
	_ai_if(_next() % 100 < rate * 5 & 0xFF, args[0])


func _ai_get_hold_effect(args: Array[int]) -> void: # Emerald takes the remembered effect for an item's number.
	var battler: int = _ai_battler(args[0])
	ai_result = _hold(battler)
	if _ai_guesses(battler):
		ai_result = _history(battler).known_item
		if engine == &"emerald":
			ai_result = int(_item(ai_result)["effect"])


func _ai_get_gender(args: Array[int]) -> void:
	ai_result = AI_GENDERS[_gender(_ai_battler(args[0]))]


func _ai_get_first_turn(args: Array[int]) -> void:
	ai_result = mons[_ai_battler(args[0])].disable.first_turn


func _ai_get_stockpile(args: Array[int]) -> void:
	ai_result = mons[_ai_battler(args[0])].disable.stockpile


func _ai_get_double(_args: Array[int]) -> void:
	ai_result = 1 if _is_double() else 0


func _ai_get_used_item(args: Array[int]) -> void:
	ai_result = mons[_ai_battler(args[0])].used_item & 0xFF


func _ai_get_result_type(_args: Array[int]) -> void:
	ai_result = int(_move(ai_result)["type"])


func _ai_get_result_power(_args: Array[int]) -> void:
	ai_result = _power_of(ai_result)


func _ai_get_result_effect(_args: Array[int]) -> void:
	ai_result = _effect_of(ai_result)


func _ai_get_protects(args: Array[int]) -> void:
	ai_result = mons[_ai_battler(args[0])].disable.protect_uses


func _ai_call(args: Array[int]) -> void:
	ai_stack.push_back(ai_at)
	ai_at = args[0]


func _ai_goto(args: Array[int]) -> void:
	ai_at = args[0]


func _ai_end(_args: Array[int]) -> void:
	if ai_stack.is_empty():
		ai_state |= AI_DONE
	else:
		ai_at = ai_stack.pop_back()


func _ai_level(args: Array[int]) -> void:
	var difference: int = mons[ai_user].level - mons[target].level
	_ai_if(args[0] == 0 and difference > 0 or args[0] == 1 and difference < 0 or args[0] == 2 and difference == 0, args[1])


func _ai_taunted(args: Array[int]) -> void:
	_ai_if(mons[target].disable.taunt_timer != 0, args[0])


func _ai_targets_ally(args: Array[int]) -> void:
	_ai_if(_side(ai_user) == _side(target), args[0])


func _ai_get_is_type(args: Array[int]) -> void:
	ai_result = 1 if mons[_ai_wanted(args[0])].has_type(args[1]) else 0


func _ai_get_has_ability(args: Array[int]) -> void: # 1 for yes, 2 for a foe that may.
	var battler: int = _ai_wanted(args[0])
	var who: Gen3Battler = mons[battler]
	var ability: int = who.ability
	if args[0] in [AI_TARGET, AI_TARGET_PARTNER] and (who.known_ability != 0 or not ability in TRAPPERS):
		var own: Array[int] = [_ability_of(who.species, 0), _ability_of(who.species, 1)]
		ability = own[0] if own[0] != 0 else own[1]
		if who.known_ability != 0:
			ability = who.known_ability
		elif own[0] != 0 and own[1] != 0 and args[1] in own:
			ability = 0
	ai_result = 2 if ability == 0 else int(ability == args[1])


func _ai_flash_fired(args: Array[int]) -> void:
	_ai_if(mons[_ai_wanted(args[0])].flash_fire, args[1])


func _ai_holds(args: Array[int]) -> void: # The cartridge joins the item's two bytes without shifting either.
	var battler: int = _ai_wanted(args[0])
	var held: int = mons[battler].item if _side(battler) == _side(ai_user) else mons[battler].known_item
	_ai_if(args[1] | args[2] == held, args[3])
