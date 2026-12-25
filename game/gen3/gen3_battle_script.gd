class_name Gen3BattleScript
extends Gen3BattleAiChoices # The battle script machine: runs the cartridge's scripts a command at a time, with the commands that steer them, speak, show and change HP.

const IDLE_SOUND: Dictionary = {SE_SUPER_EFFECTIVE: "super", SE_NOT_EFFECTIVE: "weak", SE_EFFECTIVE: "normal"}
const UNSTOPPABLE_ANIMATIONS: Array[int] = [B_ANIM_STATS_CHANGE, B_ANIM_SNATCH_MOVE, B_ANIM_SUBSTITUTE_FADE] # Played with the battle scenes off too.
const WEATHER_ANIMATIONS: Array[int] = [B_ANIM_RAIN_CONTINUES, B_ANIM_SUN_CONTINUES, B_ANIM_SANDSTORM_CONTINUES, B_ANIM_HAIL_CONTINUES]
const NO_SHELL_BELL: int = 0xFFFF
const MOST_SHOWN_DAMAGE: int = 10000
const SPREAD_TARGETS: int = MOVE_TARGET_BOTH | MOVE_TARGET_FOES_AND_ALLY | MOVE_TARGET_DEPENDS

var after: int = 0 # Where the script goes on once the running command is done.
var hit_sound: String = "normal"

var _commands: Array = []
var _decoded: Dictionary = {}


func _open(from: GameData, options: Dictionary) -> void:
	super(from, options)
	_commands = Gen3BattleCommands.table(engine)


func _run_script() -> void: # `RunBattleScriptCommands`: a handler that returns true lets the script move on; one that jumped, pushed or waits returns false.
	if not _decoded.has(script_at):
		_decoded[script_at] = _decode(script_at)
	var command: Array = _decoded[script_at]
	var next: int = command[2]
	after = next
	if call(command[0], command[1]):
		script_at = next


func _run_popping() -> void: # `RunBattleScriptCommands_PopCallbacksStack`.
	if action == B_ACTION_TRY_FINISH or action == B_ACTION_FINISHED:
		main = callbacks.pop_back()
	else:
		_run_script()


func _decode(address: int) -> Array:
	if Gen3MoveScripts.has(address):
		return Gen3MoveScripts.decode(address, self, _commands)
	var opcode: int = _rom_byte(address)
	if opcode >= _commands.size():
		push_error("%s: battle script command %02X at 0x%08X does not exist." % [game, opcode, address])
		return [&"_c_end2", [], address + 1]
	var args: Array[int] = []
	var at: int = address + 1
	for size: int in _commands[opcode][1]:
		args.append(_rom_number(at, size))
		at += size
	return [_commands[opcode][0], args, at]


func _memory(address: int, size: int) -> int:
	var value: int = 0
	for at: int in size:
		value |= _cell(address + at) << at * 8
	return value


func _set_memory(address: int, value: int, size: int) -> void:
	for at: int in size:
		_set_cell(address + at, value >> at * 8 & 0xFF)


func _jump(address: int) -> bool:
	script_at = address
	return false


func _jump_if(jumps: bool, address: int) -> bool:
	return _jump(address) if jumps else true


func _enter(name: String) -> bool: # Runs a script and comes back after this command.
	_push(after)
	return _jump(_script(name))


func _interrupt(name: String) -> bool: # Runs a script and comes back to this command.
	_push()
	return _jump(_script(name))


func _go(name: String) -> bool:
	return _jump(_script(name))


func script_named(name: String) -> int: # A `BattleScript_*`, or `effect:n` for the cartridge's own script of a move effect.
	return _script(name) if not name.begins_with(Gen3MoveScripts.OTHER_EFFECT) else _long(_script_base + int(name.trim_prefix(Gen3MoveScripts.OTHER_EFFECT)) * 4)


func say(text: String) -> void: # A mod's own line, which a `waitmessage` holds like the cartridge's.
	_say(text)
	communication[DISPLAY] = 1


func _c_registered(args: Array[int]) -> bool: # A step only a mod's list has.
	Gen3MoveScripts.run(args[0], self)
	return true


func _battler_for(code: int) -> int: # `GetBattlerForBattleScript`.
	match code:
		BS_TARGET:
			return target
		BS_ATTACKER:
			return attacker
		BS_EFFECT_BATTLER:
			return effect_battler
		BS_FAINTED, BS_FAINTED_LINK_MULTIPLE_1:
			return fainted_battler
		BS_SCRIPTING:
			return script_battler
		BS_OPPONENT1:
			return 1
		BS_PLAYER2:
			return 2
		BS_OPPONENT2:
			return 3
	return 0


func _compares(kind: int, left: int, right: int) -> bool:
	match kind:
		CMP_EQUAL:
			return left == right
		CMP_NOT_EQUAL:
			return left != right
		CMP_GREATER_THAN:
			return left > right
		CMP_LESS_THAN:
			return left < right
		CMP_COMMON_BITS:
			return left & right != 0
	return left & right == 0


func _c_idle(_args: Array[int]) -> bool:
	return true


func _c_goto(args: Array[int]) -> bool:
	return _jump(args[0])


func _c_call(args: Array[int]) -> bool:
	_push(after)
	return _jump(args[0])


func _c_return(_args: Array[int]) -> bool:
	_pop()
	return false


func _c_end(_args: Array[int]) -> bool:
	if arena != null and hit_marker & HITMARKER_OBEYS != 0:
		arena.count_move(attacker, move_result, communication[MISS] == B_MSG_PROTECTED, mons[attacker].protect.protected)
	move_result = 0
	return _c_end2([])


func _c_end2(_args: Array[int]) -> bool:
	active = 0
	action = B_ACTION_TRY_FINISH
	return false


func _c_end3(_args: Array[int]) -> bool:
	_pop()
	main = callbacks.pop_back()
	return false


func _c_endselectionscript(_args: Array[int]) -> bool:
	mons[attacker].selection_done = true
	return false


func _c_finishaction(_args: Array[int]) -> bool:
	action = B_ACTION_FINISHED
	return false


func _c_finishturn(_args: Array[int]) -> bool:
	action = B_ACTION_FINISHED
	turn_action = battler_count
	return false


func _c_jumpifbyte(args: Array[int]) -> bool:
	return _jump_if(_compares(args[0], _cell(args[1]), args[2]), args[3])


func _c_jumpifhalfword(args: Array[int]) -> bool:
	return _jump_if(_compares(args[0], _memory(args[1], 2), args[2]), args[3])


func _c_jumpifword(args: Array[int]) -> bool:
	return _jump_if(_compares(args[0], _memory(args[1], 4), args[2]), args[3])


func _same_memory(args: Array[int]) -> bool:
	for at: int in args[2]:
		if _cell(args[0] + at) != _cell(args[1] + at):
			return false
	return true


func _c_jumpifarrayequal(args: Array[int]) -> bool:
	return _jump_if(_same_memory(args), args[3])


func _c_jumpifarraynotequal(args: Array[int]) -> bool:
	return _jump_if(not _same_memory(args), args[3])


func _c_setbyte(args: Array[int]) -> bool:
	_set_cell(args[0], args[1])
	return true


func _c_addbyte(args: Array[int]) -> bool:
	_set_cell(args[0], _cell(args[0]) + args[1] & 0xFF)
	return true


func _c_subbyte(args: Array[int]) -> bool:
	_set_cell(args[0], _cell(args[0]) - args[1] & 0xFF)
	return true


func _c_copyarray(args: Array[int]) -> bool:
	for at: int in args[2]:
		_set_cell(args[0] + at, _cell(args[1] + at))
	return true


func _c_copyarraywithindex(args: Array[int]) -> bool:
	for at: int in args[3]:
		_set_cell(args[0] + at, _cell(args[1] + at + _cell(args[2])))
	return true


func _c_orbyte(args: Array[int]) -> bool:
	_set_cell(args[0], _cell(args[0]) | args[1])
	return true


func _c_orhalfword(args: Array[int]) -> bool:
	_set_memory(args[0], _memory(args[0], 2) | args[1], 2)
	return true


func _c_orword(args: Array[int]) -> bool:
	_set_memory(args[0], _memory(args[0], 4) | args[1], 4)
	return true


func _c_bicbyte(args: Array[int]) -> bool:
	_set_cell(args[0], _cell(args[0]) & ~args[1])
	return true


func _c_bichalfword(args: Array[int]) -> bool:
	_set_memory(args[0], _memory(args[0], 2) & ~args[1], 2)
	return true


func _c_bicword(args: Array[int]) -> bool:
	_set_memory(args[0], _memory(args[0], 4) & ~args[1], 4)
	return true


func _c_setmultihit(args: Array[int]) -> bool:
	multihit_counter = args[0]
	return true


func _c_decrementmultihit(args: Array[int]) -> bool:
	multihit_counter = multihit_counter - 1 & 0xFF
	return _jump_if(multihit_counter != 0, args[0])


func _c_jumpifstatus(args: Array[int]) -> bool:
	var who: Gen3Battler = mons[_battler_for(args[0])]
	return _jump_if(who.status1 & args[1] != 0 and who.hp != 0, args[2])


func _c_jumpifstatus2(args: Array[int]) -> bool:
	var who: Gen3Battler = mons[_battler_for(args[0])]
	return _jump_if(who.status2 & args[1] != 0 and who.hp != 0, args[2])


func _c_jumpifstatus3condition(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var has: bool = mons[active].status3 & args[1] != 0
	return _jump_if(has != (args[2] != 0), args[3])


func _c_jumpifability(args: Array[int]) -> bool:
	var battler: int = _battler_for(args[0])
	if args[0] == BS_ATTACKER_SIDE:
		battler = _ability_on_side(_side(attacker), args[1])
	elif args[0] == BS_NOT_ATTACKER_SIDE:
		battler = _ability_on_side(1 - _side(attacker), args[1])
	elif mons[battler].ability != args[1]:
		battler = -1
	if battler < 0:
		return true
	last_ability = args[1]
	_record_ability(battler, args[1])
	ability_battler = battler
	return _jump(args[2])


func _c_jumpifabilitypresent(args: Array[int]) -> bool:
	return _jump_if(_ability_on_field(args[0]) >= 0, args[1])


func _c_jumpifsideaffecting(args: Array[int]) -> bool:
	return _jump_if(side_statuses[_side(attacker if args[0] == BS_ATTACKER else target)] & args[1] != 0, args[2])


func _c_jumpifstat(args: Array[int]) -> bool:
	return _jump_if(_compares(args[1], mons[_battler_for(args[0])].stages[args[2]], args[3]), args[4])


func _c_jumpiftype(args: Array[int]) -> bool:
	return _jump_if(mons[_battler_for(args[0])].has_type(args[1]), args[2])


func _c_jumpiftype2(args: Array[int]) -> bool:
	return _c_jumpiftype(args)


func _c_jumptocalledmove(args: Array[int]) -> bool:
	current_move = called_move
	if args[0] == 0:
		chosen_move = called_move
	return _jump(_effect_script(current_move))


func _c_printstring(args: Array[int]) -> bool:
	_message(args[0], attacker)
	communication[DISPLAY] = 1
	return true


func _c_printfromtable(args: Array[int]) -> bool:
	return _c_printstring([_rom_number(args[0] + communication[CHOOSER] * 2, 2)])


func _c_printselectionstring(args: Array[int]) -> bool: # `CONTROLLER_PRINTSTRINGPLAYERONLY`.
	return not _known(attacker) or _c_printstring(args)


func _c_printselectionstringfromtable(args: Array[int]) -> bool:
	return not _known(attacker) or _c_printfromtable(args)


func _c_waitmessage(args: Array[int]) -> bool:
	if communication[DISPLAY] != 0:
		_emit("pause", {"frames": args[0]})
	communication[DISPLAY] = 0
	return true


func _c_pause(args: Array[int]) -> bool:
	_emit("pause", {"frames": args[0]})
	return true


func _c_playse(args: Array[int]) -> bool:
	active = attacker
	_emit("sound", {"id": args[0]})
	return true


func _c_fanfare(args: Array[int]) -> bool:
	active = attacker
	_emit("fanfare", {"id": args[0]})
	return true


func _c_playfaintcry(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_emit("cry", {"battler": active, "species": mons[active].species, "mode": "faint"})
	return true


func _c_dofaintanimation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_emit("faint", {"battler": active})
	return true


func _c_makevisible(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_set_hidden(active, false)
	return true


func _c_trainerslidein(args: Array[int]) -> bool:
	return _slide_trainer(args[0], true)


func _c_trainerslideout(args: Array[int]) -> bool:
	return _slide_trainer(args[0], false)


func _slide_trainer(position: int, enters: bool) -> bool:
	active = position if engine == &"emerald" else mini(position, OPPONENT)
	_emit("trainer_slide", {"side": _side(active), "trainer": active >> 1, "in": enters})
	return true


func _c_drawpartystatussummary(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_emit("party_summary", {"side": _side(active), "states": _party_states(active), "shown": true})
	return true


func _c_hidepartystatussummary(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	_emit("party_summary", {"side": _side(active), "states": _party_states(active), "shown": false})
	return true


func _party_states(battler: int) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in _party(battler):
		if row.is_empty() or bool(row["egg"]):
			out.append("empty")
		elif not _row_alive(row):
			out.append("fainted")
		else:
			out.append("status" if int(row["status"]) != 0 else "ok")
	return out


func _c_attackanimation(_args: Array[int]) -> bool:
	var needed: bool = current_move == MOVE_TRANSFORM or current_move == MOVE_SUBSTITUTE
	if hit_marker & HITMARKER_NO_ANIMATIONS != 0 and not needed:
		anim_turn += 1
		anim_targets_hit += 1
		return true
	if int(_move(current_move)["target"]) & SPREAD_TARGETS != 0 and anim_targets_hit != 0:
		return true
	if move_result & MOVE_RESULT_NO_EFFECT == 0:
		active = attacker
		_animate_move()
		anim_turn += 1
		anim_targets_hit += 1
	return true


func _animate_move() -> void: # A Pokémon behind a substitute steps out for its own move.
	var from: Gen3Battler = mons[attacker]
	var steps_out: bool = from.status2 & STATUS2_SUBSTITUTE != 0 and current_move != MOVE_SUBSTITUTE
	if steps_out:
		_emit("substitute", {"battler": attacker, "shown": false, "behind": true})
	_emit("move_animation", {"attacker": attacker, "target": target, "move": current_move, "turn": anim_turn, "power": move_power, "damage": move_damage,
		"friendship": from.friendship, "weather": weather if _weather_works() else 0, "hits": multihit_counter})
	if steps_out or current_move == MOVE_SUBSTITUTE:
		_emit("substitute", {"battler": attacker, "shown": true, "behind": true})
	if current_move == MOVE_TRANSFORM and from.transformed_species != 0:
		_emit("transform", {"battler": attacker, "species": from.transformed_species, "personality": from.disable.transformed_personality})


func _c_playanimation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	return _play_animation(args[1], _memory(args[2], 2) if args[2] != 0 else 0)


func _c_playanimation_var(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	return _play_animation(_cell(args[1]), _memory(args[2], 2) if args[2] != 0 else 0)


func _play_animation(id: int, argument: int) -> bool:
	var unveils: bool = engine == &"firered" and id == B_ANIM_SILPH_SCOPED
	var always: bool = id in UNSTOPPABLE_ANIMATIONS or unveils
	if not always and (hit_marker & HITMARKER_NO_ANIMATIONS != 0 or mons[active].status3 & STATUS3_SEMI_INVULNERABLE != 0 and not id in WEATHER_ANIMATIONS):
		return true
	_animate(active, id, argument)
	if unveils:
		veiled = false
		_rename(active, String(data.species(mons[active].species)["name"]))
	return true


func _rename(battler: int, nickname: String) -> void:
	_row(battler)["nickname"] = nickname
	mons[battler].nickname = nickname


func _animate(battler: int, id: int, argument: int = 0) -> void:
	_emit("animation", {"attacker": battler, "target": battler, "id": id, "argument": argument, "chooser": communication[CHOOSER]})
	if id == B_ANIM_SUBSTITUTE_FADE:
		_emit("substitute", {"battler": battler, "shown": false, "behind": false})


func _shows_status() -> bool:
	return mons[active].status3 & STATUS3_SEMI_INVULNERABLE == 0 and mons[active].disable.substitute_hp == 0 and hit_marker & HITMARKER_NO_ANIMATIONS == 0


func _animate_status(status: int, volatile: bool) -> bool:
	if _shows_status():
		_emit("status_animation", {"battler": active, "status": status, "volatile": volatile})
	return true


func _c_statusanimation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	return _animate_status(mons[active].status1, false)


func _c_status2animation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	return _animate_status(mons[active].status2 & args[1], true)


func _c_chosenstatusanimation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	return _animate_status(args[2], args[1] != 0)


func _c_updatestatusicon(args: Array[int]) -> bool:
	if args[0] != BS_ATTACKER_WITH_PARTNER:
		active = _battler_for(args[0])
		_show_status(active)
		return true
	active = attacker
	_show_status(attacker)
	if _is_double():
		_show_status(mons[attacker].partner())
	return true


func _c_effectivenesssound(_args: Array[int]) -> bool:
	active = target
	if move_result & (MOVE_RESULT_MISSED | MOVE_RESULT_DOESNT_AFFECT_FOE | MOVE_RESULT_FAILED) == 0:
		hit_sound = "super" if move_result & MOVE_RESULT_SUPER_EFFECTIVE != 0 else ("weak" if move_result & MOVE_RESULT_NOT_VERY_EFFECTIVE != 0 else "normal")
	return true


func _c_hitanimation(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var behind: bool = hit_marker & HITMARKER_IGNORE_SUBSTITUTE != 0 and mons[active].status2 & STATUS2_SUBSTITUTE != 0 and mons[active].disable.substitute_hp != 0
	if move_result & MOVE_RESULT_NO_EFFECT == 0 and not behind:
		_emit("hit", {"battler": active, "effect": hit_sound})
	hit_sound = "normal"
	return true


func _shielded(battler: int) -> bool:
	return mons[battler].status2 & STATUS2_SUBSTITUTE != 0 and mons[battler].disable.substitute_hp != 0 and hit_marker & HITMARKER_IGNORE_SUBSTITUTE == 0


func _c_healthbarupdate(args: Array[int]) -> bool:
	if move_result & MOVE_RESULT_NO_EFFECT != 0:
		return true
	active = _battler_for(args[0])
	if _shielded(active):
		_message(STRINGID_SUBSTITUTEDAMAGED, active)
		return true
	var from: int = mons[active].hp
	var to: int = clampi(from - move_damage, 0, mons[active].max_hp())
	if _side(active) == PLAYER and move_damage > 0:
		results["hurt"] = 1
	_emit("hp", {"battler": active, "from": from, "to": to, "max": mons[active].max_hp()})
	return true


func _c_healthbar_update(args: Array[int]) -> bool:
	return _c_healthbarupdate(args)


func _c_datahpupdate(args: Array[int]) -> bool:
	active = _battler_for(args[0])
	var to: Gen3Battler = mons[active]
	if move_result & MOVE_RESULT_NO_EFFECT != 0:
		to.special.shell_bell_damage = NO_SHELL_BELL if to.special.shell_bell_damage == 0 else to.special.shell_bell_damage
		return true
	if _shielded(active):
		return _damage_substitute(to)
	hit_marker &= ~HITMARKER_IGNORE_SUBSTITUTE
	if move_damage < 0:
		_set_hp(active, mini(to.hp - move_damage, to.max_hp()))
	else:
		_take_damage(to, attacker if args[0] == BS_TARGET else target)
	hit_marker &= ~HITMARKER_PASSIVE_HP_UPDATE
	return true


func _damage_substitute(to: Gen3Battler) -> bool:
	hp_dealt = mini(to.disable.substitute_hp, move_damage)
	if to.special.shell_bell_damage == 0:
		to.special.shell_bell_damage = hp_dealt
	to.disable.substitute_hp -= hp_dealt
	return true if to.disable.substitute_hp != 0 else _enter("SubstituteFade")


func _take_damage(to: Gen3Battler, from: int) -> void:
	if hit_marker & HITMARKER_IGNORE_BIDE != 0:
		hit_marker &= ~HITMARKER_IGNORE_BIDE
	else:
		to.bide_damage += move_damage
		to.bide_target = from
	hp_dealt = mini(to.hp, move_damage)
	_set_hp(to.index, to.hp - hp_dealt)
	if hit_marker & HITMARKER_PASSIVE_HP_UPDATE != 0:
		return
	if to.special.shell_bell_damage == 0:
		to.special.shell_bell_damage = hp_dealt
	var type: int = dynamic_type & 0x3F if dynamic_type != 0 and dynamic_type & F_DYNAMIC_TYPE_IGNORE_PHYSICALITY == 0 else int(_move(current_move)["type"])
	if not _physical(type):
		to.protect.special_damage = hp_dealt
		to.special.special_damage = hp_dealt
		to.protect.special_battler = from
		to.special.special_battler = from
	elif current_move != MOVE_PAIN_SPLIT:
		to.protect.physical_damage = hp_dealt
		to.special.physical_damage = hp_dealt
		to.protect.physical_battler = from
		to.special.physical_battler = from


func _c_hpthresholds(args: Array[int]) -> bool: # How the trainer speaks to the Pokémon it sends out, by the foe's HP.
	if _is_double():
		return true
	active = _battler_for(args[0])
	var foe: Gen3Battler = mons[active ^ 1]
	var percent: int = maxi(1, foe.hp * 100 / maxi(1, foe.max_hp()))
	if percent > 69 or foe.hp == 0:
		hp_scale = 0
	else:
		hp_scale = 1 if percent > 39 else (2 if percent > 9 else 3)
	return true


func _c_hpthresholds2(args: Array[int]) -> bool: # And to the one it calls back, by what the foe lost meanwhile.
	if _is_double():
		return true
	active = _battler_for(args[0])
	var foe: Gen3Battler = mons[active ^ 1]
	var before: int = hp_on_switch_out[_side(foe.index)] & 0xFF
	if foe.hp >= before:
		hp_scale = 0
	else:
		var percent: int = (before - foe.hp) * 100 / before
		hp_scale = 1 if percent <= 29 else (2 if percent <= 69 else 3)
	return true


func _ask_yes_no() -> int: # -1 while the question stands, then 1 for yes.
	if reply.is_empty():
		_ask({"kind": "yes_no", "text": last_message})
		return -1
	var yes: int = 1 if bool(reply.get("yes", false)) else 0
	reply = {}
	return yes


func _c_yesnobox(_args: Array[int]) -> bool:
	var yes: int = _ask_yes_no()
	if yes < 0:
		return false
	communication[CURSOR] = 1 - yes
	return true
