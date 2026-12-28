class_name Gen4ScriptPaths
extends PokeScriptPaths
## Every path through the scripts a Generation 4 map can start, for [Gen4WorldCatalog] to read what they hand out
## and set. A script's address is its `scr_seq` member over [constant OFFSET_BITS] of offset in it. Only the
## commands that decide a path, tell of a flag or variable or do something lasting are nodes of the walk.

const OFFSET_BITS: int = 17
const RESULT: int = 0x800C
const TALKED: int = 0x800D
const LAST_SPECIAL: int = 0x800D
const DEPTH: int = 8
const LOST := Vector2i.MAX ## Where someone stands whom each path walked another way.
const CHOICES: int = 12 ## The most values a var is followed with at once.
const NATIONAL: int = 0x10000 ## Stands for the National Pokédex among the flags, which has none.
const DEX_ENABLE: int = 1 ## What `get_set_national_dex_enabled` is asked to do.
const BADGES: String = "badges" ## A count of them, among what a variable can mean.

const COMMAND: int = 0 ## A row's parts.
const VALUES: int = 1
const NEXT: int = 2
const AT: int = 3
const KINDS: int = 4
const PLACES: int = 5 ## Where a Pokémon and its level stand among the operands, for a command with others before them.

const OUTCOMES: Array[Array] = [[0], [1], [2], [0, 1], [1, 2], [0, 2]] ## The comparisons that meet a condition: less, equal, more.
const TURNS: Array[String] = ["end", "return", "return_common_script", "go_to", "call", "call_common_script", "call_std", "go_to_if", "call_if", "go_to_if_target_trainer_defeated"]
const TELLS: Array[String] = [
	"compare_var_to_value", "compare_var_to_var", "check_flag", "check_trainer_flag", "set_var_from_value", "set_var_from_var", "add_var", "sub_var", "can_fit_item",
]
const DEEDS: Array[String] = [
	"set_flag", "clear_flag", "set_flag_from_var", "clear_flag_var", "add_item", "give_pokemon", "give_mon", "give_egg", "give_togepi_egg", "give_badge", "start_legendary_battle", "start_wild_battle",
	"start_fateful_encounter", "start_giratina_origin_battle", "rocket_trap_battle", "poke_mart_common", "poke_mart_specialties", "init_npc_trade", "remove_object", "set_object_event_pos", "set_position",
	"set_warp_event_pos", "set_special_location", "warp", "set_game_completed", "clear_game", "hall_of_fame_credits", "get_set_national_dex_enabled", "start_choose_starter_scene", "get_game_corner_prize_data", "play_boat_cutscene",
	"start_trainer_battle", "apply_movement", "init_turnback_cave",
]
## What else in a script spells out what it hands over: the field, and the operand that has it.
const MONEY: Array[String] = ["remove_money", "remove_money2"]
const COINS: Array[String] = ["subtract_coins_from_value", "subtract_coins_from_var", "take_athlete_points", "remove_battle_points"]
const NAMING: Dictionary[String, Array] = {
	"buffer_item_name": ["item", 1], "buffer_item_name_with_article": ["item", 1], "buffer_item_name_plural": ["item", 1], "play_cry": ["species", 0], "buffer_species_name_from_var": ["species", 1],
	"draw_pokemon_preview": ["species", 0], "set_species_seen": ["species", 0],
}
## The menus write their answer to a variable named by a plain number.
const ANSWERS: Dictionary[String, int] = {
	"show_yes_no_menu": 0, "get_menu_choice": 0, "get_signpost_input": 0, "init_global_text_menu": 4, "init_local_text_menu": 4, "init_global_text_list_menu": 4, "init_local_text_list_menu": 4, "wait_time": 1,
}

var _files: Gen4Files
var _decoder: NdsScript
var _version: int
var _bytes: Dictionary[int, PackedByteArray] = {}
var _rows: Dictionary[int, Array] = {}
var _surveys: Dictionary[int, Dictionary] = {}
var _entries: Dictionary = {} ## The walk's nodes to what is certain there.
var _nodes: Dictionary = {}
var _queue: Array = []
var _stacks: Array = []
var _stack_ids: Dictionary = {}
var _talked: int = TALKED
var _last: int = LAST_SPECIAL
var _runs: Array[Array] = Gen4ObjectAction.RUNS


func _init(files: Gen4Files, game: StringName) -> void:
	_files = files
	_version = Gen4ScriptFlow.VERSIONS.get(game, 0)
	_decoder = Gen4Script.of(Gen4Layout.family(game))


func flag(id: int, map: Vector2i) -> String:
	return "e:%d" % id if id >= Gen4FieldFlags.LOCAL_FLAGS else "e:%d@%d.%d" % [id, map.x, map.y]


func variable(id: int, map: Vector2i) -> String:
	return "v:%d" % id if id >= Gen4FieldFlags.LOCAL_VARS[1] else "v:%d@%d.%d" % [id, map.x, map.y]


## Where a script number starts, or -1.
func address(script: int, header: Dictionary) -> int:
	var place: PackedInt32Array = _located(script, header)
	var entries: PackedInt32Array = Gen4Script.entries(member(place[0]))
	return place[0] << OFFSET_BITS | entries[place[2]] if place[2] < entries.size() else -1


func _located(script: int, header: Dictionary) -> PackedInt32Array:
	return (_decoder as Gen4Script).located(script, header)


func member(number: int) -> PackedByteArray:
	if not _bytes.has(number):
		_bytes[number] = _files.member(&"scr_seq", number)
	return _bytes[number]


## The command at [param at], or the first after it that matters, as `[name, values, next, at]`; empty past the end.
func row(at: int) -> Array:
	if not _rows.has(at):
		_rows[at] = _read(at)
	return _rows[at]


func _read(at: int) -> Array:
	var base: int = at & ~((1 << OFFSET_BITS) - 1)
	var bytes: PackedByteArray = member(at >> OFFSET_BITS)
	var from: int = at - base
	var values := PackedInt32Array()
	while from >= 0 and from + 2 <= bytes.size():
		var opcode: int = bytes.decode_u16(from)
		if opcode >= _decoder.names.size():
			return []
		var next: int = _decoder.operands(bytes, from + 2, opcode, values)
		if next < 0:
			return []
		var name: String = _decoder.names[opcode]
		if _matters(name, _decoder.layouts[opcode], values):
			var kinds: String = _decoder.kinds(opcode, values[0] if not values.is_empty() else 0)
			for index: int in kinds.length():
				if kinds[index] == "o":
					values[index] += base
			return [name, values, base + next, base + from, kinds]
		from = next
	return []


static func _matters(name: String, layout: String, values: PackedInt32Array) -> bool:
	if NAMING.has(name):
		return values[NAMING[name][1]] < VARS_START
	return name == "apply_movement" or moves_ground(name) or name in MONEY or name in COINS or layout.contains("d") or ANSWERS.has(name) or TURNS.has(name) or TELLS.has(name) or DEEDS.has(name)


static func moves_ground(name: String) -> bool: ## Whether it sets up what moves on a map: lifts, switches, ice.
	return name.begins_with("init_persisted_map_features") or name.ends_with("_gym_init")


## What running [param at] can come to: `deeds` whether it does anything lasting, `ends` whether it can end the
## script that calls it, `writes` the script's own variables it touches.
func survey(at: int) -> Dictionary:
	if _surveys.has(at):
		return _surveys[at]
	var out: Dictionary = {"deeds": false, "ends": false, "writes": {}}
	_surveys[at] = out
	var seen: Dictionary = {}
	var pending: Array[int] = [at]
	while not pending.is_empty():
		var command: Array = row(pending.pop_back())
		if command.is_empty() or seen.has(command[AT]):
			continue
		seen[command[AT]] = true
		_survey_row(command, out, pending)
	return out


func _survey_row(command: Array, out: Dictionary, pending: Array[int]) -> void:
	var values: PackedInt32Array = command[VALUES]
	match command[COMMAND]:
		"end": out["ends"] = true
		"return", "return_common_script": pass
		"go_to": pending.append(values[0])
		"go_to_if": pending.append_array([values[1], command[NEXT]])
		"go_to_if_target_trainer_defeated": pending.append_array([values[0], command[NEXT]])
		"call", "call_if", "call_common_script", "call_std":
			var common: bool = command[COMMAND] in ["call_common_script", "call_std"]
			var inside: Dictionary = survey(_target(command))
			out["deeds"] = out["deeds"] or inside["deeds"]
			out["ends"] = out["ends"] or inside["ends"] and not common
			(out["writes"] as Dictionary).merge(inside["writes"])
			pending.append(command[NEXT])
		_:
			for id: int in written(command):
				if id >= SPECIAL_VARS:
					out["writes"][id] = true
				else:
					out["deeds"] = true
			out["deeds"] = out["deeds"] or DEEDS.has(command[COMMAND]) or moves_ground(command[COMMAND]) or command[COMMAND] in MONEY or command[COMMAND] in COINS
			pending.append(command[NEXT])


func _target(command: Array) -> int: ## Of a call.
	var values: PackedInt32Array = command[VALUES]
	if command[COMMAND] in ["call_common_script", "call_std"]:
		return address(values[0], {})
	return values[-1]


## The variables a command writes.
func written(command: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var values: PackedInt32Array = command[VALUES]
	if command[COMMAND] in ["compare_var_to_value", "compare_var_to_var"]:
		return out
	if ANSWERS.has(command[COMMAND]):
		return PackedInt32Array([values[ANSWERS[command[COMMAND]]]])
	var kinds: String = command[KINDS]
	for index: int in kinds.length():
		if kinds[index] == "d" and values[index] >= VARS_START and values[index] <= _last and (index == 0 or command[COMMAND] != "set_var_from_var"):
			out.append(values[index])
	return out


## Each command [param root], `{at, map, conds, object, trigger, value}`, can run, as `{at, name, values, kinds, known, node}`,
## `known` being what holds before it: `c` conditions, `v` variables, `f` flags.
func walk(root: Dictionary) -> Array[Dictionary]:
	_root = root
	_entries = {}
	_nodes = {}
	_links = {}
	_stacks = [[]]
	_stack_ids = {[]: 0}
	var vars: Dictionary = {_talked: {Mark.VALUE: int(root.get("object", 0)), Mark.AT: -1}}
	if root.has("trigger"):
		vars[int(root["trigger"])] = {Mark.VALUE: int(root["value"]), Mark.AT: -1}
	_reach(int(root["at"]), [], {"c": _set_of(root["conds"]), "v": vars, "f": {}, "k": [], "moved": Vector2i.ZERO, "coins": 0, "money": false, "space": {}, "gave": {}, "steps": {}}, -1)
	while not _queue.is_empty():
		_step(_queue.pop_back())
	var out: Array[Dictionary] = []
	for node: int in _entries:
		var command: Array = row(_nodes[node][0])
		out.append({"at": command[AT], "name": command[COMMAND], "values": command[VALUES], "kinds": command[KINDS], "known": _entries[node], "node": node,
			"places": command[PLACES] if command.size() > PLACES else [0, 1]})
	for node: int in settles(out, func(node: Dictionary) -> bool: return node["name"] in MONEY): # Paid for once it is handed over.
		_entries[node]["money"] = true
	for node: int in settles(out, func(node: Dictionary) -> bool: return node["name"] in COINS):
		if int(_entries[node]["coins"]) == 0:
			_entries[node]["coins"] = -1
	return out


func _reach(from: int, stack: Array, known: Dictionary, before: int) -> void:
	var command: Array = row(from) if from >= 0 else []
	if command.is_empty():
		return
	if not _stack_ids.has(stack):
		_stack_ids[stack] = _stacks.size()
		_stacks.append(stack)
	var node: int = int(_stack_ids[stack]) << 32 | int(command[AT])
	if before >= 0:
		_links.get_or_add(before, {})[node] = true
	if not _entries.has(node):
		_nodes[node] = [command[AT], stack]
		_entries[node] = known
	elif not _meet(_entries[node], known):
		return
	if not _queue.has(node):
		_queue.append(node)


func _step(node: int) -> void:
	var stack: Array = _nodes[node][1]
	var command: Array = row(_nodes[node][0])
	var values: PackedInt32Array = command[VALUES]
	var now: Dictionary = _fork(_entries[node])
	match command[COMMAND]:
		"end", "return_common_script": _leave(stack, now, node)
		"return":
			if not stack.is_empty() and stack.back() >= 0:
				_reach(stack.back(), stack.slice(0, -1), now, node)
			else:
				_leave(stack, now, node)
		"go_to": _reach(values[0], stack, now, node)
		"call", "call_common_script", "call_std": _call(command, stack, now, node)
		"go_to_if", "call_if":
			var outcomes: Array = OUTCOMES[values[0]]
			var taken: Dictionary = _past(now, outcomes)
			var passed: Dictionary = _past(now, [0, 1, 2].filter(func(outcome: int) -> bool: return outcome not in outcomes))
			if not taken.is_empty() and command[COMMAND] == "call_if":
				_call(command, stack, taken, node)
			elif not taken.is_empty():
				_reach(values[1], stack, taken, node)
			if not passed.is_empty():
				_reach(command[NEXT], stack, passed, node)
		"go_to_if_target_trainer_defeated":
			_reach(values[0], stack, _fork(now), node)
			_reach(command[NEXT], stack, now, node)
		_:
			_run(command, now)
			_reach(command[NEXT], stack, now, node)


func _leave(stack: Array, now: Dictionary, node: int) -> void: ## A common script gives back to its caller, whose frame is marked by its sign.
	for depth: int in range(stack.size() - 1, -1, -1):
		if stack[depth] < 0:
			_reach(-stack[depth], stack.slice(0, depth), now, node)
			return


func _call(command: Array, stack: Array, now: Dictionary, node: int) -> void:
	var target: int = _target(command)
	var common: bool = command[COMMAND] in ["call_common_script", "call_std"]
	var inside: Dictionary = survey(target) if target >= 0 else {"deeds": false, "ends": false, "writes": {}}
	if not inside["deeds"] and (common or not inside["ends"]) or stack.size() >= DEPTH:
		for id: int in inside["writes"]:
			(now["v"] as Dictionary).erase(id)
		_reach(command[NEXT], stack, now, node)
		return
	_reach(target, stack + [-int(command[NEXT]) if common else int(command[NEXT])], now, node)


func _run(command: Array, now: Dictionary) -> void:
	var name: String = command[COMMAND]
	var values: PackedInt32Array = command[VALUES]
	var vars: Dictionary = now["v"]
	match name:
		"set_flag", "clear_flag": now["f"][values[0]] = name == "set_flag"
		"check_flag": now["k"] = [&"flag", values[0]]
		"check_trainer_flag": now["k"] = []
		"get_game_version": vars[values[0]] = {Mark.VALUE: _version, Mark.AT: -1}
		"compare_var_to_value": now["k"] = [&"var", values[0], values[1]]
		"compare_var_to_var": now["k"] = [&"var", values[0], value_of(vars, values[1])] if value_of(vars, values[1]) >= 0 else []
		"set_var_from_value": vars[values[0]] = {Mark.VALUE: values[1], Mark.AT: command[AT]}
		"set_var_from_var", "unused_02a": _copy(vars, values[0], values[1], command[AT])
		"add_var", "sub_var": _add(vars, values[0], value_of(vars, values[1]), name == "sub_var")
		_ when name in MONEY: now["money"] = true
		_ when name in COINS: now["coins"] = maxi(value_of(vars, values[0]), -1)
		"apply_movement": _lead(now, values)
		_:
			var means: String = _meaning(name, values, vars)
			for id: int in written(command):
				vars[id] = {Mark.MEANS: means} if not means.is_empty() else {}
	if name == "can_fit_item":
		now["space"] = {"item": value_of(vars, values[0]), "at": command[AT]}
	elif name == "add_item":
		now["gave"] = {"item": values[0], "at": command[AT]}


func _lead(now: Dictionary, values: PackedInt32Array) -> void: ## Where a movement list leaves the player, or someone else.
	if values[0] == Gen4Object.PLAYER:
		now["moved"] += walked(values[1])
		return
	var who: int = value_of(now["v"], values[0])
	var stood: Vector2i = now["steps"].get(who, Vector2i.ZERO)
	now["steps"] = (now["steps"] as Dictionary).merged({who: LOST if stood == LOST else stood + walked(values[1])}, true)


static func _add(vars: Dictionary, id: int, by: int, away: bool) -> void:
	if by >= 0:
		_shift(vars, id, -by if away else by)
	else:
		vars.erase(id)


## The condition a command's answer of 1 stands for.
func _meaning(name: String, values: PackedInt32Array, vars: Dictionary) -> String:
	match name:
		"check_item": return "i:%d" % value_of(vars, values[0]) if value_of(vars, values[0]) > 0 else ""
		"check_badge_acquired": return "f:%d" % value_of(vars, values[0]) if value_of(vars, values[0]) >= 0 else ""
		"count_badges_acquired": return BADGES
		"get_national_dex_caught_count": return "owned"
		"check_game_completed": return "e:%d" % Gen4FieldFlags.CLEARED
		"get_set_national_dex_enabled": return "e:%d" % NATIONAL if values[0] != DEX_ENABLE else ""
		"follower_poke_is_event_trigger", "check_distribution_event", "check_party_has_fateful_encounter_regigigas", "check_is_mystery_gift_phrase": return "x:1" # Handed out by Nintendo alone.
	return ""


func _meet(held: Dictionary, other: Dictionary) -> bool:
	var changed: bool = super(held, other)
	for who: int in (held["steps"] as Dictionary).merged(other["steps"]):
		if held["steps"].get(who, Vector2i.ZERO) not in [LOST, other["steps"].get(who, Vector2i.ZERO)]:
			held["steps"] = (held["steps"] as Dictionary).merged({who: LOST}, true)
			changed = true
	return changed


func _either(one: Dictionary, other: Variant) -> Dictionary:
	var out: Array = one.get(Mark.ANY, [[one.get(Mark.VALUE, -1), one.get(Mark.AT, -1)]]).duplicate()
	var more: Dictionary = other if other is Dictionary else {}
	for choice: Array in more.get(Mark.ANY, [[more.get(Mark.VALUE, -1), more.get(Mark.AT, -1)]]):
		if not out.has(choice):
			out.append(choice)
	return {} if out.size() > CHOICES or out.any(func(choice: Array) -> bool: return choice[1] < 0) else {Mark.ANY: out}


func _past_meaning(out: Dictionary, condition: String, against: int, outcomes: Array) -> Dictionary:
	if condition != BADGES:
		return super(out, condition, against, outcomes)
	if not 0 in outcomes:
		out["c"]["b:%d" % (against if 1 in outcomes else against + 1)] = true
	elif not 2 in outcomes:
		out["c"]["!b:%d" % (against + 1 if 1 in outcomes else against)] = true
	return out


## How far a movement list carries whoever is given it, in squares.
func walked(movement: int) -> Vector2i:
	var out := Vector2i.ZERO
	var bytes: PackedByteArray = member(movement >> OFFSET_BITS)
	var at: int = movement & (1 << OFFSET_BITS) - 1
	while at + 4 <= bytes.size() and bytes.decode_u16(at) != Gen4Script.MOVEMENT_END:
		out += _stride(bytes.decode_u16(at)) * bytes.decode_u16(at + 2)
		at += 4
	return out


func _stride(action: int) -> Vector2i:
	for run: Array in _runs:
		var way: int = action - int(run[0])
		if way < 0 or way >= int(run[1]) or run[2] not in [Gen4ObjectAction.Kind.WALK, Gen4ObjectAction.Kind.JUMP, Gen4ObjectAction.Kind.UNEVEN]:
			continue
		var squares: int = 1 if run[2] == Gen4ObjectAction.Kind.UNEVEN else int(run[3]) * int(run[4]) / Gen4FieldGround.TILE
		return Gen4Object.STEPS[way if run[1] == 4 else way + 2] * squares
	return Vector2i.ZERO
