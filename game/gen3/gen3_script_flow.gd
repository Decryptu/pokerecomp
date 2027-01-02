class_name Gen3ScriptFlow
extends PokeScriptPaths # Every path through the scripts a map can start: what is certain at each command, for [Gen3WorldCatalog] to read what it hands out and sets.

const PLAYER: int = 0xFF
const RESULT: int = Gen3ScriptServices.VAR_RESULT
const LAST_TALKED: int = 0x800F
const TEMP_FLAGS: int = 0x20
const TEMP_VARS: int = 0x4010
const DEPTH: int = 8
const OWNED_VAR: int = 0x8006 # Where `GetPokedexCount` leaves how many are owned.
const NATIONAL: int = 0x10000 # Stands for the National Pokédex among the flags, which has none.
const ANSWERERS: Array[String] = ["checkitemspace", "checkitemtype", "additem", "removeitem", "checkpcitem", "addpcitem", "givemon", "giveegg", "yesnobox", "multichoice", "multichoicedefault", "multichoicegrid",
	"random", "getpartysize", "checkplayergender", "checkpartymove", "checkmoney", "checkcoins", "addcoins", "removecoins", "gettime", "checkdecor", "checkdecorspace", "adddecoration", "removedecoration",
	"special", "getpokenewsactive", "checkmodernfatefulencounter", "getbraillestringwidth"]

var _data: GameData
var _engine: StringName
var _rows: Dictionary = {}
var _entries: Dictionary = {} # The walk's nodes, by [method _key], to what is certain there.
var _nodes: Dictionary = {}
var _queue: Array = []
var _in_queue: Dictionary = {}
var _stacks: Array = [[]]
var _stack_ids: Dictionary = {}


func _init(data: GameData) -> void:
	_data = data
	_engine = Gen3FieldInput.ENGINES[data.id]


func roots() -> Array[Dictionary]: # `{at, map, cell, conds, object, trigger, kind}` for whatever starts a script on a map.
	var out: Array[Dictionary] = []
	for header: Dictionary in _data.world_map_headers():
		var map := Vector2i(int(header["group"]), int(header["number"]))
		var events: Dictionary = header.get("events", {})
		for object: Dictionary in events.get("objects", []):
			_note(out, {"at": int(object.get("script_offset", 0)), "map": map, "cell": Vector2i(int(object["x"]), int(object["y"])), "kind": &"object", "object": int(object["local_id"]),
				"conds": [] if int(object.get("flag", 0)) == 0 else ["!" + flag(int(object["flag"]), map)]})
		for coord: Dictionary in events.get("coords", []):
			var asked: int = int(coord.get("variable", 0))
			var when: Array = [] if asked == 0 else ["%s=%d" % [variable(asked, map), int(coord.get("value", 0))]]
			_note(out, {"at": int(coord.get("script_offset", 0)), "map": map, "cell": Vector2i(int(coord["x"]), int(coord["y"])), "kind": &"coord", "conds": when, "trigger": asked, "value": int(coord.get("value", 0))})
		for sign: Dictionary in events.get("backgrounds", []):
			_note(out, {"at": int(sign.get("script_offset", 0)), "map": map, "cell": Vector2i(int(sign["x"]), int(sign["y"])), "kind": &"sign", "conds": []})
		for script: Dictionary in header.get("map_scripts", []):
			_note(out, {"at": int(script.get("script_offset", 0)), "map": map, "kind": &"map", "conds": []})
			for row: Dictionary in script.get("conditions", []):
				_note(out, {"at": int(row["script_offset"]), "map": map, "kind": &"map", "conds": ["%s=%d" % [variable(int(row["variable"]), map), int(row["value"])]],
					"trigger": int(row["variable"]), "value": int(row["value"])})
	return out


static func _note(out: Array[Dictionary], root: Dictionary) -> void:
	if int(root["at"]) > 0:
		out.append(root)


func flag(id: int, map: Vector2i) -> String: # A temporary one belongs to its map, and `f` is a badge's.
	if id >= int(Gen3PartyScreen.BADGE_FLAGS[_engine]) and id < int(Gen3PartyScreen.BADGE_FLAGS[_engine]) + 8:
		return "f:%d" % id
	return "e:%d" % id if id >= TEMP_FLAGS else "e:%d@%d.%d" % [id, map.x, map.y]


func variable(id: int, map: Vector2i) -> String:
	return "v:%d" % id if id >= TEMP_VARS else "v:%d@%d.%d" % [id, map.x, map.y]


func row(at: int) -> Dictionary:
	if not _rows.has(at):
		_rows[at] = _data.world_script_data("instructions", at)
	return _rows[at]


func walk(root: Dictionary) -> Array[Dictionary]: # Each command [param root] can run, as `{at, row, known, node}`, `known` being what holds before it: `c` conditions, `v` vars, `f` flags.
	_root = root
	_entries = {}
	_nodes = {}
	_links = {}
	_queue = []
	_in_queue = {}
	_stacks = [[]]
	_stack_ids = {"[]": 0}
	var vars: Dictionary = {LAST_TALKED: {Mark.VALUE: int(root.get("object", 0)), Mark.AT: -1}}
	if root.has("trigger"):
		vars[int(root["trigger"])] = {Mark.VALUE: int(root["value"]), Mark.AT: -1}
	_reach(int(root["at"]), [], {"c": _set_of(root["conds"]), "v": vars, "f": {}, "k": [], "moved": Vector2i.ZERO, "coins": 0, "money": false, "space": {}, "gave": {}}, -1)
	while not _queue.is_empty():
		var next_node: int = _queue.pop_back()
		_in_queue.erase(next_node)
		_step(next_node)
	var out: Array[Dictionary] = []
	for node: int in _entries:
		out.append({"at": int(_nodes[node][0]), "row": row(int(_nodes[node][0])), "known": _entries[node], "node": node})
	return out


func _reach(at: int, stack: Array, known: Dictionary, from: int) -> void:
	var name: String = str(stack)
	if not _stack_ids.has(name):
		_stack_ids[name] = _stacks.size()
		_stacks.append(stack)
	var node: int = int(_stack_ids[name]) << 26 | at
	if from >= 0:
		_links.get_or_add(from, {})[node] = true
	if not _entries.has(node):
		_nodes[node] = [at, stack]
		_entries[node] = known
	elif not _meet(_entries[node], known):
		return
	if not _in_queue.has(node):
		_in_queue[node] = true
		_queue.append(node)


func _step(node: int) -> void:
	var at: int = _nodes[node][0]
	var stack: Array = _nodes[node][1]
	var now: Dictionary = _fork(_entries[node])
	var command: Dictionary = row(at)
	if command.is_empty():
		return
	var next: int = int(command["next_offset"])
	var operands: Array = command["operands"]
	match String(command["command"]):
		"end", "gotostd", "dotrainerbattle", "gotopostbattlescript", "gotobeatenscript": return
		"return":
			if not stack.is_empty():
				_reach(int(stack.back()), stack.slice(0, -1), now, node)
		"goto": _reach(Gen3Layout.rom_offset(int(operands[0])), stack, now, node)
		"call": _call(Gen3Layout.rom_offset(int(operands[0])), next, stack, now, node)
		"goto_if", "call_if":
			var target: int = Gen3Layout.rom_offset(int(operands[1]))
			var outcomes: Array = Gen3ScriptContext.CONDITIONS[int(operands[0])]
			var taken: Dictionary = _past(now, outcomes)
			var passed: Dictionary = _past(now, [0, 1, 2].filter(func(outcome: int) -> bool: return outcome not in outcomes))
			if not taken.is_empty() and command["command"] == "call_if":
				_call(target, next, stack, taken, node)
			elif not taken.is_empty():
				_reach(target, stack, taken, node)
			if not passed.is_empty():
				_reach(next, stack, passed, node)
		"trainerbattle":
			for target: int in (command["script_offsets"] as Array).slice(1):
				_reach(target, stack, _fork(now), node)
		_:
			_run(command, at, now)
			if bool(command.get("fallthrough", true)):
				_reach(next, stack, now, node)


func _call(target: int, next: int, stack: Array, now: Dictionary, node: int) -> void:
	if stack.size() >= DEPTH:
		_reach(next, stack, now, node)
		return
	_reach(target, stack + [next], now, node)


func _run(command: Dictionary, at: int, now: Dictionary) -> void:
	var name: String = command["command"]
	var operands: Array = command["operands"]
	var vars: Dictionary = now["v"]
	match name:
		"setflag", "clearflag": now["f"][int(operands[0])] = name == "setflag"
		"checkflag": now["k"] = [&"flag", int(operands[0])]
		"checktrainerflag", "compare_var_to_var": now["k"] = []
		"compare_var_to_value": now["k"] = [&"var", int(operands[0]), int(operands[1])]
		"setvar": vars[int(operands[0])] = {Mark.VALUE: int(operands[1]), Mark.AT: at}
		"copyvar", "setorcopyvar": _copy(vars, int(operands[0]), int(operands[1]), at)
		"addvar": _shift(vars, int(operands[0]), int(operands[1]))
		"checkitem": vars[RESULT] = {Mark.MEANS: "i:%d" % value_of(vars, int(operands[0]))} if value_of(vars, int(operands[0])) > 0 else {}
		"specialvar": vars[int(operands[0])] = _answer(vars, Gen3SpecialNames.of(_engine, int(operands[1])))
		"callstd", "callstd_if": vars.erase(RESULT)
		"subvar", "getplayerxy": vars.erase(int(operands[0]))
	if name in ANSWERERS:
		vars.erase(RESULT)
	_deal(name, operands, at, now)


func _deal(name: String, operands: Array, at: int, now: Dictionary) -> void: # What the script hands over, asks for in return, and moves.
	var vars: Dictionary = now["v"]
	match name:
		"checkitemspace": now["space"] = {"item": value_of(vars, int(operands[0])), "at": at}
		"additem": now["gave"] = {"item": int(operands[0]), "at": at}
		"checkcoins", "removecoins": now["coins"] = value_of(vars, int(operands[0])) if name == "removecoins" or now["coins"] == 0 else now["coins"]
		"checkmoney", "removemoney": now["money"] = true
		"applymovement": now["moved"] += walked(Gen3Layout.rom_offset(int(operands[1]))) if int(operands[0]) == PLAYER else Vector2i.ZERO


func walked(movement: int) -> Vector2i: # How far a movement carries whoever makes it.
	var out := Vector2i.ZERO
	var column: int = 1 if _engine == &"firered" else 0
	for action: int in _data.world_script_data("movements", movement).get("bytes", []):
		for family: Array in Gen3ObjectEvents.MOTION_FAMILIES:
			if family[2] == Gen3ObjectEvents.Motion.WALK and action >= family[column] and action < family[column] + 4:
				out += Gen3FieldCamera.DIRECTIONS[action - int(family[column]) + 1]
	return out


func _answer(vars: Dictionary, special: String) -> Dictionary:
	match special:
		"GetPokedexCount": vars[OWNED_VAR] = {Mark.MEANS: "owned"}
		"IsNationalPokedexEnabled": return {Mark.MEANS: "e:%d" % NATIONAL}
	return {}
