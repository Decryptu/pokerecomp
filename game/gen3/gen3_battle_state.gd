class_name Gen3BattleState
extends Gen3BattleIds # Every global of `battle.h` one battle needs, the cartridge tables it reads and the script's view of RAM.

enum Type { # `BATTLE_TYPE_*` as Emerald numbers them; FireRed's own bits sit from GHOST and above 31.
	DOUBLE = 1, LINK = 2, IS_MASTER = 4, TRAINER = 8, FIRST_BATTLE = 0x10, LINK_IN_BATTLE = 0x20, MULTI = 0x40, SAFARI = 0x80, BATTLE_TOWER = 0x100,
	WALLY_TUTORIAL = 0x200, OLD_MAN_TUTORIAL = 0x200, ROAMER = 0x400, EREADER_TRAINER = 0x800, KYOGRE_GROUDON = 0x1000, LEGENDARY = 0x2000, REGI = 0x4000,
	TWO_OPPONENTS = 0x8000, DOME = 0x10000, PALACE = 0x20000, ARENA = 0x40000, FACTORY = 0x80000, PIKE = 0x100000, PYRAMID = 0x200000, INGAME_PARTNER = 0x400000, SECRET_BASE = 0x8000000, GHOST = 0x10000000, POKEDUDE = 0x100000000, WILD_SCRIPTED = 0x200000000,
	LEGENDARY_FRLG = 0x400000000, TRAINER_TOWER = 0x800000000, GHOST_UNVEILED = 0x1000000000,
}
const FIRERED_TYPES: Dictionary = {Type.GHOST_UNVEILED: 0x2000, Type.GHOST: 0x8000, Type.POKEDUDE: 0x10000, Type.WILD_SCRIPTED: 0x20000, Type.LEGENDARY_FRLG: 0x40000, Type.TRAINER_TOWER: 0x80000}
const FRONTIER: int = Type.BATTLE_TOWER | Type.DOME | Type.PALACE | Type.ARENA | Type.FACTORY | Type.PIKE | Type.PYRAMID
const PLAYER: int = 0
const OPPONENT: int = 1
const BATTLERS: int = 4
const PARTY_SIZE: int = 6
const PARTNER_START: int = 3 # A partner's three Pokémon follow the player's three.
const ROM_BASE: int = 0x08000000
const COMMUNICATION: int = 8
const BADGE_ATTACK: int = 1 # The badges' order, by what `CalculateBaseDamage` and `GetWhoStrikesFirst` give for them.
const CURSOR: int = 1 # `gBattleCommunication` indexes.
const EFFECT_BYTE: int = 3
const CONFIRMED: int = 4
const CHOOSER: int = 5
const MISS: int = 6
const DISPLAY: int = 7
const BIDE_TURN: int = 0x100 # One turn of each counter kept inside the status words.
const UPROAR_TURN: int = 0x10
const LOCK_CONFUSE_TURN: int = 0x400
const WRAPPED_TURN: int = 0x2000
const TOXIC_TURN: int = 0x100
const ALWAYS_HITS_TURN: int = 8
const YAWN_TURN: int = 0x800


class SideTimers: # `struct SideTimer`.
	extends RefCounted
	var reflect_timer: int = 0
	var reflect_battler: int = 0
	var light_screen_timer: int = 0
	var light_screen_battler: int = 0
	var mist_timer: int = 0
	var mist_battler: int = 0
	var safeguard_timer: int = 0
	var safeguard_battler: int = 0
	var follow_me_timer: int = 0
	var follow_me_target: int = 0
	var spikes: int = 0


var data: GameData
var game: StringName = &""
var engine: StringName = &"emerald"
var column: int = 2
var setup: Dictionary = {}
var random: Gen3Random
var bag: Gen3Bag
var map_section: int = 0
var trainer_items: Array[int] = [] # What the trainer still carries, 0 where one was used.

var events: Array[Dictionary] = []
var request: Dictionary = {}
var reply: Dictionary = {}
var finished: bool = false
var results: Dictionary = {"money": 0, "exp": 0, "evolutions": [], "caught": {}, "to_box": false, "seen": {}, "money_lost": 0, "fought": [0, 0], "last_move": 0, "hurt": 0, "lost": 0, "healed": 0, "counted": []}

var parties: Array = [[], []]
var mons: Array[Gen3Battler] = []
var sides: Array[SideTimers] = [SideTimers.new(), SideTimers.new()]
var side_statuses: Array[int] = [0, 0]
var knocked_off: Array[int] = [0, 0]

var type_flags: int = 0
var arena: Gen3ArenaJudge = null # The Battle Arena's referee, where there is one.
var veiled: bool = false # The foe is still the Pokémon Tower's GHOST.
var environment: int = 0
var weather: int = 0
var weather_duration: int = 0
var hit_marker: int = 0
var move_result: int = 0
var battle_outcome: int = 0
var move_damage: int = 0
var hp_dealt: int = 0
var crit_multiplier: int = 1
var dynamic_power: int = 0
var dynamic_type: int = 0
var trainer_a: int = 0
var trainer_b: int = 0
var facility_ai: int = -1 # The AI's scripts where the Battle Factory chooses them.
var house: Dictionary = {} # What a facility's own floor changes: the odds to `run` by, and what Pickup `finds` with its `finds_odds`.
var partner_trainer: int = 0
var safari_balls: int = 30

var battler_count: int = 2
var attacker: int = 0
var target: int = 0
var active: int = 0
var effect_battler: int = 0
var fainted_battler: int = 0
var potential_item_battler: int = 0
var absent: int = 0
var absent_at_start: int = 0
var turn_order: Array[int] = [0, 1, 2, 3]
var action_order: Array[int] = [0, 0, 0, 0]
var turn_action: int = 0
var action: int = 0
var random_turn: int = 0
var turns: int = 0

var current_move: int = 0
var chosen_move: int = 0
var called_move: int = 0
var move_slot: int = 0
var chosen_slot: int = 0
var last_item: int = 0
var last_ability: int = 0
var multihit_counter: int = 0
var payday_money: int = 0
var money_multiplier: int = 1
var last_used_moves: Array[int] = [0, 0]
var hp_on_switch_out: Array[int] = [0, 0]

var communication: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var turn_effects_state: int = 0
var turn_effects_battler: int = 0
var turn_counters_state: int = 0
var turn_side: int = 0
var wish_perish_state: int = 0
var wish_perish_battler: int = 0
var faint_state: int = 0
var faint_battler: int = 0
var focus_punch_battler: int = 0
var canceler_state: int = 0
var switch_in_abilities: int = 0
var switch_in_items: int = 0
var overworld_weather_done: bool = false
var synchronize_effect: int = 0

var sent_in: Array[int] = [0, 0]
var given_exp: int = 0
var exp_getter: int = 0
var exp_battler: int = 0
var exp_sent_in: int = 0
var exp_value: int = 0
var exp_share_value: int = 0
var levelled: int = 0
var wild_victory: bool = false
var old_stats: Array = []
var level_reached: bool = false
var exp_bystander: float = 0.0 # What a mod gives those who neither fought nor hold an Exp. Share, of a fighter's part.
var exp_aside: bool = false # The Pokémon being paid is one of those.
var catch_pay: int = 0 # 1 while a mod has a caught Pokémon pay as a beaten one, 2 once it has.

var run_tries: int = 0
var safari_near: int = 0
var safari_blocks: int = 0
var safari_rocks: int = 0
var safari_bait: int = 0
var safari_catch: int = 0
var safari_escape: int = 0

var pain_split_hp: int = 0
var bide_damage: int = 0
var multihit_text: Array[int] = [0, 0, 0, 0, 0, 0]
var damage_multiplier: int = 1
var two_turn_text: int = 0
var anim_arg_1: int = 0
var anim_arg_2: int = 0
var triple_kick_power: int = 0
var moveend_state: int = 0
var ability_battler: int = 0
var multihit_effect: int = 0
var script_battler: int = 0
var anim_turn: int = 0
var anim_targets_hit: int = 0
var stat_changer: int = 0
var stat_anim_played: int = 0
var exp_state: int = 0
var battle_style: int = 0
var level_box_state: int = 0
var learn_state: int = 0
var learn_index: int = 0 # `sLearningMoveTableID`, over the moves of the level just reached.
var move_to_learn: int = 0

var script_at: int = 0 # `gBattlescriptCurrInstr`, a ROM address.
var script_stack: Array[int] = []
var callbacks: Array[StringName] = []
var main: StringName = &"_begin" # `gBattleMainFunc`.
var form_change: int = 0
var hidden: int = 0 # A bit for each battler whose picture is out of sight: under ground, under water or in the air.
var tutorial_flags: int = 0 # What Oak has said so far in FireRed's first battle, `BtlCtrl_OakOldMan_TestState2Flag`.
var intimidate_battler: int = 0

var _assets: Gen3Assets
var _script_bytes := PackedByteArray()
var _script_base: int = 0
var _id_bytes := PackedByteArray()
var _id_base: int = 0
var _cells: Dictionary = {}
var _move_rows: Dictionary = {}
var _item_rows: Dictionary = {}


func _open(from: GameData, options: Dictionary) -> void:
	data = from
	game = from.id
	engine = Gen3FieldInput.ENGINES[from.id]
	column = Gen3BattleAssets.ENGINES.find(engine)
	setup = options
	random = options.get("random", null) if options.get("random", null) != null else Gen3Random.new()
	bag = options.get("bag", null)
	map_section = int(options.get("map_section", 0))
	environment = int(options.get("environment", 0))
	type_flags = int(options.get("flags", 0))
	arena = Gen3ArenaJudge.new() if _is(Type.ARENA) else null
	battle_style = int((options.get("options", {}) as Dictionary).get("style", 0))
	_assets = from.gen3_assets(&"battle")
	_script_bytes = _assets.bytes("scripts")
	_script_base = ROM_BASE + _assets.base("scripts")
	_id_bytes = _assets.bytes("string_ids")
	_id_base = ROM_BASE + _assets.base("string_ids")
	for name: String in Gen3BattleAssets.RAM:
		var row: Array = Gen3BattleAssets.RAM[name]
		for at: int in int(row[0]) * int(row[1]):
			_cells[int(row[2 + column]) + at] = [StringName(name), at / int(row[0]) if int(row[1]) > 1 else -1, at % int(row[0]) * 8]
	for index: int in BATTLERS:
		mons.append(Gen3Battler.create(index))


func _rom_byte(address: int) -> int: # From the scripts or from the lists of message ids they pick from.
	var at: int = address - _script_base
	if at >= 0 and at < _script_bytes.size():
		return _script_bytes[at]
	at = address - _id_base
	if at >= 0 and at < _id_bytes.size():
		return _id_bytes[at]
	push_error("A battle script reads 0x%08X, which no table names." % address)
	return 0


func _table(name: String, at: int) -> int:
	return _assets.bytes(name)[at]


func _table_word(name: String, at: int) -> int:
	return _assets.bytes(name).decode_u16(at * 2)


func _script(name: String) -> int: # A `BattleScript_*` as a ROM address.
	var at: int = int(Gen3BattleAssets.SCRIPTS[name][column])
	if at == 0:
		push_error("%s has no BattleScript_%s." % [engine, name])
	return _script_base + at


func _script_table(name: String, index: int) -> int:
	return _long(_script_base + int(Gen3BattleAssets.SCRIPT_TABLES[name][column]) + index * 4)


func _effect_script(move: int) -> int:
	var effect: int = int(_move(move)["effect"])
	var written: int = Gen3MoveScripts.address(effect)
	return written if written != 0 else _long(_script_base + effect * 4)


func _long(address: int) -> int:
	return _script_bytes.decode_u32(address - _script_base)


func _cell(address: int) -> int:
	var cell: Array = _cells.get(address, [])
	if cell.is_empty():
		return _rom_byte(address)
	if cell[0] == &"type_flags":
		return _cart_type_flags() >> int(cell[2]) & 0xFF
	var value: Variant = get(cell[0])
	return (int(value[cell[1]]) if int(cell[1]) >= 0 else int(value)) >> int(cell[2]) & 0xFF


func _set_cell(address: int, byte: int) -> void:
	var cell: Array = _cells.get(address, [])
	if cell.is_empty():
		push_error("A battle script writes to 0x%08X, which no table names." % address)
		return
	var shift: int = int(cell[2])
	if int(cell[1]) >= 0:
		var list: Variant = get(cell[0])
		list[cell[1]] = int(list[cell[1]]) & ~(0xFF << shift) | byte << shift
	else:
		set(cell[0], int(get(cell[0])) & 0xFFFFFFFF & ~(0xFF << shift) | byte << shift)
	if cell[0] == &"move_damage" or cell[0] == &"hp_dealt" or cell[0] == &"bide_damage":
		set(cell[0], _signed(int(get(cell[0]))))


func _signed(value: int) -> int:
	return value - 0x100000000 if value & 0x80000000 != 0 else value


func _cart_type_flags() -> int:
	if engine != &"firered":
		return type_flags & 0xFFFFFFFF
	var out: int = type_flags & 0x5FFF
	for flag: int in FIRERED_TYPES:
		out |= int(FIRERED_TYPES[flag]) if type_flags & flag != 0 else 0
	return out


func _is(flag: int) -> bool:
	return type_flags & flag != 0


func _is_double() -> bool:
	return type_flags & Type.DOUBLE != 0


func _next() -> int:
	return random.next()


func _move(number: int) -> Dictionary: # `gBattleMoves[number]`, its numbers as ints.
	if not _move_rows.has(number):
		var row: Dictionary = data.move(number)
		var out: Dictionary = {}
		for key: String in ["effect", "power", "type", "accuracy", "pp", "effect_chance", "target", "priority", "flags"]:
			out[key] = int(row.get(key, 0))
		var past: PackedByteArray = _assets.bytes("no_move")
		if number == MOVE_UNAVAILABLE and not past.is_empty():
			out.merge({"effect": past[0], "power": past[1], "type": past[2]}, true)
		_move_rows[number] = out
	return _move_rows[number]


func _effect_of(number: int) -> int:
	return int(_move(number)["effect"])


func _power_of(number: int) -> int:
	return int(_move(number)["power"])


func _item(number: int) -> Dictionary:
	if not _item_rows.has(number):
		var row: Dictionary = data.item(number)
		_item_rows[number] = {"effect": int(row.get("hold_effect", 0)), "parameter": int(row.get("hold_effect_parameter", 0)), "pocket": Gen3Bag.number_of_pocket(data.id, row.get("pocket", 0)),
			"secondary": int(row.get("secondary_id", 0)), "battle_usage": int(row.get("battle_usage", 0)), "type": int(row.get("type", 0))}
	return _item_rows[number]


func _hold(battler: int) -> int:
	return int(_item(mons[battler].item)["effect"])


func _hold_parameter(battler: int) -> int:
	return int(_item(mons[battler].item)["parameter"])


func _move_type() -> int: # `GET_MOVE_TYPE(gCurrentMove)`.
	return dynamic_type & 0x3F if dynamic_type != 0 else int(_move(current_move)["type"])


func _bit(battler: int) -> int:
	return 1 << battler


func _side(battler: int) -> int:
	return battler & 1


func _gone(battler: int) -> bool:
	return absent & _bit(battler) != 0


func _faint_marker(battler: int) -> int:
	return HITMARKER_FAINTED << battler


func _party(battler: int) -> Array:
	return parties[_side(battler)]


func _row(battler: int) -> Dictionary: # The party row a battler came from.
	return parties[_side(battler)][mons[battler].party_index]


func _row_alive(row: Dictionary) -> bool: # A row that can still be sent out.
	return not row.is_empty() and int(row["hp"]) != 0 and not bool(row["egg"]) and (arena == null or not arena.has_lost(row))


func _species_info(species: int) -> Dictionary:
	return data.species(species)


func _types_of(species: int) -> Array[int]:
	var types: Array = _species_info(species).get("types", [0, 0])
	return [int(types[0]), int(types[1])]


func _ability_of(species: int, number: int) -> int:
	return int((_species_info(species).get("abilities", [0, 0]) as Array)[number])


func _gender(battler: int) -> int:
	return Gen3Mon.gender_of(data, mons[battler].species, mons[battler].personality)


func _emit(kind: String, fields: Dictionary = {}) -> void:
	fields["kind"] = kind
	events.append(fields)


func _throw_out(battler: int, fields: Dictionary = {}) -> void: # `SendOutMonAnimation`, which leaves the target on whoever came out.
	target = battler
	_emit("send_out", fields.merged({"battler": battler, "mon": mon(battler)}))


func _ask(fields: Dictionary) -> void:
	reply = {}
	request = fields


func _set_hp(battler: int, value: int) -> void: # `REQUEST_HP_BATTLE`.
	mons[battler].hp = value
	_row(battler)["hp"] = value


func _set_status(battler: int, status: int) -> void: # `REQUEST_STATUS_BATTLE`.
	mons[battler].status1 = status
	_store_status(battler)


func _store_status(battler: int) -> void: # The screen hears of it from `updatestatusicon`, once the script has said so.
	_row(battler)["status"] = mons[battler].status1


func _show_balls() -> void: # The Safari Zone's box, in the place of a Pokémon's.
	_emit("healthbox", {"battler": 0, "mon": {"battler": 0, "safari_balls": safari_balls}})


func _show_status(battler: int) -> void:
	if battler == 0 and _is(Type.SAFARI):
		_show_balls()
	elif not _gone(battler):
		_emit("status", {"battler": battler, "status": mons[battler].status1})


func _set_hidden(battler: int, now: bool) -> void:
	if (hidden & _bit(battler) != 0) != now:
		hidden ^= _bit(battler)
		_emit("invisible", {"battler": battler, "hidden": now})


func _set_item(battler: int, item: int) -> void: # `REQUEST_HELDITEM_BATTLE`.
	mons[battler].item = item
	_row(battler)["item"] = item


func _store_pp(battler: int, slot: int) -> void: # `REQUEST_PPMOVE1_BATTLE`, for a move that is the party row's own.
	var row: Dictionary = _row(battler)
	if slot < (row["pp"] as Array).size():
		row["pp"][slot] = mons[battler].pp[slot]


func _max_pp(battler: int, slot: int) -> int:
	return Gen3Mon.max_pp(data, mons[battler].moves[slot], mons[battler].pp_ups[slot])


func _in_frontier() -> bool: # Emerald's rules for its Battle Frontier, which Ruby's Battle Tower does without.
	return engine == &"emerald" and type_flags & FRONTIER != 0


func _keeps_items() -> bool: # The battles whose thefts would be permanent for the player: none here is linked, so the towers, and the secret bases Ruby tells by the opponent.
	return type_flags & (Type.EREADER_TRAINER | FRONTIER | Type.LINK | Type.SECRET_BASE | Type.TRAINER_TOWER) != 0


func _weather_works() -> bool: # `WEATHER_HAS_EFFECT`.
	return _ability_on_field(ABILITY_CLOUD_NINE) < 0 and _ability_on_field(ABILITY_AIR_LOCK) < 0


func _weather_is(mask: int) -> bool:
	return weather & mask != 0 and _weather_works()


func _ability_on_field(ability: int) -> int: # `ABILITYEFFECT_CHECK_ON_FIELD`; the battler, or -1.
	for battler: int in battler_count:
		if mons[battler].ability == ability and mons[battler].hp != 0:
			return battler
	return -1


func _ability_on_side(side: int, ability: int, except: int = -1) -> int: # `CHECK_OTHER_SIDE` and `CHECK_BATTLER_SIDE`; the last that has it, or -1.
	var found: int = -1
	for battler: int in battler_count:
		if _side(battler) == side and battler != except and mons[battler].ability == ability:
			found = battler
			last_ability = ability
	return found


func _ability_elsewhere(battler: int, ability: int) -> int: # `CHECK_FIELD_EXCEPT_BATTLER`; FireRed names the first across the field before the last beside.
	var found: int = -1
	if engine == &"firered":
		for other: int in battler_count:
			if _side(other) != _side(battler) and mons[other].ability == ability:
				last_ability = ability
				return other
	for other: int in battler_count:
		if other != battler and mons[other].ability == ability:
			found = other
			last_ability = ability
	return found


func _push(address: int = script_at) -> void: # `BattleScriptPush`, or `BattleScriptPushCursor`: a command that has not advanced yet runs again on return.
	script_stack.push_back(address)


func _pop() -> void:
	script_at = script_stack.pop_back() if not script_stack.is_empty() else _script("FinishAction")


func _detour(name: String) -> void: # Pushes the cursor and jumps.
	_push()
	script_at = _script(name)


func _execute(address: int) -> void: # `BattleScriptExecute`.
	script_at = address
	callbacks.push_back(main)
	main = &"_run_popping"
	action = 0


func _push_and_call(name: String) -> void: # `BattleScriptPushCursorAndCallback`.
	_detour(name)
	callbacks.push_back(main)
	main = &"_run_script"


func _by_turn_order(battler: int) -> int: # Where a battler acts this turn.
	for at: int in battler_count:
		if turn_order[at] == battler:
			return at
	return battler_count


func _known(battler: int) -> bool: # Whose controller asks the player.
	return _side(battler) == PLAYER and not (battler == 2 and type_flags & Type.INGAME_PARTNER != 0) and type_flags & (Type.WALLY_TUTORIAL | Type.POKEDUDE) == 0


func _knows_battlers(side: int) -> Array[int]:
	var out: Array[int] = []
	for battler: int in battler_count:
		if _side(battler) == side:
			out.append(battler)
	return out


func mon(battler: int) -> Dictionary: # The read-only snapshot the screen draws from.
	var from: Gen3Battler = mons[battler]
	if from.species == 0:
		return {}
	var row: Dictionary = _row(battler)
	var experience: int = int(row.get("exp", from.experience))
	var own: int = int(row.get("species", from.species))
	var level: int = int(row.get("level", from.level))
	var max_pps: Array[int] = [0, 0, 0, 0]
	for slot: int in 4:
		max_pps[slot] = _max_pp(battler, slot)
	return {"battler": battler, "party_index": from.party_index, "species": from.species, "nickname": from.nickname, "level": from.level, "hp": from.hp, "max_hp": from.max_hp(),
		"status": from.status1, "gender": Gen3Mon.gender_of(data, own, int(row.get("personality", 0))), "personality": from.personality, "ot_id": from.ot_id,
		"moves": from.moves.duplicate(), "pp": from.pp.duplicate(), "max_pp": max_pps, "types": from.types.duplicate(), "ability": from.ability, "item": from.item,
		"stages": from.stages.duplicate(), "substitute": from.status2 & STATUS2_SUBSTITUTE != 0, "transformed": from.transformed_species, "exp": experience,
		"exp_floor": Gen3Mon.exp_for_level(data, own, level), "exp_next": Gen3Mon.exp_for_level(data, own, mini(level + 1, Gen3Mon.MAX_LEVEL)),
		"caught": _is_caught(own), "veiled": veiled and _side(battler) == OPPONENT, "default_name": from.nickname == String(data.species(own).get("name", ""))}


func _is_caught(species: int) -> bool: # The tutorials' healthboxes do not say.
	if type_flags & (Type.WALLY_TUTORIAL | Type.POKEDUDE) != 0:
		return false
	var caught: Variant = setup.get("caught", null)
	return caught is Callable and (caught as Callable).is_valid() and bool((caught as Callable).call(species))
