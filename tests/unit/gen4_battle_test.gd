class_name Gen4BattleTest
extends GutTest # What the battle's tests share: a cartridge with a handful of scripts, two sides and dice that always fall the same.

const TACKLE: int = 1
const QUICK_ATTACK: int = 2
const EMBER: int = 3 # Special, and a burn may follow.
const EARTHQUAKE: int = 4 # On everyone beside its user.
const LEFTOVERS: int = 10
const DRACO_PLATE: int = 11 # Raises the power of Dragon moves in a cartridge that numbers it as Diamond does.
const POKE_BALL: int = 4
const BURN_EFFECT: int = 1
const BURN_SCRIPT: int = 290
const BURN_NOTE: int = 1200
const OPCODE_SET: int = 7 # Numbers only the scripts speak.
const OPCODE_FLAG_ON: int = 10
const BATTLEMON_STATUS: int = 52
const MOVE_SUBSCRIPT_PTR_BURN: int = 3
const HELD: Dictionary = {LEFTOVERS: [Gen4BattleIds.HOLD_EFFECT_HP_RESTORE_GRADUAL, 10], DRACO_PLATE: [Gen4BattleIds.HOLD_EFFECT_ARCEUS_DRAGON, 20]}


class Dice:
	extends Gen3Random

	var queue: Array[int] = []

	func next() -> int: # 32001: hits, never critical, full damage and no side effect.
		return queue.pop_front() if not queue.is_empty() else 32001


class Cartridge:
	extends GameData

	var members: Dictionary = {}
	var files: Gen4Files

	func gen4_files() -> Gen4Files:
		if files == null:
			files = Gen4Files.from_members(members)
		return files

	func species(number: int) -> Dictionary:
		return {"name": "MON%d" % number, "growth_rate": 0, "abilities": [1, 0], "types": [0, 0] if number == 1 else [11, 11], "gender_ratio": 255, "friendship": 70,
			"catch_rate": 255, "base_exp": 70, "stats": {"hp": 50, "attack": 50, "defense": 50, "speed": 50, "sp_attack": 50, "sp_defense": 50}, "ev_yield": {"speed": 1},
			"learnset": [{"level": 1, "move": TACKLE}, {"level": 51, "move": EMBER}] if number == 1 else [], "tmhm": [], "items": [LEFTOVERS, DRACO_PLATE], "safari_flee_rate": 0}

	func evolutions(number: int) -> Array:
		return [{"method": Gen4Mon.Evolve.LEVEL, "parameter": 51, "target": 2}] if number == 1 else []

	func move(number: int) -> Dictionary:
		return {"name": "MOVE%d" % number, "effect": BURN_EFFECT if number == EMBER else 0, "class": int(number == EMBER), "power": 40, "type": 10 if number == EMBER else 0, "accuracy": 100,
			"pp": 10, "effect_chance": 10 if number == EMBER else 0, "target": Gen4BattleIds.RANGE_ALL_ADJACENT if number == EARTHQUAKE else 0, "priority": int(number == QUICK_ATTACK), "flags": 0}

	func item(number: int) -> Dictionary:
		return {"name": "ITEM%d" % number, "hold_effect": HELD.get(number, [0, 0])[0], "hold_effect_parameter": HELD.get(number, [0, 0])[1], "battle_pocket": int(number == POKE_BALL)}

	func trainer(_number: int) -> Dictionary:
		return {}

	func gen4_names(_bank: StringName) -> PackedStringArray: # Every line is its own number, then what fills its first two gaps.
		var out := PackedStringArray()
		for entry: int in 1500:
			out.append("%d {STRVAR_1 1,0,0} {STRVAR_1 1,1,0}" % entry)
		return out


static func code(lines: Array, id: StringName = &"platinum") -> PackedByteArray: # `[command, operands...]` as the cartridge writes them.
	var last: int = Gen4BattleScript.SHARED if id == &"diamond" else Gen4BattleScript.COMMANDS.size() + (Gen4BattleScript.JOHTO.size() if id == &"heartgold" else 0)
	var out := PackedInt32Array()
	for line: Array in lines:
		out.append(last if line[0] == &"end" else Gen4BattleScript.COMMANDS.find(line[0]))
		for word: int in line.slice(1):
			out.append(word)
	return out.to_byte_array()


static func _scripts(id: StringName, count: int, own: Dictionary, others: Array) -> Array:
	var out: Array = []
	for index: int in count:
		out.append(code(own.get(index, others), id))
	return out


static func frames() -> Array[PackedByteArray]: # Of any window: eighteen empty tiles each.
	var tiles := PackedByteArray()
	tiles.resize(0x30 + 32 * 18)
	tiles.encode_u32(0x28, 32 * 18)
	var out: Array[PackedByteArray] = []
	out.resize(50)
	out.fill(tiles)
	return out


static func _growth() -> PackedByteArray: # A cube of the level.
	var out := PackedInt32Array()
	for level: int in 101:
		out.append(level * level * level if level > 1 else 0)
	return out.to_byte_array()


func cartridge(id: StringName = &"platinum") -> Cartridge:
	var hurt: int = Gen4BattleIds.BTLSCR_MSG_TEMP
	var sent: int = Gen4BattleIds.BTLSCR_SWITCHED_MON
	var enter: Array = [[&"switch_and_update_mon", sent], [&"pokemon_send_out", sent], [&"wait"], [&"health_box_slide_in", sent], [&"wait"], [&"end"]]
	var sub: Dictionary = {
		Gen4BattleIds.SUB_START_ENCOUNTER: [[&"set_pokemon_encounter", Gen4BattleIds.BTLSCR_ENEMY], [&"play_encounter_animation"], [&"wait"],
			[&"pokemon_send_out", Gen4BattleIds.BTLSCR_PLAYER], [&"wait"], [&"health_box_slide_in", Gen4BattleIds.BTLSCR_ALL_BATTLERS], [&"wait"], [&"end"]],
		Gen4BattleIds.SUB_USE_MOVE: [[&"print_attack_message"], [&"wait"], [&"play_move_animation", Gen4BattleIds.BTLSCR_ATTACKER], [&"wait"], [&"end"]],
		Gen4BattleIds.SUB_UPDATE_HP: [[&"play_move_hit_sound", hurt], [&"flicker_mon", hurt], [&"wait"], [&"update_health_bar", hurt], [&"wait"], [&"update_health_bar_value", hurt],
			[&"try_faint_mon", hurt], [&"end"]],
		Gen4BattleIds.SUB_FAINT_CHECK_DESTINY_BOND: [[&"play_faint_animation"], [&"wait"], [&"end"]],
		Gen4BattleIds.SUB_GRANT_EXP: [[&"calc_exp_gain", 4], [&"start_get_exp_task"], [&"wait_get_exp_task"], [&"dummy2a", -4], [&"end"]],
		Gen4BattleIds.SUB_SWITCH_POKEMON: [[&"recall_pokemon", sent], [&"wait"]] + enter,
		Gen4BattleIds.SUB_REPLACE_FAINTED: [[&"show_party"], [&"wait_mon_selection"]] + enter,
		Gen4BattleIds.SUB_SHOW_PARTY_LIST: [[&"show_party"], [&"wait_mon_selection"]] + enter,
		Gen4BattleIds.SUB_ESCAPE: [[&"update_var", OPCODE_FLAG_ON, Gen4BattleIds.BTLVAR_RESULT_MASK, Gen4BattleIds.BATTLE_RESULT_PLAYER_FLED], [&"end"]],
		Gen4BattleIds.SUB_THROW_POKEBALL: [[&"start_catch_mon_task", 0], [&"wait_catch_mon_task"], [&"end"]],
		BURN_SCRIPT: [[&"update_mon_data", OPCODE_SET, Gen4BattleIds.BTLSCR_SIDE_EFFECT_MON, BATTLEMON_STATUS, Gen4BattleIds.MON_CONDITION_BURN],
			[&"print_message", BURN_NOTE, Gen4BattleIds.TAG_NICKNAME, Gen4BattleIds.BTLSCR_SIDE_EFFECT_MON], [&"wait"], [&"end"]],
	}
	var burn: int = Gen4BattleIds.MOVE_SIDE_EFFECT_TO_DEFENDER | MOVE_SUBSCRIPT_PTR_BURN
	var hit: Array = [[&"calc_crit"], [&"calc_damage"], [&"end"]]
	var side_effects := PackedInt32Array()
	side_effects.resize(160)
	side_effects[MOVE_SUBSCRIPT_PTR_BURN] = BURN_SCRIPT
	var out := Cartridge.new()
	out.id = id
	out.members = {
		&"sub_seq": _scripts(id, 300, sub, [[&"end"]]), &"waza_seq": _scripts(id, 470, {}, [[&"go_to_effect_script"]]),
		&"be_seq": _scripts(id, 280, {BURN_EFFECT: [[&"update_var", OPCODE_SET, Gen4BattleIds.BTLVAR_SIDE_EFFECT_FLAGS_INDIRECT, burn]] + hit}, hit),
		&"table/type_chart": [PackedByteArray([10, 11, 5, 10, 12, 20, 0xFE, 0xFE, 0, 0, 7, 0, 0xFF, 0xFF, 0])], &"table/side_effect_scripts": [side_effects.to_byte_array()],
		&"growtbl": [_growth()], &"tr_ai_seq": [_ai_words([])], &"table/trainer_ai": [_ai_words([])],
	}
	return out


static func _ai_words(first: Array) -> PackedByteArray: # What the first flag thinks, as words; the others think nothing.
	var out := PackedInt32Array()
	for flag: int in 32:
		out.append(33 if flag == 0 else 32)
	out.append(Gen4BattleAiCommands.AI_COMMANDS.find([&"end"]))
	for word: int in first:
		out.append(word)
	out.append(out[32])
	return out.to_byte_array()


static func fighter(more: Dictionary = {}) -> Dictionary: # Level 50 and a hundred of everything, or what [param more] says.
	return {"species": 1, "form": 0, "nickname": "OWN", "egg": false, "personality": 0, "ot_id": 1, "ot_name": "P", "ot_gender": 0, "exp": 125000, "level": 50, "friendship": 70, "item": 0,
		"ivs": [0, 0, 0, 0, 0, 0], "evs": [0, 0, 0, 0, 0, 0], "ability_num": 0, "ability": 1, "ball": 4, "language": 2, "pokerus": 0, "status": 0, "hp": 100,
		"stats": [100, 100, 100, 100, 100, 100], "moves": [TACKLE, QUICK_ATTACK, EMBER], "pp": [10, 10, 10], "pp_ups": [0, 0, 0]}.merged(more, true)


static func foe(more: Dictionary = {}) -> Dictionary:
	return fighter({"nickname": "FOE", "ot_id": 2, "moves": [TACKLE], "pp": [10], "pp_ups": [0]}.merged(more, true))


func battle(own: Array, foes: Array, more: Dictionary = {}, data: Cartridge = null) -> Gen4Battle:
	var setup: Dictionary = {"type": 0, "player": own, "enemy": foes, "player_name": "P", "ot_id": 1, "badges": 255, "money": 0, "random": Dice.new(), "language": 2}
	return Gen4Battle.new(cartridge() if data == null else data, setup.merged(more, true))


func started(own: Array, foes: Array, more: Dictionary = {}, data: Cartridge = null) -> Gen4Battle:
	var out: Gen4Battle = battle(own, foes, more, data)
	out.run()
	return out


func turn(given: Gen4Battle, slot: int = 0) -> Array[Dictionary]:
	given.answer({"action": "fight"})
	given.run()
	given.answer({"slot": slot, "target": 1})
	return given.run()


func answered(given: Gen4Battle, first: Dictionary) -> Array[Dictionary]: # Answers [param first], then refuses whatever else is asked.
	given.answer(first)
	var out: Array[Dictionary] = given.run()
	for question: int in 10:
		if given.finished or given.request["kind"] == "action":
			break
		given.answer({})
		out.append_array(given.run())
	return out


static func kinds(rows: Array[Dictionary]) -> Array: # Of those that show something, or wait for it.
	return rows.filter(func(row: Dictionary) -> bool: return not row.has("silent")).map(func(row: Dictionary) -> String: return row["kind"])


static func losses(rows: Array[Dictionary]) -> Array: # Every bar that moves, as `[battler, points lost]`.
	return rows.filter(func(row: Dictionary) -> bool: return row["kind"] == "hp").map(func(row: Dictionary) -> Array: return [row["battler"], int(row["from"]) - int(row["to"])])
