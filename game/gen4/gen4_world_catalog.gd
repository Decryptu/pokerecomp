class_name Gen4WorldCatalog
extends PokePathCatalog
## Generation 4's sites, each with the script operands that carry it, and the story its scripts write. A map is
## `(0, header number)` and a cell a square of its matrix. The maps are read on worker threads, a chunk to each part.

const CHUNK: int = 12 ## Maps a part reads.
const SHARED: int = 2000 ## Scripts from here on belong to no map.
const HIDDEN_ITEMS: int = 8000 ## Scripts of what lies hidden, told by a table.
const HIDDEN_ROW: int = 8
const TRAINERS: Array[int] = [3000, 7000] ## Scripts that only start a trainer's battle.
const FIELD_MOVES: Array[int] = [10000, 10100]
const COMMON_SHELF: int = 0xFF
const STARTER_LEVEL: int = 5
const STARTERS: Dictionary[StringName, Array] = {
	&"diamond": Gen4StarterBriefcase.SPECIES, &"platinum": Gen4StarterBriefcase.SPECIES, &"heartgold": Gen4StarterMachine.SPECIES,
}
const OBSTACLES: Dictionary[int, int] = { ## By an object's looks.
	Gen4FieldMoves.BOULDER: Gen4FieldMoves.Id.STRENGTH, Gen4FieldMoves.ROCK: Gen4FieldMoves.Id.ROCK_SMASH, Gen4FieldMoves.TREE: Gen4FieldMoves.Id.CUT,
}
const TRADED: Dictionary[String, int] = {"species": 0, "requested_species": 76, "item": 60} ## Where a trade's row has them.
const FIRST_HM: int = 420
const HMS: int = 8
const BICYCLE: int = 450
const ASIDE: int = 1 << 20 ## Facts that no script reads: someone stands elsewhere, by their map and number.
const COUNTED: int = 1 << 21 ## And one was added to a var, at each place that adds.
const COUNTERS: Array[int] = [3, 8] ## The fewest and most places of a var that counts what was done, a badge at each for one.
const LEADS_ON: Array[String] = ["warp", "start_trainer_battle", "play_boat_cutscene"] ## What takes a player pushed about somewhere at last.
const STATICS: Array[String] = ["start_legendary_battle", "start_wild_battle", "start_fateful_encounter", "start_giratina_origin_battle", "rocket_trap_battle"]

var _family: StringName
var _traded: Dictionary[String, int] = TRADED
var _obstacles: Dictionary[int, int] = OBSTACLES
var _maps: Dictionary[int, Dictionary] = {} ## Header number to `{header, events}`.
var _paths: Gen4ScriptPaths
var _ground: Gen4WorldGround
var _moved: Dictionary = {} ## `[map, object]` to whether a script always stands it elsewhere, rather than under conditions.
var _here: Dictionary = {} ## The sites of the root being read.
var _told: Dictionary = {} ## The facts some script or a new game writes.
var _walks: Dictionary = {} ## The paths of scripts many maps share, by what they start from; the parts' in common.
var _turn := Mutex.new()
var _patched: Dictionary[int, Array] = {} ## `scr_seq` member to the addresses in it that a mod may rewrite.


func scan() -> void:
	var files: Gen4Files = _data.gen4_files()
	_family = _family_of(_data.id)
	for number: int in _data.map_count():
		var header: Dictionary = _data.world_map_header(0, number)
		if not header.is_empty():
			_maps[number] = {"header": header}
	_ground = _new_ground(files)
	_spread(func(part: Gen4WorldCatalog) -> void: part._read_maps(files))
	_read_rest()
	_paths = _new_paths(files)
	_begin_story()
	_scan_tables(files)
	if _family == &"platinum" and _maps.has(Gen4FieldFeatures.DISTORTION[0]):
		_link_distortion(files)
	_find_links()
	_drop_unused()
	_join_twins()
	for id: int in _found:
		_settle(id, _found[id])
	_shape_story()
	_found = {}
	_told = {}
	_here = {}
	_walks = {}
	_paths = null
	_ground = null


func _spread(reading: Callable) -> void: ## Has each part read its maps on a thread, and keeps what they found.
	var files: Gen4Files = _data.gen4_files()
	var parts: Array[Gen4WorldCatalog] = []
	for first: int in range(0, _maps.size(), CHUNK):
		var part := get_script().new() as Gen4WorldCatalog
		part._data = _data
		part._family = _family
		part._ground = _ground
		part._paths = part._new_paths(files)
		part._walks = _walks
		part._turn = _turn
		for number: int in _maps.keys().slice(first, first + CHUNK):
			part._maps[number] = _maps[number]
		parts.append(part)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(index: int) -> void: reading.call(parts[index]), parts.size(), -1, true))
	for part: Gen4WorldCatalog in parts:
		_absorb(part)


func _read_rest() -> void: ## What the maps' own scripts lead to.
	pass


func _family_of(id: StringName) -> StringName:
	return Gen4Layout.family(id)


func _new_ground(files: Gen4Files) -> Gen4WorldGround:
	return Gen4WorldGround.new(files, _family, _maps)


func _new_paths(files: Gen4Files) -> Gen4ScriptPaths:
	return Gen4ScriptPaths.new(files, _data.id)


func _new_game() -> int: ## The script that a new game starts with.
	return Gen4Field.NEW_GAME


func _absorb(part: Gen4WorldCatalog) -> void:
	for id: int in part._found:
		if not _found.has(id):
			_found[id] = part._found[id]
			continue
		(_found[id]["paths"] as Array).append_array(part._found[id]["paths"])
		for operand: Array in part._found[id]["operands"]:
			if not (_found[id]["operands"] as Array).has(operand):
				(_found[id]["operands"] as Array).append(operand)
	_story.setters.append_array(part._story.setters)
	_story.gates.append_array(part._story.gates)
	_story.links.append_array(part._story.links)
	_story.obstacles.merge(part._story.obstacles)
	_story.initial.append_array(part._story.initial.filter(func(fact: String) -> bool: return not _story.initial.has(fact)))
	_elsewhere.merge(part._elsewhere)
	for who: Array in part._moved:
		_moved[who] = _moved.get(who, false) or part._moved[who]


func _begin_story() -> void: ## `INIT_NEW_GAME`
	for node: Dictionary in _paths.walk({"at": _paths.address(_new_game(), {}), "map": -Vector2i.ONE, "conds": []}):
		var values: PackedInt32Array = node["values"]
		match String(node["name"]):
			"set_flag": _story.initial.append(_paths.flag(values[0], -Vector2i.ONE))
			"set_var_from_value": _story.initial.append("%s=%d" % [_paths.variable(values[0], -Vector2i.ONE), values[1]])


func _read_maps(files: Gen4Files) -> void:
	for number: int in _maps:
		var header: Dictionary = _maps[number]["header"]
		var events: Gen4Events = _ground.events(files, number)
		_maps[number]["events"] = events
		for root: Dictionary in _roots(number, header, events):
			_read(root)


## `{at, map, cell, places, conds, object, trigger, value, kind}` for whatever starts a script on a map.
func _roots(number: int, header: Dictionary, events: Gen4Events) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var map := Vector2i(0, number)
	for object: Dictionary in events.objects:
		_note(out, header, int(object["script"]), {"map": map, "cell": Vector2i(int(object["x"]), int(object["z"])), "kind": &"object", "object": int(object["id"]), "flag": int(object["flag"]),
			"conds": [] if int(object["flag"]) == 0 else ["!" + _paths.flag(int(object["flag"]), map)]})
	for sign: Dictionary in events.signs:
		_note(out, header, int(sign["script"]), {"map": map, "cell": Vector2i(int(sign["x"]), int(sign["z"])), "kind": &"sign", "conds": []})
	for trigger: Dictionary in events.triggers:
		var cells: Array[Vector2i] = _spots(map, Rect2i(int(trigger["x"]), int(trigger["z"]), int(trigger["width"]), int(trigger["length"])))
		var root: Dictionary = {"map": map, "kind": &"trigger", "trigger": int(trigger["var"]), "value": int(trigger["value"]), "cells": cells,
			"conds": ["%s=%d" % [_paths.variable(int(trigger["var"]), map), int(trigger["value"])]] if int(trigger["var"]) != 0 else []}
		if not cells.is_empty():
			root["cell"] = cells[0]
			root["places"] = _apart(cells).map(func(cell: Vector2i) -> Array: return Gen2WorldStory.place(map, cell))
			_note(out, header, int(trigger["script"]), root)
	for kind: int in events.init_scripts:
		if kind != Gen4Events.Init.FRAME:
			_note(out, header, int(events.init_scripts[kind]), {"map": map, "kind": &"map", "conds": []})
			continue
		for row: PackedInt32Array in events.init_scripts[kind]:
			var root: Dictionary = {"map": map, "kind": &"map", "conds": []}
			if row[1] < PokeScriptPaths.VARS_START:
				root.merge({"conds": ["%s=%d" % [_paths.variable(row[0], map), row[1]]], "trigger": row[0], "value": row[1]}, true)
			_note(out, header, row[2], root)
	if _family == &"platinum" and number >= Gen4FieldFeatures.DISTORTION[0] and number <= Gen4FieldFeatures.DISTORTION[1]: # The engine itself puts people and triggers there.
		for entry: int in Gen4Script.entries(_paths.member(header["scripts"])).size():
			_note(out, header, entry + 1, {"map": map, "kind": &"sign", "conds": []})
	return out


func _note(out: Array[Dictionary], header: Dictionary, script: int, root: Dictionary) -> void:
	if script <= 0 or script == 0xFFFF or script >= TRAINERS[0] and script < TRAINERS[1] or script >= FIELD_MOVES[0] and script < FIELD_MOVES[1]:
		return
	root["at"] = _paths.address(script, header)
	root["script"] = script
	root["shared"] = script >= SHARED and root["kind"] != &"trigger"
	if int(root["at"]) >= 0 and _paths.survey(root["at"])["deeds"]:
		out.append(root)


func _spots(map: Vector2i, area: Rect2i) -> Array[Vector2i]: ## The open squares of a trigger.
	var out: Array[Vector2i] = []
	for z: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if _ground.bare(map.y, Vector2i(x, z)):
				out.append(Vector2i(x, z))
	return out


static func _apart(cells: Array[Vector2i]) -> Array[Vector2i]: ## One of each run of squares side by side.
	return cells.filter(func(cell: Vector2i) -> bool: return not cells.has(cell + Vector2i.LEFT) and not cells.has(cell + Vector2i.UP))


func _read(root: Dictionary) -> void:
	_given = {}
	_here = {}
	var before: int = _story.setters.size()
	var nodes: Array[Dictionary] = _walk(root)
	for node: Dictionary in nodes:
		if Gen4ScriptPaths.moves_ground(node["name"]):
			_link_puzzle(root["map"], nodes)
		else:
			_read_node(root, node)
	for node: Dictionary in nodes:
		_read_naming(node)
	if not root["shared"]:
		_read_steps(root, nodes)
	match root["kind"]:
		&"trigger": _read_push(root, nodes)
		&"map": _read_arrival(root, nodes)
	_read_after(root, before)


func _read_node(root: Dictionary, node: Dictionary) -> void:
	var name: String = node["name"]
	match name:
		"add_item":
			for item: Dictionary in _choices(node["values"][0], node["at"], node["known"]["v"]):
				_add_item(root, node, item, _written(node["values"][1], node["at"], 1, node["known"]["v"]))
		"give_pokemon", "give_mon": _add_mon(root, node, KIND_GIFT, true)
		"give_egg": _add_mon(root, node, KIND_GIFT, false)
		"give_badge": _add_badge(root, node)
		"poke_mart_common": _add_table_row(root, node, KIND_SHOP, COMMON_SHELF, {"mart": COMMON_SHELF})
		"poke_mart_specialties", "init_npc_trade", "get_game_corner_prize_data", "start_choose_starter_scene", "give_togepi_egg": _read_table(root, node, name)
		_ when name in STATICS: _add_mon(root, node, KIND_STATIC, true)
		_: _read_change(root, node)


func _read_after(root: Dictionary, before: int) -> void: ## What the setters past [param before], the root's own, leave behind.
	var written: Dictionary = {} # Each fact to whether nothing is asked for it.
	for setter: Dictionary in _story.setters.slice(before):
		for fact: String in setter["sets"]:
			written[fact] = written.get(fact, false) or (setter["requires"] as Array).is_empty()
	for id: int in _here:
		(_found[id].get_or_add("after", {}) as Dictionary).merge(written)
	if root["kind"] == &"map": # What each arrival sets, and takes back at one time of the story only, is set before.
		_story.initial.append_array(written.keys().filter(func(fact: String) -> bool: return written[fact] and fact.begins_with("e:") and written.has("!" + fact) and not written["!" + fact]))


## Every part of such a map is reached once its puzzle is solved, on the arrivals that do not switch its trigger off.
func _link_puzzle(map: Vector2i, nodes: Array[Dictionary]) -> void:
	var ends: Array[Dictionary] = nodes.filter(func(node: Dictionary) -> bool: return node["name"] == "end")
	var armed: Array[Dictionary] = ends.filter(func(node: Dictionary) -> bool: return PokeScriptPaths.value_of(node["known"]["v"], PokeScriptPaths.VARS_START) <= 0)
	for requires: Array in [[]] if armed.size() == ends.size() else armed.map(func(node: Dictionary) -> Array: return (node["known"]["c"] as Dictionary).keys()):
		_story.links.append({"at": [Gen2WorldStory.place(map)], "requires": requires, "to": Gen2WorldStory.place(map)})


func _find(root: Dictionary, node: Dictionary, kind: StringName, written: Dictionary, field: String) -> int:
	var id: int = super(root, node, kind, written, field)
	_here[id] = true
	return id


func _walk(root: Dictionary) -> Array[Dictionary]:
	if not root["shared"]:
		return _paths.walk(root)
	var key: Array = [root["at"], root["conds"], root.get("object", 0), root.get("trigger", -1), root.get("value", 0)]
	_turn.lock()
	var held: Variant = _walks.get(key)
	_turn.unlock()
	if held != null:
		return held
	var nodes: Array[Dictionary] = _paths.walk(root)
	if not nodes.any(func(node: Dictionary) -> bool: return (node["known"]["c"] as Dictionary).keys().any(func(told: String) -> bool: return told.contains("@"))): # A map's own flags and vars.
		_turn.lock()
		_walks[key] = nodes
		_turn.unlock()
	return nodes


func _read_naming(node: Dictionary) -> void:
	var values: PackedInt32Array = node["values"]
	var named: Array = Gen4ScriptPaths.NAMING.get(node["name"], [])
	var id: int = int(_given.get([named[0], values[named[1]]], -1)) if not named.is_empty() else -1
	if id >= 0:
		_carry(id, named[0], {"at": node["at"], "operand": named[1]})
	if node["name"] != "compare_var_to_value":
		return
	for choice: Dictionary in _choices(values[0], -1, node["known"]["v"]): # What was chosen, told apart from the others.
		for field: String in ["species", "item"]:
			id = int(_given.get([field, values[1]], -1))
			if choice["value"] == values[1] and id >= 0 and (_found[id]["operands"] as Array).has([field, choice["at"], choice["operand"]]):
				_carry(id, field, {"at": node["at"], "operand": 1})


func _add_mon(root: Dictionary, node: Dictionary, kind: StringName, levelled: bool) -> void:
	var vars: Dictionary = node["known"]["v"]
	if kind == KIND_GIFT and int(node["known"]["coins"]) != 0:
		kind = KIND_PRIZE
	for species: Dictionary in _choices(node["values"][0], node["at"], vars, node["places"][0]):
		var id: int = _find(root, node, kind, species, "species")
		var level: Dictionary = _written(node["values"][1], node["at"], node["places"][1], vars) if levelled else {}
		if not level.is_empty():
			_found[id]["fields"]["level"] = level["value"]
			_carry(id, "level", level)
		elif not levelled:
			_found[id]["fields"]["egg"] = true


static func _choices(operand: int, at: int, vars: Dictionary, place: int = 0) -> Array: ## What an operand may be there, each as [method _written] tells it.
	var any: Array = (vars.get(operand, {}) as Dictionary).get(PokeScriptPaths.Mark.ANY, [])
	if not any.is_empty():
		return any.map(func(choice: Array) -> Dictionary: return {"value": choice[0], "at": choice[1], "operand": 1})
	var one: Dictionary = _written(operand, at, place, vars)
	return [] if one.is_empty() else [one]


func _add_badge(root: Dictionary, node: Dictionary) -> void:
	var badge: Dictionary = _written(node["values"][0], node["at"], 0, node["known"]["v"])
	if not badge.is_empty():
		_find(root, node, KIND_BADGE, badge, "badge")


func _read_table(root: Dictionary, node: Dictionary, name: String) -> void: ## What a command takes from a table of the cartridge's.
	var which: int = PokeScriptPaths.value_of(node["known"]["v"], node["values"][0]) if not (node["values"] as PackedInt32Array).is_empty() else 0
	match name:
		"poke_mart_specialties":
			if which >= 0:
				_add_table_row(root, node, KIND_SHOP, which, {"mart": which})
		"init_npc_trade" when which >= 0: _add_table_row(root, node, KIND_TRADE, which, {"trade": which})
		"give_togepi_egg": _add_table_row(root, node, KIND_GIFT, 0, {"species": Gen4ScriptJohto.TOGEPI, "egg": true})
		"start_choose_starter_scene":
			for index: int in STARTERS[_family].size():
				_add_table_row(root, node, KIND_STARTER, index, {"species": STARTERS[_family][index], "level": STARTER_LEVEL})
		"get_game_corner_prize_data": _add_table_row(root, node, KIND_PRIZE, 0, {})


func _read_change(root: Dictionary, node: Dictionary) -> void:
	var values: PackedInt32Array = node["values"]
	var known: Dictionary = node["known"]
	var map: Vector2i = root["map"]
	match String(node["name"]):
		"set_flag": _set_facts(root, known, [_paths.flag(values[0], map)])
		"clear_flag": _set_facts(root, known, ["!" + _paths.flag(values[0], map)])
		"set_flag_from_var", "clear_flag_var":
			var id: int = PokeScriptPaths.value_of(known["v"], values[0])
			if id >= 0:
				_set_facts(root, known, [("" if node["name"] == "set_flag_from_var" else "!") + _paths.flag(id, map)])
		"set_game_completed": _set_facts(root, known, ["e:%d" % Gen4FieldFlags.CLEARED])
		"clear_game", "hall_of_fame_credits":
			if values.is_empty() or values[0] == 0: # Red's defeat has the credits alone.
				_set_facts(root, known, ["e:%d" % Gen4FieldFlags.CLEARED, "e:%d" % Gen4FieldFlags.CLUB])
		"get_set_national_dex_enabled":
			if values[0] == Gen4ScriptPaths.DEX_ENABLE:
				_set_facts(root, known, ["e:%d" % Gen4ScriptPaths.NATIONAL])
		"remove_object": _set_facts(root, known, [_hiding_flag(map, PokeScriptPaths.value_of(known["v"], values[0]))])
		"set_object_event_pos": _stand_elsewhere(root, known, values[0], Vector2i(values[1], values[2]))
		"set_position": _stand_elsewhere(root, known, values[0], Vector2i(values[1], values[3]))
		_: _read_way(root, node)


func _read_way(root: Dictionary, node: Dictionary) -> void: ## What takes the player to another place.
	var values: PackedInt32Array = node["values"]
	var map: Vector2i = root["map"]
	var conds: Array = (node["known"]["c"] as Dictionary).keys()
	match String(node["name"]):
		"set_warp_event_pos":
			var warps: Array[Dictionary] = (_maps[map.y]["events"] as Gen4Events).warps
			if values[0] < warps.size() and values[2] < PokeScriptPaths.VARS_START:
				_story.links.append({"at": [Gen2WorldStory.place(map, Vector2i(values[1], values[2]))], "requires": conds, "to": [0, warps[values[0]]["map"], -1, warps[values[0]]["warp"]]})
		"warp", "set_special_location", "play_boat_cutscene": _add_link(root, conds, values.slice(2) if node["name"] == "play_boat_cutscene" else PackedInt32Array([values[0], values[2], values[3]]))
		"init_turnback_cave":
			for room: int in Gen4ScriptPlaces.cave_rooms():
				_story.links.append({"at": [Gen2WorldStory.place(map)], "requires": conds, "to": [0, room]})
		_: _read_vars(root, node)


func _add_link(root: Dictionary, conds: Array, to: PackedInt32Array) -> void: ## Map and square.
	if to[0] < PokeScriptPaths.VARS_START:
		_story.links.append({"at": root.get("places", [_place(root)]), "requires": conds, "to": [0, to[0]] if to[1] >= PokeScriptPaths.VARS_START or to[2] >= PokeScriptPaths.VARS_START else [0, to[0], to[1], to[2]]})


func _read_vars(root: Dictionary, node: Dictionary) -> void:
	var values: PackedInt32Array = node["values"]
	var vars: Dictionary = node["known"]["v"]
	for id: int in _paths.written([node["name"], values, 0, 0, node["kinds"]]):
		if id >= PokeScriptPaths.SPECIAL_VARS:
			continue
		var value: int = -1
		var unknown: String = "*"
		match String(node["name"]):
			"set_var_from_value": value = values[1]
			"set_var_from_var", "unused_02a": value = PokeScriptPaths.value_of(vars, values[1])
			"add_var", "sub_var":
				var held: int = PokeScriptPaths.value_of(vars, id)
				var by: int = PokeScriptPaths.value_of(vars, values[1])
				if held >= 0 and by >= 0:
					value = held + (by if node["name"] == "add_var" else -by)
				elif by == 1 and node["name"] == "add_var":
					unknown = "+"
		_set_facts(root, node["known"], ["%s=%s" % [_paths.variable(id, root["map"]), str(value) if value >= 0 else unknown]])


func _hiding_flag(map: Vector2i, id: int) -> String: ## `remove_object` sets it.
	var object: Dictionary = (_maps[map.y]["events"] as Gen4Events).object(id)
	return _paths.flag(int(object["flag"]), map) if int(object.get("flag", 0)) != 0 else ""


func _stand_elsewhere(root: Dictionary, known: Dictionary, which: int, to: Vector2i) -> void:
	var map: Vector2i = root["map"]
	var object: Dictionary = (_maps[map.y]["events"] as Gen4Events).object(which)
	if object.is_empty() or Vector2i(int(object["x"]), int(object["z"])) == to:
		return
	var who: Array = [map.y, which]
	_moved[who] = _moved.get(who, false) or root["kind"] == &"map" and (known["c"] as Dictionary).is_empty()
	_set_facts(root, known, [_aside(map, which)])
	if to.x < PokeScriptPaths.VARS_START and to.y < PokeScriptPaths.VARS_START:
		_elsewhere.get_or_add([0, map.y, int(object["x"]), int(object["z"])], []).append([0, map.y, to.x, to.y])


static func _aside(map: Vector2i, which: int) -> String:
	return "e:%d" % (ASIDE | map.y << 8 | which)


func _read_steps(root: Dictionary, nodes: Array[Dictionary]) -> void: ## Whom a script walks off their square for good.
	for node: Dictionary in nodes:
		if node["name"] != "apply_movement" or node["values"][0] == Gen4Object.PLAYER:
			continue
		var who: int = PokeScriptPaths.value_of(node["known"]["v"], node["values"][0])
		var stood: Vector2i = node["known"]["steps"].get(who, Vector2i.ZERO)
		var moved: Vector2i = stood + _paths.walked(node["values"][1]) if stood != Gen4ScriptPaths.LOST else Vector2i.ZERO
		var object: Dictionary = (_maps[root["map"].y]["events"] as Gen4Events).object(who)
		if moved != Vector2i.ZERO and not object.is_empty() and not _walks_on(nodes, node):
			_stand_elsewhere(root, node["known"], who, Vector2i(int(object["x"]), int(object["z"])) + moved)


func _walks_on(nodes: Array[Dictionary], from: Dictionary) -> bool: ## Whether a later command walks the same one again.
	var after: Dictionary = _paths.settles(nodes, func(node: Dictionary) -> bool: return node["name"] == "apply_movement" and node["values"][0] == from["values"][0] and node["node"] != from["node"])
	return after.has(from["node"])


## A trigger that walks the player off and leaves everything as it was shuts its cells, and leads where it walks them.
func _read_push(root: Dictionary, nodes: Array[Dictionary]) -> void:
	var settled: Dictionary = _paths.settles(nodes, func(node: Dictionary) -> bool:
		return node["name"] in LEADS_ON or (node["name"] as String).begins_with("set_var") and node["values"][0] == int(root["trigger"]))
	for node: Dictionary in nodes:
		if node["name"] != "apply_movement" or node["values"][0] != Gen4Object.PLAYER or settled.has(node["node"]):
			continue
		var moved: Vector2i = _paths.walked(node["values"][1])
		if moved == Vector2i.ZERO:
			continue
		var conds: Array = (node["known"]["c"] as Dictionary).keys()
		_story.add_gate(root["map"], root["cells"], conds, true)
		moved += node["known"]["moved"] + root["cell"]
		if _ground.bare(root["map"].y, moved):
			_story.links.append({"at": root["places"], "requires": conds, "to": [0, root["map"].y, moved.x, moved.y]})


func _scan_tables(files: Gen4Files) -> void:
	_scan_hidden(files)
	for id: int in _found.keys():
		match _found[id]["kind"]:
			KIND_SHOP: _found[id]["fields"]["items"] = _shelf(files, _found[id]["fields"]["mart"])
			KIND_TRADE: _read_trade(files, _found[id]["fields"])
			KIND_PRIZE:
				if not _found[id].has("at"):
					_read_prizes(files, id)


func _scan_hidden(files: Gen4Files) -> void:
	var rows: PackedByteArray = files.member(&"table/hidden_items")
	var hidden: Dictionary = {}
	for at: int in range(0, rows.size() - HIDDEN_ROW + 1, HIDDEN_ROW):
		hidden[rows.decode_u16(at + 6)] = [rows.decode_u16(at), rows[at + 2]]
	for number: int in _maps:
		for sign: Dictionary in (_maps[number]["events"] as Gen4Events).signs:
			var which: int = int(sign["script"]) - HIDDEN_ITEMS
			if int(sign["kind"]) == Gen4Events.SignKind.HIDDEN_ITEM and int(hidden.get(which, [0])[0]) > 0:
				var id: int = hidden_id(which)
				if not _found.has(id):
					_found[id] = {"kind": KIND_ITEM, "operands": [], "fields": {"item": hidden[which][0], "quantity": maxi(1, hidden[which][1]), "hidden": true}, "paths": []}
				(_found[id]["paths"] as Array).append({"conds": [], "map": Vector2i(0, number), "cell": Vector2i(int(sign["x"]), int(sign["z"]))})


func _shelf(files: Gen4Files, which: int) -> Array:
	var stock: Array[int] = Gen4ScriptGoods.listed(files, _data.id, &"mart_specialties", which)
	if which == COMMON_SHELF:
		var table: PackedByteArray = files.member(&"table/mart_common")
		stock.assign(range(0, table.size() - 3, 4).map(func(at: int) -> int: return table.decode_u16(at)))
	return stock.map(func(item: int) -> Dictionary: return {"item": item, "price": int(_data.item(item).get("price", 0))})


func _read_trade(files: Gen4Files, fields: Dictionary) -> void:
	var row: PackedByteArray = files.member(Gen4ScriptMoves.TRADES.get(_family, &"fld_trade"), fields["trade"])
	for field: String in _traded:
		fields[field] = row.decode_u32(_traded[field])


func _read_prizes(files: Gen4Files, first: int) -> void:
	var table: PackedByteArray = files.member(&"table/corner_prizes")
	var paths: Array = _found[first]["paths"]
	_found.erase(first)
	for index: int in table.size() / 4:
		_found[pack_event_id(KIND_PRIZE, TABLE_GROUP, index, 0)] = {
			"kind": KIND_PRIZE, "operands": [], "paths": paths, "fields": {"item": table.decode_u16(index * 4), "quantity": 1, "price": table.decode_u16(index * 4 + 2)}}


static func hidden_id(which: int) -> int: ## By the script's number past [constant HIDDEN_ITEMS].
	return pack_event_id(KIND_ITEM, TABLE_GROUP, which >> 8, which & 0xFF)


func _link_distortion(files: Gen4Files) -> void: ## No warp joins the Distortion World's floors: lifts and leaps do, taken for solved.
	var floors := Gen4FieldPuzzleDistortionData.new(files)
	for number: int in range(Gen4FieldFeatures.DISTORTION[0], Gen4FieldFeatures.DISTORTION[1] + 1):
		for to: int in [number, floors.above(number), floors.below(number)]:
			_story.links.append({"at": [Gen2WorldStory.place(Vector2i(0, number))], "requires": [], "to": Gen2WorldStory.place(Vector2i(0, to))})


func _find_links() -> void:
	for link: Dictionary in _story.links:
		if (link["to"] as Array).size() == 4 and int(link["to"][2]) < 0: # A warp of that map's.
			link["to"] = _beyond(int(link["to"][1]), int(link["to"][3]))
	_story.links = _story.links.filter(func(link: Dictionary) -> bool: return _maps.has(int(link["to"][1])))


## The cartridge still has maps nothing leads to, Diamond's gyms in Platinum among them: what is on them is left out.
func _drop_unused() -> void:
	var live: Dictionary = _live_maps()
	for number: int in _maps.keys():
		if not live.has(number):
			_maps.erase(number)
	for id: int in _found.keys():
		_found[id]["paths"] = (_found[id]["paths"] as Array).filter(func(path: Dictionary) -> bool: return live.has(path["map"].y))
		if (_found[id]["paths"] as Array).is_empty():
			_found.erase(id)
	var stays: Callable = func(row: Dictionary) -> bool: return live.has(int(row["at"][0][1]))
	_story.setters = _story.setters.filter(stays)
	_story.links = _story.links.filter(stays)
	_story.gates = _story.gates.filter(func(gate: Dictionary) -> bool: return live.has(int(gate["map"][1])))


## One gift that two scripts of a map hold, each spending what the other asks for, is one site: a patch changes both.
func _join_twins() -> void:
	var held: Dictionary = {}
	for id: int in _found.keys():
		var site: Dictionary = _found[id]
		if not site.has("at") or not site.has("after"):
			continue
		var alike: Array = held.get_or_add([site["kind"], site["paths"][0]["map"], site["fields"]], [])
		var twin: int = alike.find_custom(func(other: Dictionary) -> bool:
			return (site["paths"][0]["conds"] + other["paths"][0]["conds"]).any(func(asked: String) -> bool: return _spent(asked, site["after"]) and _spent(asked, other["after"])))
		if twin < 0:
			alike.append(site)
			continue
		(alike[twin]["paths"] as Array).append_array(site["paths"])
		(alike[twin]["operands"] as Array).append_array(site["operands"])
		_found.erase(id)


static func _spent(asked: String, after: Dictionary) -> bool: ## Whether a script that writes [param after] leaves that untrue.
	if asked.begins_with("!"):
		return after.has(asked.substr(1))
	var key: String = asked.get_slice("=", 0)
	return asked.contains("=") and not key.contains("@") and not after.has(asked) and after.keys().any(func(fact: String) -> bool: return fact.begins_with(key + "="))


func _live_maps() -> Dictionary: ## Those some warp, script or border leads to from the first.
	var next: Dictionary = {}
	for link: Dictionary in _story.links:
		next.get_or_add(int(link["at"][0][1]), []).append(int(link["to"][1]))
	var beside: Dictionary = {}
	for number: int in _maps:
		for warp: Dictionary in (_maps[number]["events"] as Gen4Events).warps:
			if _ground.leads_out(number, Vector2i(int(warp["x"]), int(warp["z"]))):
				next.get_or_add(number, []).append(int(warp["map"]))
		if _ground.shares_matrix(number):
			beside.get_or_add(_ground.matrix_of(number), []).append(number)
	var out: Dictionary = {}
	var pending: Array = [Gen2WorldProgression.start_map(_data).y]
	while not pending.is_empty():
		var number: int = pending.pop_back()
		if out.has(number) or not _maps.has(number):
			continue
		out[number] = true
		pending.append_array(next.get(number, []))
		pending.append_array(beside.get(_ground.matrix_of(number), []) if _ground.shares_matrix(number) else [])
	return out


## A var that some places add one to, and none sets back, is as high as the places done with; any other sum may be anything.
func _count_up() -> void:
	var adding: Dictionary = {}
	var reset: Dictionary = {}
	for setter: Dictionary in _story.setters:
		for fact: String in setter["sets"]:
			if fact.ends_with("=+"):
				adding.get_or_add(fact.trim_suffix("=+"), []).append(setter)
			elif fact.ends_with("=0"):
				reset[fact.trim_suffix("=0")] = true
	for key: String in adding:
		var places: Array = []
		for setter: Dictionary in adding[key]:
			if not places.has(setter["at"][0]):
				places.append(setter["at"][0])
		var counts: bool = not reset.has(key) and places.size() >= COUNTERS[0] and places.size() <= COUNTERS[1]
		var first: int = COUNTED | adding.keys().find(key) << 4
		for setter: Dictionary in adding[key]:
			setter["sets"] = ["e:%d" % (first | places.find(setter["at"][0]))] if counts else [key + "=*"]
		for done: int in range(1, 1 << places.size()) if counts else []:
			var facts: Array = range(places.size()).filter(func(place: int) -> bool: return done >> place & 1 != 0).map(func(place: int) -> String: return "e:%d" % (first | place))
			_story.add_setter(["%s=%d" % [key, facts.size()]], facts, [])
			for base: int in _count_starts(key):
				_story.add_setter(["%s=%d" % [key, base + facts.size()]], facts + ["%s=%d" % [key, base]], [])


func _count_starts(_key: String) -> Array: ## The values besides 0 that a var is counted up from.
	return []


func _shape_story() -> void:
	_count_up()
	for fact: String in _story.initial:
		_told[fact.trim_prefix("!")] = true
	for setter: Dictionary in _story.setters:
		for fact: String in setter["sets"]:
			_told[fact.trim_prefix("!")] = true
	for number: int in _maps:
		for object: Dictionary in (_maps[number]["events"] as Gen4Events).objects:
			_shape_object(Vector2i(0, number), object)
	_story.merge_gates()
	for row: Dictionary in _story.setters + _story.links:
		for place: Array in (row["at"] as Array).duplicate():
			(row["at"] as Array).append_array(_elsewhere.get(place, []))


## A scene on arrival may walk the player past what is closed, from whichever way they came in.
func _read_arrival(root: Dictionary, nodes: Array[Dictionary]) -> void:
	var map: Vector2i = root["map"]
	for node: Dictionary in nodes:
		if node["name"] != "apply_movement" or node["values"][0] != Gen4Object.PLAYER:
			continue
		var moved: Vector2i = node["known"]["moved"] + _paths.walked(node["values"][1])
		if moved == Vector2i.ZERO:
			continue
		for warp: Dictionary in (_maps[map.y]["events"] as Gen4Events).warps:
			var from := Vector2i(int(warp["x"]), int(warp["z"]))
			if _ground.bare(map.y, from + moved):
				_story.links.append({"at": [Gen2WorldStory.place(map, from)], "requires": (node["known"]["c"] as Dictionary).keys(), "to": Gen2WorldStory.place(map, from + moved)})


func _beyond(number: int, warp: int) -> Array: ## Where a warp comes out.
	var warps: Array[Dictionary] = (_maps[number]["events"] as Gen4Events).warps if _maps.has(number) else []
	return [0, number, int(warps[warp]["x"]), int(warps[warp]["z"])] if warp < warps.size() else [0, number]


## Whoever never walks fills a square until the flag that hides them is set, or a script stands them elsewhere.
func _shape_object(map: Vector2i, object: Dictionary) -> void:
	var cell := Vector2i(int(object["x"]), int(object["z"]))
	if _obstacles.has(int(object["gfx"])):
		_story.add_obstacle(map, cell, _obstacles[int(object["gfx"])])
		return
	var movement: int = int(object["movement"])
	if Gen4ObjectMind.WANDERS.has(movement) or movement >= Gen4ObjectMind.BACK_AND_FORTH and movement < Gen4ObjectMind.FIRST_ROUND + Gen4ObjectMind.ROUNDS.size() or not _ground.bare(map.y, cell):
		return
	var hidden: String = _paths.flag(int(object["flag"]), map)
	var closing: Array = ["!" + hidden] if int(object["flag"]) != 0 and _told.has(hidden) else []
	var who: Array = [map.y, int(object["id"])]
	if _moved.has(who):
		closing.append("!" + _aside(map, who[1]))
	if closing.is_empty():
		_story.add_wall(map, cell)
	else:
		_story.add_gate(map, [cell], closing)


# --- What opens the ground -------------------------------------------------------------------------------------

func badge_for_engine_flag(flag: int) -> int: ## A script asks for a badge by its number.
	return flag


func badge_for_move(move: int) -> int:
	return int(Gen4FieldMoves.BADGES[move][int(Gen4Layout.family(_data.id) == &"heartgold")]) if Gen4FieldMoves.BADGES.has(move) else -1


func move_for_hm_item(item: int) -> int:
	return Gen4BagRules.machine_move(_data, item) if item >= FIRST_HM and item < FIRST_HM + HMS else 0


func field_move_for_item(item: int) -> int:
	return Gen4WorldGround.BIKE if item == BICYCLE else move_for_hm_item(item)


func field_hm_items() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(FIRST_HM, FIRST_HM + HMS).filter(func(item: int) -> bool: return item_sources().has(item)))
	return out


func _machines() -> Array[int]:
	return field_hm_items() + ([BICYCLE] as Array[int])


# --- What a mod's patches change --------------------------------------------------------------------------------

## A `scr_seq` member with what a mod's patches put in its operands.
func patched(member: int, bytes: PackedByteArray) -> PackedByteArray:
	if _patched.is_empty():
		_operands_at(0)
		for at: int in _by_operand:
			_patched.get_or_add(at >> Gen4ScriptPaths.OFFSET_BITS, []).append(at)
	if not _patched.has(member):
		return bytes
	bytes = bytes.duplicate()
	var decoder: NdsScript = _language()
	for at: int in _patched[member]:
		for site: Array in _by_operand[at]:
			var value: Variant = check(site[0]).get(site[1])
			if value != null and value != _rows[site[0]].get(site[1]):
				_write(bytes, decoder, at & (1 << Gen4ScriptPaths.OFFSET_BITS) - 1, site[2], int(value))
	return bytes


## What a mod puts in the place of one of the three first Pokémon, `{species, level}` and more; empty while none does.
static func starter(source: GameData, species: int) -> Dictionary:
	return source.gen4_sites().site_of(KIND_STARTER, "species", species) if source.gen4_sites() != null else {}


static func traded(site: Dictionary, row: PackedByteArray, places: Dictionary[String, int] = TRADED) -> PackedByteArray: ## A trade's row as [param site] has it.
	if site.is_empty():
		return row
	var out: PackedByteArray = row.duplicate()
	for field: String in places:
		out.encode_u32(places[field], int(site[field]))
	return out


func _language() -> NdsScript:
	return Gen4Script.of(Gen4Layout.family(_data.id))


static func _write(bytes: PackedByteArray, decoder: NdsScript, at: int, operand: int, value: int) -> void:
	var opcode: int = bytes.decode_u16(at)
	at += 2
	for kind: String in decoder.layouts[opcode].left(operand):
		at += int(NdsScript.WIDTHS[kind])
	if bytes.decode_u16(at) < PokeScriptPaths.VARS_START: # A var is given its value elsewhere.
		bytes.encode_u16(at, value & 0xFFFF)


func table_check(kind: StringName, index: int) -> Dictionary: ## The site of a table's row, as mods leave it; empty for one no script reads.
	return check(pack_event_id(kind, TABLE_GROUP, index, 0))
