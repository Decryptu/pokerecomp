class_name Gen4ScriptBattles
extends Gen4ScriptCommands
## The script commands that begin battles and look at how they ended (`scrcmd_trainer.c`, `encounter.c`), and those
## of a trainer who walks up to the player.

const PRE: int = 0 ## `TRMSG_*`, by turns alone, first and second of a double battle.
const BEFORE: Array[int] = [0, 3, 7]
const AFTER: Array[int] = [2, 5, 9]
const TOO_FEW: Array[int] = [0, 6, 10]
const AGAIN: Array[int] = [17, 18, 19]
const DOUBLES_SCRIPT: int = 5000 ## `SCRIPT_ID_OFFSET_DOUBLE_BATTLES`: the second of a pair has these.
const GIRATINA: int = 0x40 ## `BATTLE_STATUS_GIRATINA`
const GIRATINA_TERRAIN: int = 0x17
const GIRATINA_FORM: int = 1
const COUNTERPART_LEVEL: int = 5
const BIDOOF: int = 399
const MARILL: int = 183
const RATTATA: int = 19
const LESSON_LEVEL: int = 2
const LESSON_BALLS: int = 20
const POKE_BALL: int = 4
const LEADERS: Array[int] = [126, 8] ## `sBattlegroundGymLeaders`: the first and how many.
const STAT_TRAINERS: Array[int] = [141, 5]
const TRIES: int = 8
const VAR_BATTLE_RESULT: int = 0x4013

enum Approach { ONE, PAIR, STRANGERS } ## `APPROACH_TYPE_*`


func _started(setup: Dictionary, always_back: bool = false) -> bool: ## The script goes on when the field is back, or after a defeat in the dark.
	field.run_task(field.battles.fight.bind(setup, always_back))
	return true


# --- Trainers --------------------------------------------------------------------------------------------------

func _trainer() -> int:
	return Gen4FieldSight.trainer_of(host.id)


func _part() -> int: ## 0 fights alone, 1 and 2 are the two of a double battle.
	return 0 if not field.data.trainer(_trainer()).get("double_battle", false) else 1 + int(host.id >= DOUBLES_SCRIPT)


func cmd_get_trainer_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _trainer())
	return false


func cmd_check_is_trainer_double_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _part() != 0)
	return false


func cmd_get_trainer_message_types(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], BEFORE[_part()])
	set_result(values[1], AFTER[_part()])
	set_result(values[2], TOO_FEW[_part()])
	return false


func cmd_get_trainer_rematch_message_types(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], AGAIN[_part()])
	set_result(values[1], PRE)
	set_result(values[2], TOO_FEW[_part()])
	return false


func words_of(trainer: int, kind: int) -> String: ## `Trainer_LoadMessage`, unless a mod has them say something else.
	var own: String = String(field.data.trainer(trainer).get("before" if kind in BEFORE else "after" if kind in AFTER else "", ""))
	if not own.is_empty():
		return own
	var starts: PackedByteArray = field.files.member(&"trtblofs")
	var rows: PackedByteArray = field.files.member(&"trtbl")
	if trainer * 2 + 1 >= starts.size():
		return ""
	for at: int in range(starts.decode_u16(trainer * 2), rows.size() - 3, 4):
		if rows.decode_u16(at) == trainer and rows.decode_u16(at + 2) == kind:
			var texts: PackedStringArray = field.data.gen4_names(&"trainer_messages")
			return texts[at / 4] if at / 4 < texts.size() else ""
	return ""


func cmd_print_trainer_dialogue(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen4ScriptTalk) as Gen4ScriptTalk).say(context, host.fill(words_of(values[0], values[1])), {})


func cmd_play_trainer_encounter_bgm(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var region: int = int(field.header.get("kanto", false))
	put({"kind": "music", "id": field.music.eyes(int(field.data.trainer(values[0]).get("class", 0)), region)})
	return true


func cmd_start_trainer_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var partner: int = state.variable(Gen4FieldFlags.VAR_PARTNER) if state.flag(Gen4FieldFlags.PARTNER) else 0
	return _versus(values[0], values[1], partner, {"can_lose": values.size() > 2 and values[2] != 0}, values.size() > 3 and values[3] != 0)


func cmd_start_tag_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _versus(values[1], values[2], values[0], {}, values.size() > 3 and values[3] != 0)


func cmd_multi_battle(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_tag_battle(context, values)


func cmd_start_dummy_trainer_battle(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _versus(1, 0, 0)


func _versus(first: int, second: int, partner: int, more: Dictionary = {}, theirs_walks: bool = false) -> bool: ## [param theirs_walks]: the partner's or a lone opponent's first Pokémon needs no ball.
	field.encounters.break_chain()
	var setup: Dictionary = Gen4BattleSetup.versus(field.data, field.battles.own(more), first, second, partner)
	if theirs_walks:
		(setup.get_or_add("afoot", {}) as Dictionary)[1 if partner == 0 else 2] = 0
	return _started(setup)


func cmd_start_first_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Diamond's is a wild Pokémon and its level, the others' a trainer.
	if field.family == &"diamond":
		return _meet(values[0], values[1], Gen4BattleSetup.FIRST_BATTLE)
	return _started(Gen4BattleSetup.versus(field.data, field.battles.own({"status": Gen4BattleSetup.FIRST_BATTLE}), values[0]))


func cmd_set_target_trainer_defeated(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_flag(Gen4FieldSight.DEFEATED + host.target.id, true)
	return false


func cmd_go_to_if_target_trainer_defeated(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if Gen4FieldSight.beaten(state, host.target.id):
		context.at = values[0]
		return true
	return false


func cmd_get_rematch_trainer_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], field.seeker.rematch(host.target, values[0]))
	return false


func cmd_get_random_battleground_trainers(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var drawn: Array[int] = [state.random.next() % LEADERS[1]]
	set_result(values[0], LEADERS[0] + drawn[0])
	for index: int in [1, 2]:
		drawn.append(_another(LEADERS[1], drawn))
		set_result(values[index], LEADERS[0] + drawn[index] if drawn[index] < LEADERS[1] else 0)
	var last: int = _another(STAT_TRAINERS[1], [])
	set_result(values[3], STAT_TRAINERS[0] + last if last < STAT_TRAINERS[1] else 0)
	return false


func _another(many: int, taken: Array[int]) -> int: ## `GetRandomBattlegroundGymLeaderID`: [param many] itself is nobody.
	for tried: int in TRIES:
		var one: int = state.random.next() % (many + 1)
		if one == many or tried < TRIES - 1 and one not in taken:
			return one
	return many


# --- A trainer walks up ----------------------------------------------------------------------------------------

func _comer(number: int) -> Gen4FieldApproach:
	return field.approaching[number] if number < field.approaching.size() else null


func cmd_start_approaching_trainer_task(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_comer(values[0]).started = true
	return false


func cmd_check_is_approaching_trainer_task_done(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _comer(values[0]) == null or not _comer(values[0]).started or _comer(values[0]).done())
	return true


func cmd_get_approaching_trainer_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var both: Array[Gen4FieldApproach] = field.approaching
	set_result(values[0], Approach.ONE if both.size() < 2 else (Approach.STRANGERS if both[1].paired else Approach.PAIR))
	return false


func cmd_get_approaching_trainer_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _comer(values[0]).trainer if _comer(values[0]) != null else 0)
	return false


# --- Wild Pokémon ----------------------------------------------------------------------------------------------

func _meet(species: int, level: int, status: int = 0, options: Dictionary = {}, more: Dictionary = {}) -> bool: ## `Encounter_NewVsSpeciesAtLevel`
	if options.get("shiny", false):
		options = {"personality": Gen4Mon.shiny_personality(state.trainer_id, state.random)}
	var own: Dictionary = field.battles.own({"status": status}.merged(more, true))
	field.encounters.break_chain()
	field.encounters.wild.method = &""
	return _started(Gen4BattleSetup.wild(own, field.encounters.wild.create(species, level, options)))


func cmd_start_wild_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _meet(values[0], values[1])


func cmd_rocket_trap_battle(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_wild_battle(context, values)


func cmd_start_legendary_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _meet(values[0], values[1], Gen4BattleSetup.LEGENDARY, {"shiny": values.size() > 2 and values[2] != 0})


func cmd_start_fateful_encounter(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _meet(values[0], values[1], Gen4BattleSetup.LEGENDARY, {"fateful": true})


func cmd_start_giratina_origin_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var status: int = Gen4BattleSetup.LEGENDARY | GIRATINA | Gen4FieldBattles.DISTORTED
	return _meet(values[0], values[1], status, {"form": GIRATINA_FORM}, {"terrain": GIRATINA_TERRAIN})


func cmd_start_honey_tree_battle(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.encounters.break_chain()
	field.run_task(field.encounters.meet_at_tree)
	return true


func cmd_slather_honey_tree(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.honey.spread()
	return false


func cmd_get_honey_tree_status(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.honey.state())
	return false


func cmd_stop_honey_tree_shaking(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "honey_tree", "shakes": 0})
	return false


func cmd_try_headbutt_encounter(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var to: Vector3i = field.player.body.ahead(field.player.body.facing)
	set_result(values[0], field.encounters.shake_tree(to.x, to.z))
	return true


func cmd_start_catching_tutorial(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _started(lesson(RATTATA if field.is_heartgold() else BIDOOF, LESSON_LEVEL), true)


func lesson(species: int, level: int) -> Dictionary: ## `FieldBattleDTO_NewCatchingTutorial`: Lucas, Dawn, Ethan or Lyra shows how.
	var johto: bool = field.is_heartgold()
	var friend: int = MARILL if johto else Gen4ScriptParty.starter_beside(state.variable(Gen4FieldFlags.VAR_STARTER))
	var mine: Dictionary = Gen4Mon.create(field.data, friend, COUNTERPART_LEVEL, state.random, {"no_shiny": true})
	var foe: Dictionary = Gen4Mon.create(field.data, species, level, state.random, {"no_shiny": true})
	var gender: int = state.gender ^ 1
	var names: Gen4ScriptNames = host.helper(Gen4ScriptNames)
	var own: Dictionary = field.battles.own({"player": [mine], "player_name": names.of(&"counterpart", gender), "player_gender": gender, "bag": [[POKE_BALL, LESSON_BALLS]], "afoot": {0: 0} if johto else {}})
	return Gen4BattleSetup.wild(own, foe, &"tutorial")


# --- How it ended ----------------------------------------------------------------------------------------------

func cmd_check_won_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.battles.won())
	return true


func cmd_check_lost_battle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Fled from either side counts too.
	set_result(values[0], field.battles.outcome() not in [Gen4BattleIds.BATTLE_RESULT_WIN, Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON])
	return true


func cmd_check_static_won_or_caught(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Asked of HeartGold's variable instead with 1.
	var how: int = state.variable(VAR_BATTLE_RESULT) if values[1] == 1 else field.battles.outcome()
	set_result(values[0], how not in [Gen4BattleIds.BATTLE_RESULT_WIN, Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON])
	return true


func cmd_check_did_not_capture(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.battles.outcome() != Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON)
	return true


func cmd_lati_caught_check(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_check_did_not_capture(context, values)


func cmd_get_battle_result(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.battles.outcome())
	return true


func cmd_get_static_encounter_outcome(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_get_battle_result(context, values)


func cmd_check_has_two_alive_mons(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.able_mons() >= 2)
	return false


func cmd_black_out_from_battle(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Ends the script: another one waits where the player wakes up.
	context.running = false
	host.after = field.run_task.bind(field.battles.black_out)
	return true


func cmd_black_out_from_battle2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_black_out_from_battle(context, values)
