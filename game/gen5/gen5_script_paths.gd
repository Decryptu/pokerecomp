class_name Gen5ScriptPaths
extends Gen4ScriptPaths
## The same walk through Unova's scripts, whose commands are told as Generation 4's where they do the same. What a script pushes to compare it is one
## row with the jump that follows it.

const TOLD: int = 6 ## Of a row of [constant TOLD_IF]: `[&"value", number]`, `[&"flag", id]`, `[&"var", id]`, or a comparison, `[operation, one, other]`.
const TOLD_IF: String = "told_if"
const FLAG: int = 16 ## What is known of a var, next to [enum PokeScriptPaths.Mark]: it is 1 while this flag is on.
const RESERVED: String = "reserved"
const ZONES_OWN: int = 2000 ## Below it, a script is its zone's own.
const FLOOR_ROW: int = 10 ## Bytes of a lift's floor.
const NO_FLOOR: int = 0xFFFF
const CAUGHT: int = 1 ## What `dex_get_count` counts.
const SAME: Dictionary[String, Array] = { ## Generation 4's name, and which operands it has, in its order.
	"var_set_value": ["set_var_from_value"], "var_set": ["set_var_from_var"], "var_copy": ["set_var_from_var"], "var_add": ["add_var"],
	"var_subtract": ["sub_var"],
	"var_compare_value": ["compare_var_to_value"], "var_compare": ["compare_var_to_var"], "jump": ["go_to"], "jump_if": ["go_to_if"], "end_script": ["end"],
	"call_script": ["call_common_script"], "start_script": ["call_common_script"], "flag_set": ["set_flag"], "flag_clear": ["clear_flag"],
	"item_add": ["add_item"],
	"item_check_space": ["can_fit_item"], "money_sub": ["remove_money"], "trainer_card_add_badge": ["give_badge"], "party_add": ["give_pokemon", 1, 3, 0],
	"party_add_ex": ["give_pokemon", 1, 3, 0], "party_add_n_mon": ["give_pokemon", 1, 2, 0], "party_add_egg": ["give_egg", 1, 2, 0],
	"call_wild_battle": ["start_wild_battle"],
	"call_wild_battle_ex": ["start_wild_battle"], "call_friendly_shop_buy": ["poke_mart_specialties"], "field_trade_start": ["init_npc_trade"],
	"call_game_clear": ["set_game_completed"], "actor_command_exec": ["apply_movement"], "call_trainer_battle": ["start_trainer_battle"],
	"actor_set_tile": ["set_position"], "obj_init_warp_tile": ["set_warp_event_pos", 0, 1, 3], "map_change_core": ["warp", 0, 4, 1, 3],
	"map_change_warp": ["warp", 0, 3, 1, 2],
	"map_change_warp_pad": ["warp", 0, 3, 1, 2], "map_change_fake": ["warp", 0, 3, 1, 2], "map_change_quicksand": ["warp", 0, 0, 1, 2],
	"field_set_next_zone": ["warp", 0, 1, 2, 4], "word_item_name": ["buffer_item_name"], "word_item_name_ex": ["buffer_item_name"],
	"word_item_name_with_article": ["buffer_item_name"], "word_mon_species": ["buffer_species_name_from_var"],
	"word_mon_species_with_article": ["buffer_species_name_from_var"], "cry_play": ["play_cry"],
}
const LASTING: Array[String] = [
	"obj_init_npc_tile", "actor_walk_route", "dex_give_national", "call_diving", "elevator_set_table_ptr", "map_change_rail", "map_change_warp_rail",
	"reserve_script", "call_league_lift_warp", "hidden_hollow_call_warp_in",
]
const PUSHES: Dictionary[String, StringName] = {"push": &"value", "push_value": &"var", "push_flag": &"flag"}
const ASKS_ITEM: Array[String] = ["item_check_amount", "item_get_count"]
const NINTENDOS: Array[String] = [
	"mystery_gifts", "dream_world_items", "memory_link_check_flag", "memory_link_get_var", "is_one_shot_dr_obtained", "is_one_shot_dr_obtained_02_f2",
]

var _family: StringName
var _zones: Dictionary[int, int] ## `scr_seq` member to a zone whose own it is.
var _game: StringName


func _init(files: Gen4Files, game: StringName, zones: Dictionary[int, int]) -> void:
	_files = files
	_game = game
	_family = Gen5Layout.family(game)
	_zones = zones
	_talked = Gen5ScriptHost.TALKED
	_last = 0x8000 + Gen5ScriptHost.LOCALS - 1
	_runs.assign(Gen5ActorAction.LATER + Gen4ObjectAction.RUNS)


func flag(id: int, map: Vector2i) -> String:
	return "e:%d" % id if id >= Gen5ScriptHost.ZONE_FLAGS else "e:%d@%d.%d" % [id, map.x, map.y]


func variable(id: int, map: Vector2i) -> String:
	return "v:%d" % id if id >= VARS_START + Gen5ScriptHost.ZONE_VARS else "v:%d@%d.%d" % [id, map.x, map.y]


func _located(script: int, header: Dictionary) -> PackedInt32Array:
	return Gen5Script.located(_files, script, header)


func _target(command: Array) -> int:
	if command[COMMAND] == "call_common_script" and command[VALUES][0] < ZONES_OWN:
		return address(command[VALUES][0], {"scripts": int(command[AT]) >> OFFSET_BITS})
	return super(command)


func _read(at: int) -> Array:
	var base: int = at & ~((1 << OFFSET_BITS) - 1)
	var bytes: PackedByteArray = member(at >> OFFSET_BITS)
	var language: Gen5Script = Gen5Script.of(_family, _zones.get(at >> OFFSET_BITS, -1))
	var from: int = at - base
	var values := PackedInt32Array()
	var stack: Array = [] # What the script has pushed since the last row.
	while from >= 0 and from + 2 <= bytes.size():
		var opcode: int = bytes.decode_u16(from)
		if opcode >= language.names.size() or language.names[opcode] == "-":
			return []
		var next: int = language.operands(bytes, from + 2, opcode, values)
		if next < 0:
			return []
		var name: String = language.names[opcode]
		if name == "jump_if" and values[0] == Gen5ScriptContext.LAST_CONDITION:
			return [TOLD_IF, PackedInt32Array([values[1] + base]), base + next, at, "o", [1, 0], stack.back() if not stack.is_empty() else []]
		if not _push(stack, name, values):
			var told: Array = _tell(name, values, language.kinds(opcode, 0), bytes)
			if not told.is_empty():
				return _row_of(told, base, base + next, base + from)
		from = next
	return []


static func _push(stack: Array, name: String, values: PackedInt32Array) -> bool: ## Whether that is all the command does.
	if PUSHES.has(name):
		stack.append([PUSHES[name], values[0]] if name != "push_value" or values[0] >= VARS_START else [&"value", values[0]])
	elif name == "discard":
		stack.pop_back()
	elif name.begins_with("stack_"):
		var other: Variant = stack.pop_back()
		var one: Variant = stack.pop_back()
		stack.append([values[0], one, other] if name == "stack_compare" and one != null else [])
	else:
		return false
	return true


func _row_of(told: Array, base: int, next: int, at: int) -> Array:
	var values: PackedInt32Array = told[1]
	var kinds: String = told[2]
	for index: int in mini(kinds.length(), values.size()):
		if kinds[index] == "o":
			values[index] += base
	return [told[0], values, next, at, kinds, told[3]]


## A command as Generation 4 has it, `[name, values, kinds, places]`; empty for one that nobody asks about.
func _tell(name: String, values: PackedInt32Array, kinds: String, bytes: PackedByteArray) -> Array:
	match name:
		"map_change_rail", "map_change_warp_rail":
			var to: Vector2i = Gen5WorldGround.on_rail(values[1], values[2])
			return ["warp", PackedInt32Array([values[0], 0, to.x, to.y]), "hhhh", [0, 1]]
		"elevator_set_table_ptr": return ["floors", _floors(bytes, values[0]), "", [0, 1]]
		"flag_set", "flag_clear" when values[0] >= VARS_START:
			return ["set_flag_from_var" if name == "flag_set" else "clear_flag_var", values.duplicate(), kinds, [0, 1]]
	var row: Array = SAME.get(name, [name])
	if row.size() > 1:
		var order: Array = row.slice(1)
		var told: String = "".join(order.map(func(place: int) -> String: return kinds[place]))
		return [row[0], PackedInt32Array(order.map(func(place: int) -> int: return values[place])), told, order]
	return [row[0], values.duplicate(), kinds, [0, 1]] if name in LASTING or _matters(row[0], kinds, values) else []


static func _floors(bytes: PackedByteArray, at: int) -> PackedInt32Array: ## Zone and square of each floor of a lift.
	var out := PackedInt32Array()
	while at + FLOOR_ROW <= bytes.size() and bytes.decode_u16(at) != NO_FLOOR:
		out.append_array([bytes.decode_u16(at + 2), bytes.decode_u16(at + 4), bytes.decode_u16(at + 8)])
		at += FLOOR_ROW
	return out


func _survey_row(command: Array, out: Dictionary, pending: Array[int]) -> void:
	if command[COMMAND] == TOLD_IF:
		pending.append_array([command[VALUES][0], command[NEXT]])
		return
	out["deeds"] = out["deeds"] or command[COMMAND] in LASTING or command[COMMAND] == "floors"
	super(command, out, pending)


func _step(node: int) -> void:
	var command: Array = row(_nodes[node][0])
	if command[COMMAND] != TOLD_IF:
		super(node)
		return
	for holds: bool in [true, false]:
		var then: Dictionary = _holding(_entries[node], command[TOLD], holds)
		if not then.is_empty():
			_reach(command[NEXT] if holds else command[VALUES][0], _nodes[node][1], then, node)


func _holding(now: Dictionary, told: Array, holds: bool) -> Dictionary: ## What is certain once that came out so; empty where it cannot.
	if told.is_empty() or told[0] is StringName:
		return _fork(now)
	if told[0] in [Gen5ScriptFlow.Compare.EITHER, Gen5ScriptFlow.Compare.BOTH]:
		var first: Dictionary = _holding(now, told[1], holds)
		if (told[0] == Gen5ScriptFlow.Compare.BOTH) == holds:
			return _holding(first, told[2], holds) if not first.is_empty() else {}
		var second: Dictionary = _holding(now, told[2], holds)
		return second if first.is_empty() else first if second.is_empty() else _fork(now)
	var outcomes: Array = OUTCOMES[told[0]] if holds else [0, 1, 2].filter(func(outcome: int) -> bool: return outcome not in OUTCOMES[told[0]])
	var one: Array = _plain(now, told[1])
	var other: Array = _plain(now, told[2])
	if one.is_empty() or other.is_empty() or one[0] is int or other[0] is int:
		return _fork(now)
	if one[0] == &"value":
		if other[0] == &"value":
			return _fork(now) if _compare(one[1], other[1]) in outcomes else {}
		return _held(now, other, one[1], outcomes.map(func(outcome: int) -> int: return 2 - outcome))
	return _held(now, one, other[1], outcomes) if other[0] == &"value" else _fork(now)


func _plain(now: Dictionary, told: Array) -> Array: ## A var whose value is known is that value.
	if told.is_empty() or told[0] is int or told[0] != &"var":
		return told
	var about: Dictionary = (now["v"] as Dictionary).get(told[1], {})
	return [&"value", about[Mark.VALUE]] if about.has(Mark.VALUE) else [&"flag", about[FLAG]] if about.has(FLAG) else told


func _held(now: Dictionary, asked: Array, against: int, outcomes: Array) -> Dictionary:
	if asked[0] == &"flag":
		return _past_flag(_fork(now), asked[1], [0, 1].filter(func(on: int) -> bool: return _compare(on, against) in outcomes))
	return _past(now.merged({"k": [&"var", asked[1], against]}, true), outcomes)


func _run(command: Array, now: Dictionary) -> void:
	var values: PackedInt32Array = command[VALUES]
	var vars: Dictionary = now["v"]
	super(command, now)
	match command[COMMAND]:
		"flag_get":
			vars[values[1]] = {FLAG: value_of(vars, values[0])} if value_of(vars, values[0]) > 0 else {}
		"actor_get_spawn_flag":
			vars[values[1]] = {Mark.VALUE: int(_root["flag"]), Mark.AT: -1} if _root.has("flag") and value_of(vars, values[0]) == int(_root["object"]) else {}
		"game_get_version": vars[values[0]] = {Mark.VALUE: Gen5ScriptProgress.VERSIONS[_game], Mark.AT: -1}
		"reserve_script": now[RESERVED] = values[0]


func _meet(held: Dictionary, other: Dictionary) -> bool:
	var changed: bool = super(held, other)
	if held.get(RESERVED, 0) != other.get(RESERVED, 0) and held.has(RESERVED):
		held.erase(RESERVED)
		return true
	return changed


func _meaning(name: String, values: PackedInt32Array, vars: Dictionary) -> String:
	if name in ASKS_ITEM:
		return "i:%d" % value_of(vars, values[0]) if value_of(vars, values[0]) > 0 else ""
	match name:
		"trainer_card_has_badge": return "f:%d" % value_of(vars, values[1]) if value_of(vars, values[1]) >= 0 else ""
		"trainer_card_get_badge_count": return BADGES
		"dex_get_count": return "owned" if values[0] == CAUGHT else ""
		"dex_have_national": return "e:%d" % NATIONAL
	return "x:1" if name in NINTENDOS else ""
