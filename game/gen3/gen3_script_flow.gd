class_name Gen3ScriptFlow
extends RefCounted # Every path through the scripts a map can start: what is certain at each command, for [Gen3WorldCatalog] to read what it hands out and sets.

const PLAYER: int = 0xFF
const RESULT: int = Gen3ScriptServices.VAR_RESULT
const LAST_TALKED: int = 0x800F
const VARS_START: int = 0x4000
const SPECIAL_VARS: int = 0x8000
const TEMP_FLAGS: int = 0x20
const TEMP_VARS: int = 0x4010
const DEPTH: int = 8
const OWNED_VAR: int = 0x8006 # Where `GetPokedexCount` leaves how many are owned.
const NATIONAL: int = 0x10000 # Stands for the National Pokédex among the flags, which has none.
const ANSWERERS: Array[String] = ["checkitemspace", "checkitemtype", "additem", "removeitem", "checkpcitem", "addpcitem", "givemon", "giveegg", "yesnobox", "multichoice", "multichoicedefault", "multichoicegrid",
	"random", "getpartysize", "checkplayergender", "checkpartymove", "checkmoney", "checkcoins", "addcoins", "removecoins", "gettime", "checkdecor", "checkdecorspace", "adddecoration", "removedecoration",
	"special", "getpokenewsactive", "checkmodernfatefulencounter", "getbraillestringwidth"]

enum Mark { VALUE, AT, MEANS } # What is known of a var: its value and the command that wrote it, or the condition it is 1 under.

var _data: GameData
var _engine: StringName
var _rows: Dictionary = {}
var _entries: Dictionary = {} # The walk's nodes, by [method _key], to what is certain there.
var _nodes: Dictionary = {}
var _links: Dictionary = {}
var _queue: Array = []
var _stacks: Array = [[]]
var _stack_ids: Dictionary = {}
var _root: Dictionary = {}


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


static func variable(id: int, map: Vector2i) -> String:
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
	_stacks = [[]]
	_stack_ids = {"[]": 0}
	var vars: Dictionary = {LAST_TALKED: {Mark.VALUE: int(root.get("object", 0)), Mark.AT: -1}}
	if root.has("trigger"):
		vars[int(root["trigger"])] = {Mark.VALUE: int(root["value"]), Mark.AT: -1}
	_reach(int(root["at"]), [], {"c": _set_of(root["conds"]), "v": vars, "f": {}, "k": [], "moved": Vector2i.ZERO, "coins": 0, "money": false, "space": {}, "gave": {}}, -1)
	while not _queue.is_empty():
		_step(_queue.pop_back())
	var out: Array[Dictionary] = []
	for node: int in _entries:
		out.append({"at": int(_nodes[node][0]), "row": row(int(_nodes[node][0])), "known": _entries[node], "node": node})
	return out


func settles(nodes: Array[Dictionary], resolving: Callable) -> Dictionary: # The nodes some path leads from to a command [param resolving] names.
	var before: Dictionary = {}
	for from: int in _links:
		for to: int in _links[from]:
			before.get_or_add(to, []).append(from)
	var out: Dictionary = {}
	var pending: Array = nodes.filter(func(node: Dictionary) -> bool: return resolving.call(node)).map(func(node: Dictionary) -> int: return node["node"])
	while not pending.is_empty():
		var node: int = pending.pop_back()
		if not out.has(node):
			out[node] = true
			pending.append_array(before.get(node, []))
	return out


static func _set_of(conds: Array) -> Dictionary:
	var out: Dictionary = {}
	for condition: String in conds:
		out[condition] = true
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
	if not _queue.has(node):
		_queue.append(node)


func _meet(held: Dictionary, other: Dictionary) -> bool: # Keeps in [param held] what both paths agree on; whether anything went.
	var changed: bool = false
	for part: String in ["c", "v", "f", "space", "gave"]:
		for key: Variant in (held[part] as Dictionary).keys():
			if (other[part] as Dictionary).get(key) != held[part][key]:
				held[part].erase(key)
				changed = true
	if held["k"] != other["k"] and not (held["k"] as Array).is_empty():
		held["k"] = []
		changed = true
	for part: String in ["coins", "money", "moved"]:
		if held[part] != other[part] and held[part]:
			held[part] = {"coins": 0, "money": false, "moved": Vector2i.ZERO}[part]
			changed = true
	return changed


func _step(node: int) -> void:
	var at: int = _nodes[node][0]
	var stack: Array = _nodes[node][1]
	var now: Dictionary = (_entries[node] as Dictionary).duplicate(true)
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
				_reach(target, stack, now.duplicate(true), node)
		_:
			_run(command, at, now)
			if bool(command.get("fallthrough", true)):
				_reach(next, stack, now, node)


func _call(target: int, next: int, stack: Array, now: Dictionary, node: int) -> void:
	if stack.size() >= DEPTH:
		_reach(next, stack, now, node)
		return
	_reach(target, stack + [next], now, node)


func _past(now: Dictionary, outcomes: Array) -> Dictionary: # What is certain once the last comparison came out as one of [param outcomes]; empty where it cannot.
	var asked: Array = now["k"]
	var out: Dictionary = now.duplicate(true)
	if asked.is_empty():
		return out
	if asked[0] == &"flag":
		return _past_flag(out, int(asked[1]), [0, 1].filter(func(set_or_not: int) -> bool: return set_or_not in outcomes))
	var about: Dictionary = (now["v"] as Dictionary).get(int(asked[1]), {})
	var against: int = int(asked[2])
	if about.has(Mark.VALUE):
		return out if _compare(int(about[Mark.VALUE]), against) in outcomes else {}
	if about.has(Mark.MEANS):
		return _past_meaning(out, String(about[Mark.MEANS]), against, outcomes)
	if int(asked[1]) < SPECIAL_VARS:
		out["c"][variable(int(asked[1]), _root["map"]) + _told(outcomes, against)] = true
		if outcomes == [1]:
			out["v"][int(asked[1])] = {Mark.VALUE: against, Mark.AT: -1}
	return out


func _past_flag(out: Dictionary, id: int, ways: Array) -> Dictionary:
	if (out["f"] as Dictionary).has(id):
		return out if int(out["f"][id]) in ways else {}
	if ways.size() == 1:
		out["f"][id] = ways[0] == 1
		out["c"][("" if ways[0] == 1 else "!") + flag(id, _root["map"])] = true
	return out if not ways.is_empty() else {}


static func _past_meaning(out: Dictionary, condition: String, against: int, outcomes: Array) -> Dictionary:
	if condition == "owned":
		if not 0 in outcomes:
			out["c"]["o:%d" % against] = true
		return out
	var ways: Array = [0, 1].filter(func(answer: int) -> bool: return _compare(answer, against) in outcomes)
	if ways.size() == 1:
		out["c"][condition if ways[0] == 1 else Gen2WorldStory.negate(condition)] = true
	return out if not ways.is_empty() else {}


static func _compare(left: int, right: int) -> int:
	return signi(left - right) + 1


static func _told(outcomes: Array, against: int) -> String:
	match outcomes:
		[0]: return "<%d" % against
		[1]: return "=%d" % against
		[2]: return ">%d" % against
		[0, 1]: return "<%d" % (against + 1)
		[1, 2]: return ">%d" % (against - 1)
	return "!%d" % against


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


static func value_of(vars: Dictionary, operand: int) -> int: # `VarGet` as far as the walk knows, or -1.
	return operand if operand < VARS_START else int(vars.get(operand, {}).get(Mark.VALUE, -1))


static func _copy(vars: Dictionary, to: int, from: int, at: int) -> void:
	if from < VARS_START:
		vars[to] = {Mark.VALUE: from, Mark.AT: at}
	elif vars.has(from):
		vars[to] = vars[from]
	else:
		vars.erase(to)


static func _shift(vars: Dictionary, id: int, by: int) -> void:
	if vars.get(id, {}).has(Mark.VALUE):
		vars[id] = {Mark.VALUE: int(vars[id][Mark.VALUE]) + by, Mark.AT: -1}
	else:
		vars.erase(id)


func _answer(vars: Dictionary, special: String) -> Dictionary:
	match special:
		"GetPokedexCount": vars[OWNED_VAR] = {Mark.MEANS: "owned"}
		"IsNationalPokedexEnabled": return {Mark.MEANS: "e:%d" % NATIONAL}
	return {}
