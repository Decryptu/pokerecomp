class_name Gen3WorldCatalog
extends Gen2WorldCatalog # Generation 3's sites, each with the script operands that carry it, and the story its scripts write.

const STD_OBTAIN: int = 0
const STD_FIND: int = 1
const STD_RECEIVED: int = 9 # FireRed's, which only tells of an item already in the bag.
const HIDDEN_ITEM: int = 7
const TRANSFERRED: int = 0x4001 # `VAR_TEMP_TRANSFERRED_SPECIES`; the lab has another use for it.
const TRICK_DOOR: int = 0x8C
const BOULDER_SWITCH: int = 0x20 # What a boulder rolls onto starts the trigger there, whatever its var says.
const DYNAMIC: int = 0x7F
const TABLE_GROUP: int = 0xFF # The map group of a site that is a table's row.
const HALF: int = 23 # A script offset's bits below the one that marks an event's id.
const OAKS_LAB := Vector2i(4, 3)
const BIKES: Dictionary = {&"ruby": {259: Gen3WorldReachability.MACH_BIKE, 272: Gen3WorldReachability.ACRO_BIKE}, &"emerald": {259: Gen3WorldReachability.MACH_BIKE, 272: Gen3WorldReachability.ACRO_BIKE}, &"firered": {}}
const WARPS: Array[String] = ["warp", "warpsilent", "warpdoor", "warpteleport", "warpspinenter", "warpmossdeepgym", "warpwhitefade", "setwarp", "setdynamicwarp", "setholewarp", "setescapewarp", "warphole"]
const SETTING_NATIVES: Dictionary = {"GameClear": "clear", "EnterHallOfFame": "clear", "EnableNationalPokedex": "national", "SetUnlockedPokedexFlags": ""} # What a special leaves for a script to ask about.
const NAMING: Dictionary = {"bufferspeciesname": ["species", 1], "showmonpic": ["species", 0], "playmoncry": ["species", 0], "bufferitemname": ["item", 1], "setvar": ["species", 1]} # What else in a site's script spells its content out.
const COUNTED_VARS: Dictionary = {&"ruby": [0x4022, 0x40B4], &"emerald": [0x4022, 0x40B4], &"firered": []} # Steps on Sootopolis' ice and days at sea, which no script writes.
const SAILS: Dictionary = { # Mr. Briney's boat, which the scripts row over the connections between two maps.
	&"ruby": [[[0, 19], [0, 11, 12, 8]], [[0, 11], [0, 19, 12, 52]], [[0, 11], [0, 24, 21, 26]], [[0, 24], [0, 11, 12, 8]]],
	&"emerald": [[[0, 19], [0, 11, 12, 8]], [[0, 11], [0, 19, 12, 52]], [[0, 11], [0, 24, 21, 26]], [[0, 24], [0, 11, 12, 8]]], &"firered": []}

var _flow: Gen3ScriptFlow
var _engine: StringName
var _found: Dictionary = {} # Sites by id, each path to one still apart.
var _changes: Array[Dictionary] = [] # What scripts do to a map's cells: `{map, cell, shut, conds}`.
var _given: Dictionary = {} # What the root being read hands out, by field and value, to its site.
var _elsewhere: Dictionary = {} # The places a script stands an object in, by its own.
var _moved: Dictionary = {} # Objects a script puts elsewhere for good, by map, to the conditions of each time.
var _by_operand: Dictionary = {} # Script offset to `[id, field, operand]`s, of rows a mod may patch.
var _marts: Dictionary = {}
var _headers: Dictionary = {}
var _ground: Gen3WorldReachability


func scan() -> void:
	_engine = Gen3FieldInput.ENGINES[_data.id]
	_flow = Gen3ScriptFlow.new(_data)
	_begin_story()
	_ground = Gen3WorldReachability.build(_data)
	for root: Dictionary in _flow.roots() + _doors():
		if root["kind"] == &"coord" and _ground.behavior_at(root["map"], root["cell"]) == BOULDER_SWITCH and _engine == &"firered":
			root["conds"] = ["m:%d" % Gen3FieldActions.STRENGTH]
			root.erase("trigger")
		_read(root, _flow.walk(root))
	_scan_tables()
	_link_rivals()
	for id: int in _found:
		_settle(id, _found[id])
	_shape_story()
	_found = {}
	_flow = null


func _doors() -> Array[Dictionary]: # The Trick House's, whose script is their metatile's own.
	var out: Array[Dictionary] = []
	var at: int = _data.world_native_script_offset("trick_house_door")
	for header: Dictionary in _data.world_map_headers() if at > 0 else []:
		var map := Vector2i(int(header["group"]), int(header["number"]))
		for cell: Vector2i in _ground.cells_of(map, TRICK_DOOR):
			out.append({"at": at, "map": map, "cell": cell, "kind": &"sign", "conds": []})
	return out


func _begin_story() -> void: # `EventScript_ResetAllMapFlags`.
	for node: Dictionary in _flow.walk({"at": _data.world_native_script_offset("new_game"), "map": -Vector2i.ONE, "kind": &"map", "conds": []}):
		var operands: Array = node["row"]["operands"]
		match String(node["row"]["command"]):
			"setflag": _story.initial.append(_flow.flag(int(operands[0]), -Vector2i.ONE))
			"setvar": _story.initial.append("%s=%d" % [_flow.variable(int(operands[0]), -Vector2i.ONE), int(operands[1])])


	for counted: int in COUNTED_VARS[_engine]:
		_story.setters.append({"sets": ["%s=*" % _flow.variable(counted, -Vector2i.ONE)], "requires": [], "at": []})


func _read(root: Dictionary, nodes: Array[Dictionary]) -> void:
	_given = {}
	for node: Dictionary in nodes:
		var operands: Array = node["row"]["operands"]
		var vars: Dictionary = node["known"]["v"]
		match String(node["row"]["command"]):
			"callstd", "gotostd": _read_standard(root, node, int(operands[0]))
			"additem": _add_item(root, node, _written(int(operands[0]), node["at"], 0, vars), _written(int(operands[1]), node["at"], 1, vars))
			"givemon": _add_mon(root, node, KIND_GIFT, {"species": 0, "level": 1})
			"giveegg": _add_mon(root, node, KIND_GIFT, {"species": 0})
			"setwildbattle": _add_mon(root, node, KIND_STATIC, {"species": 0, "level": 1})
			"pokemart": _add_mart(root, node, Gen3Layout.rom_offset(int(operands[0])))
			"special", "specialvar": _read_special(root, node, Gen3SpecialNames.of(_engine, int(operands.back())))
			"checkpartymove": _add_obstacle(root, int(operands[0]))
			_: _read_change(root, node)
	for node: Dictionary in nodes:
		_read_naming(node["at"], node["row"])
	if root["kind"] == &"coord":
		_read_push(root, nodes)


func _read_naming(at: int, command: Dictionary) -> void:
	var named: Array = NAMING.get(command["command"], [])
	if named.is_empty() or command["command"] == "setvar" and int(command["operands"][0]) != TRANSFERRED:
		return
	var id: int = int(_given.get([named[0], int(command["operands"][named[1]])], -1))
	if id >= 0 and (command["command"] != "setvar" or _found[id]["kind"] != KIND_STARTER):
		_carry(id, named[0], {"at": at, "operand": named[1]})


static func _written(operand: int, at: int, index: int, vars: Dictionary) -> Dictionary: # Where the value a command reads was written, `{value, at, operand}`; empty for one no script spells out.
	if operand < Gen3ScriptFlow.VARS_START:
		return {"value": operand, "at": at, "operand": index}
	var known: Dictionary = vars.get(operand, {})
	return {"value": int(known[Gen3ScriptFlow.Mark.VALUE]), "at": int(known[Gen3ScriptFlow.Mark.AT]), "operand": 1} if int(known.get(Gen3ScriptFlow.Mark.AT, -1)) >= 0 else {}


func _read_standard(root: Dictionary, node: Dictionary, standard: int) -> void:
	var vars: Dictionary = node["known"]["v"]
	var item: Dictionary = _written(Gen3ScriptHost.VAR_0X8000, 0, 0, vars)
	if item.is_empty() or standard not in [STD_OBTAIN, STD_FIND, STD_RECEIVED]:
		return
	if standard == STD_RECEIVED:
		var gave: Dictionary = node["known"]["gave"]
		if int(gave.get("item", 0)) == item["value"]:
			_carry(site_id(KIND_ITEM, int(gave["at"])), "item", item)
		return
	_add_item(root, node, item, _written(Gen3ScriptHost.VAR_0X8001, 0, 0, vars))
	if standard == STD_FIND and root["kind"] == &"object":
		_set_facts(root, node["known"], [_hiding_flag(root, Gen3ScriptFlow.LAST_TALKED, vars)])


func _add_item(root: Dictionary, node: Dictionary, item: Dictionary, count: Dictionary) -> void:
	if item.is_empty() or int(item["value"]) <= 0 or bool(node["known"]["money"]):
		return
	var kind: StringName = KIND_PRIZE if int(node["known"]["coins"]) != 0 else KIND_ITEM
	var id: int = _find(root, node, kind, item, "item")
	_found[id]["fields"]["quantity"] = maxi(1, int(count.get("value", 1)))
	if not count.is_empty():
		_carry(id, "quantity", count)
	var space: Dictionary = node["known"]["space"]
	if int(space.get("item", 0)) == int(item["value"]):
		_carry(id, "item", {"at": space["at"], "operand": 0})


func _add_mon(root: Dictionary, node: Dictionary, kind: StringName, places: Dictionary) -> void:
	var vars: Dictionary = node["known"]["v"]
	var operands: Array = node["row"]["operands"]
	var species: Dictionary = _written(int(operands[0]), node["at"], 0, vars)
	if species.is_empty():
		return
	if kind == KIND_GIFT:
		kind = KIND_STARTER if _engine == &"firered" and root["map"] == OAKS_LAB else KIND_PRIZE if int(node["known"]["coins"]) != 0 else kind
	var id: int = _find(root, node, kind, species, "species")
	_found[id]["beside"] = vars.values()
	_found[id]["fields"]["species"] = _data.gen3_species_number(int(species["value"]))
	for field: String in places:
		var written: Dictionary = _written(int(operands[places[field]]), node["at"], places[field], vars)
		if field != "species" and not written.is_empty():
			_found[id]["fields"][field] = written["value"]
			_carry(id, field, written)


func _find(root: Dictionary, node: Dictionary, kind: StringName, written: Dictionary, field: String) -> int:
	var id: int = site_id(kind, int(written["at"]))
	if not _found.has(id):
		_found[id] = {"kind": kind, "at": int(written["at"]), "fields": {field: int(written["value"])}, "operands": [], "paths": []}
	_carry(id, field, written)
	_given.get_or_add([field, int(written["value"])], id)
	(_found[id]["paths"] as Array).append({"conds": (node["known"]["c"] as Dictionary).keys(), "map": root["map"], "cell": _cell_of(root)})
	if int(node["known"]["coins"]) > 0:
		_found[id]["fields"]["price"] = int(node["known"]["coins"])
	return id


func _carry(id: int, field: String, written: Dictionary) -> void:
	var operand: Array = [field, int(written["at"]), int(written["operand"])]
	if _found.has(id) and not (_found[id]["operands"] as Array).has(operand):
		(_found[id]["operands"] as Array).append(operand)


func _add_mart(root: Dictionary, node: Dictionary, at: int) -> void:
	var stock: Array = _data.world_script_data("marts", at).get("entries", [])
	if stock.is_empty():
		return
	var id: int = site_id(KIND_SHOP, at)
	if not _found.has(id):
		_found[id] = {"kind": KIND_SHOP, "at": at, "fields": {"items": stock.map(func(item: int) -> Dictionary: return {"item": item, "price": int(_data.item(item).get("price", 0))}), "mart": at}, "operands": [], "paths": []}
	(_found[id]["paths"] as Array).append({"conds": (node["known"]["c"] as Dictionary).keys(), "map": root["map"], "cell": _cell_of(root)})


func _read_special(root: Dictionary, node: Dictionary, special: String) -> void:
	var known: Dictionary = node["known"]
	if SETTING_NATIVES.has(special):
		var what: String = SETTING_NATIVES[special]
		_set_facts(root, known, ["e:%d" % Gen3ScriptFlow.NATIONAL if what != "clear" else "e:%d" % int(Gen3PartySpecials.GAME_CLEAR_FLAG[_engine])])
		return
	match special:
		"CreateInGameTradePokemon":
			var index: int = Gen3ScriptFlow.value_of(known["v"], Gen3ScriptHost.VAR_0X8004)
			var trade: Dictionary = Gen3FieldAssets.trade_row(_data, index) if index >= 0 else {}
			if not trade.is_empty():
				_add_table_row(root, node, KIND_TRADE, index, {"trade": index, "species": trade["species"], "requested_species": trade["requested"], "item": trade["item"]})
		"ChooseStarter":
			for index: int in 3:
				_add_table_row(root, node, KIND_STARTER, index, {"species": Gen3PartySpecials.STARTERS[_engine][index], "level": Gen3BattleSpecials.STARTER_LEVEL})
		"CableCarWarp":
			var down: int = Gen3ScriptFlow.value_of(known["v"], Gen3ScriptHost.VAR_0X8004)
			_story.links.append({"at": [_place(root)], "requires": (known["c"] as Dictionary).keys(), "to": [19, 0 if down > 0 else 1, 6, 4]})
		"DoSeagallopFerryScene":
			var harbour: int = Gen3ScriptFlow.value_of(known["v"], Gen3ScriptHost.VAR_0X8006)
			for row: Array in Gen3SeagallopScreen.HARBOURS if harbour < 0 else [Gen3SeagallopScreen.HARBOURS[mini(harbour, Gen3SeagallopScreen.HARBOURS.size() - 1)]]:
				_story.links.append({"at": [_place(root)], "requires": (known["c"] as Dictionary).keys(), "to": row})


func _add_table_row(root: Dictionary, node: Dictionary, kind: StringName, index: int, fields: Dictionary) -> void:
	var id: int = pack_event_id(kind, TABLE_GROUP, index, 0)
	if not _found.has(id):
		_found[id] = {"kind": kind, "fields": fields, "operands": [], "paths": []}
	(_found[id]["paths"] as Array).append({"conds": (node["known"]["c"] as Dictionary).keys(), "map": root["map"], "cell": _cell_of(root)})


func _add_obstacle(root: Dictionary, move: int) -> void:
	if root["kind"] == &"object" and move in Gen3FieldMoves.HMS:
		_story.add_obstacle(root["map"], root["cell"], move)


func _read_change(root: Dictionary, node: Dictionary) -> void:
	var name: String = node["row"]["command"]
	var operands: Array = node["row"]["operands"]
	var known: Dictionary = node["known"]
	var map: Vector2i = root["map"]
	match name:
		"setflag":
			if badge_for_engine_flag(int(operands[0])) >= 0:
				var id: int = _find(root, node, KIND_BADGE, {"value": operands[0], "at": node["at"], "operand": 0}, "badge")
				_found[id]["fields"]["badge"] = badge_for_engine_flag(int(operands[0]))
			else:
				_set_facts(root, known, [_flow.flag(int(operands[0]), map)])
		"clearflag": _set_facts(root, known, ["!" + _flow.flag(int(operands[0]), map)])
		"setvar", "setorcopyvar", "copyvar", "addvar", "subvar": _read_var(root, known, name, operands)
		"removeobject": _set_facts(root, known, [_hiding_flag(root, int(operands[0]), known["v"])])
		"setobjectxyperm", "copyobjectxytoperm":
			_moved.get_or_add("%d:%d:%d" % [map.x, map.y, int(operands[0])], []).append((known["c"] as Dictionary).keys())
			if name == "setobjectxyperm" and operands.slice(1).all(func(value: int) -> bool: return value < Gen3ScriptFlow.VARS_START):
				_stand_elsewhere(map, int(operands[0]), Vector2i(int(operands[1]), int(operands[2])))
		"setmetatile":
			if operands.slice(0, 2).all(func(value: int) -> bool: return value < Gen3ScriptFlow.VARS_START):
				_changes.append({"map": map, "cell": Vector2i(int(operands[0]), int(operands[1])), "behavior": int(_data.world_metatile(map.x, map.y, int(operands[2])).get("behavior", 0)) & 0xFF, "shut": int(operands[3]) != 0, "conds": (known["c"] as Dictionary).keys(), "at": _place(root), "loading": root["kind"] == &"map"})
		"setmaplayoutindex":
			var swapped: Dictionary = _story.layouts.get_or_add("%d:%d" % [map.x, map.y], {"ids": [], "always": false})
			if not (swapped["ids"] as Array).has(int(operands[0])):
				(swapped["ids"] as Array).append(int(operands[0]))
			swapped["always"] = swapped["always"] or root["kind"] == &"map" and (known["c"] as Dictionary).is_empty()
		"setdivewarp":
			_story.links.append({"at": [_place(root)], "requires": (known["c"] as Dictionary).keys() + ["m:%d" % Gen3FieldActions.DIVE], "to": _landing(operands)})
		_:
			if name in WARPS:
				_story.links.append({"at": [_place(root)], "requires": (known["c"] as Dictionary).keys(), "to": _landing(operands)})


func _stand_elsewhere(map: Vector2i, local_id: int, cell: Vector2i) -> void:
	for object: Dictionary in _header(map)["events"]["objects"]:
		if int(object["local_id"]) == local_id:
			_elsewhere.get_or_add([map.x, map.y, int(object["x"]), int(object["y"])], []).append([map.x, map.y, cell.x, cell.y])


func _read_var(root: Dictionary, known: Dictionary, name: String, operands: Array) -> void:
	var id: int = int(operands[0])
	if id >= Gen3ScriptFlow.SPECIAL_VARS:
		return
	var value: int = int(operands[1]) if name == "setvar" else Gen3ScriptFlow.value_of(known["v"], int(operands[1]))
	if name in ["addvar", "subvar"]:
		var held: int = Gen3ScriptFlow.value_of(known["v"], id)
		value = held + (int(operands[1]) if name == "addvar" else -value) if held >= 0 else -1
	_set_facts(root, known, ["%s=%s" % [_flow.variable(id, root["map"]), str(value) if value >= 0 else "*"]])


func _hiding_flag(root: Dictionary, local_id: int, vars: Dictionary) -> String: # `RemoveObjectEventByLocalIdAndMap` sets it.
	var id: int = Gen3ScriptFlow.value_of(vars, local_id)
	for object: Dictionary in _header(root["map"])["events"]["objects"]:
		if int(object["local_id"]) == id and int(object.get("flag", 0)) != 0:
			return _flow.flag(int(object["flag"]), root["map"])
	return ""


func _header(map: Vector2i) -> Dictionary:
	if not _headers.has(map):
		_headers[map] = _data.world_map_header(map.x, map.y)
	return _headers[map]


func _set_facts(root: Dictionary, known: Dictionary, facts: Array) -> void:
	_story.add_setter(facts.filter(func(fact: String) -> bool: return not fact.is_empty()), (known["c"] as Dictionary).keys(), [_place(root)])


static func _cell_of(root: Dictionary) -> Variant:
	return root.get("cell", null)


static func _place(root: Dictionary) -> Array:
	return Gen2WorldStory.place(root["map"], _cell_of(root))


func _landing(operands: Array) -> Array: # A warp's own numbers, or the warp event it names.
	var map := Vector2i(int(operands[0]), int(operands[1]))
	if operands.size() < 5:
		return [map.x, map.y]
	var warps: Array = _header(map).get("events", {}).get("warps", [])
	if int(operands[2]) < warps.size():
		return [map.x, map.y, int(warps[int(operands[2])]["x"]), int(warps[int(operands[2])]["y"])]
	return [map.x, map.y] if int(operands[3]) >= Gen3ScriptFlow.VARS_START else [map.x, map.y, int(operands[3]), int(operands[4])]


func _read_push(root: Dictionary, nodes: Array[Dictionary]) -> void: # A trigger that walks the player off and leaves everything as it was shuts its cell, and leads where it walks them.
	var settled: Dictionary = _flow.settles(nodes, func(node: Dictionary) -> bool:
		var name: String = node["row"]["command"]
		return name in WARPS or name == "trainerbattle" or name.begins_with("set") and name.ends_with("var") and int(node["row"]["operands"][0]) == int(root.get("trigger", -1)))
	for node: Dictionary in nodes:
		var operands: Array = node["row"]["operands"]
		if node["row"]["command"] != "applymovement" or int(operands[0]) != Gen3ScriptFlow.PLAYER or settled.has(node["node"]):
			continue
		var moved: Vector2i = _flow.walked(Gen3Layout.rom_offset(int(operands[1])))
		if moved == Vector2i.ZERO:
			continue
		var conds: Array = (node["known"]["c"] as Dictionary).keys()
		_story.add_gate(root["map"], [root["cell"]], conds, true)
		moved += node["known"]["moved"] + root["cell"]
		if _ground.bare(root["map"], moved):
			_story.links.append({"at": [_place(root)], "requires": conds, "to": [root["map"].x, root["map"].y, moved.x, moved.y]})


func _scan_tables() -> void:
	for header: Dictionary in _data.world_map_headers():
		var map := Vector2i(int(header["group"]), int(header["number"]))
		var objects: int = (header["events"]["objects"] as Array).size()
		var signs: Array = header["events"]["backgrounds"]
		for index: int in signs.size():
			if int(signs[index]["kind"]) == HIDDEN_ITEM and int(signs[index].get("item", 0)) > 0:
				_found[pack_event_id(KIND_ITEM, map.x, map.y, objects + index)] = {"kind": KIND_ITEM, "operands": [], "event_index": objects + index,
					"fields": {"item": int(signs[index]["item"]), "quantity": maxi(1, int(signs[index].get("quantity", 1))), "hidden": true},
					"paths": [{"conds": [], "map": map, "cell": Vector2i(int(signs[index]["x"]), int(signs[index]["y"]))}]}


func _link_rivals() -> void: # In Oak's lab each ball's script also names the one the rival takes.
	var balls: Array = _found.keys().filter(func(id: int) -> bool: return _found[id]["kind"] == KIND_STARTER and _found[id].has("beside"))
	for id: int in balls:
		for written: Dictionary in _found[id]["beside"]:
			for other: int in balls:
				if other != id and int(written.get(Gen3ScriptFlow.Mark.AT, -1)) >= 0 and _data.gen3_species_number(int(written.get(Gen3ScriptFlow.Mark.VALUE, 0))) == int(_found[other]["fields"]["species"]):
					_carry(other, "species", {"at": written[Gen3ScriptFlow.Mark.AT], "operand": 1})


func _settle(id: int, found: Dictionary) -> void: # What every path to it asks for, and where it is when they all start in one place.
	var out: Dictionary = {"id": id, "kind": found["kind"], "operands": found["operands"]}
	out.merge(found["fields"])
	if found.has("at"):
		out.merge({"bank": int(found["at"]) >> HALF, "address": int(found["at"]) & (ID_EVENT_BIT - 1)})
	if found.has("event_index"):
		out["event_index"] = found["event_index"]
	var paths: Array = found["paths"]
	var conds: Array = paths[0]["conds"]
	for path: Dictionary in paths:
		conds = conds.filter(func(condition: String) -> bool: return (path["conds"] as Array).has(condition))
	out["requires"] = _requirements_of(conds)
	if paths.all(func(path: Dictionary) -> bool: return path["map"] == paths[0]["map"]):
		out["map"] = paths[0]["map"]
		if paths[0]["cell"] != null and not _elsewhere.has(Gen2WorldStory.place(paths[0]["map"], paths[0]["cell"])) and paths.all(func(path: Dictionary) -> bool: return path["cell"] == paths[0]["cell"]):
			out["cell"] = paths[0]["cell"]
	_store(out)


func _plausible(_row: Dictionary) -> bool: # Every row was read by the command it belongs to.
	return true


func _shape_story() -> void:
	_ground = Gen3WorldReachability.build(_data, _story)
	for sail: Array in SAILS[_engine]:
		_story.links.append({"at": [sail[0]], "requires": [], "to": sail[1]})
	for header: Dictionary in _data.world_map_headers():
		var map := Vector2i(int(header["group"]), int(header["number"]))
		for object: Dictionary in header["events"]["objects"]:
			_shape_object(map, object)
	_shape_cells()
	_story.merge_gates()
	for row: Dictionary in _story.setters + _story.links:
		for place: Array in (row["at"] as Array).duplicate():
			(row["at"] as Array).append_array(_elsewhere.get(place, []))


func _shape_cells() -> void: # A block a map rewrites as it loads shuts its cell while what it asks for holds; one a script clears opens it.
	var by_cell: Dictionary = {}
	for change: Dictionary in _changes:
		by_cell.get_or_add([change["map"], change["cell"]], []).append(change)
	for key: Array in by_cell:
		_shape_door(key[0], key[1], by_cell[key])
		var opening: Array = by_cell[key].filter(func(change: Dictionary) -> bool: return not _shuts(change))
		var shutting: Array = by_cell[key].filter(func(change: Dictionary) -> bool: return _shuts(change) and change["loading"])
		var bare: bool = _ground.bare(key[0], key[1]) and not _ground.carries_off(_ground.behavior_at(key[0], key[1]))
		if opening.is_empty() if not bare else shutting.is_empty():
			continue
		var cleared: String = "c:%d:%d:%d:%d" % [key[0].x, key[0].y, key[1].x, key[1].y]
		for change: Dictionary in opening:
			_story.add_setter([cleared], change["conds"], [change["at"]])
		for change: Dictionary in shutting if bare else [{"conds": []}]:
			_story.add_gate(key[0], [key[1]], change["conds"] + ["!" + cleared])


func _shuts(change: Dictionary) -> bool:
	return change["shut"] or _ground.carries_off(int(change["behavior"]))


func _shape_door(map: Vector2i, cell: Vector2i, changes: Array) -> void: # A warp is none until its cell is a door.
	for warp: Dictionary in _header(map)["events"]["warps"]:
		if Vector2i(int(warp["x"]), int(warp["y"])) != cell or _ground.leads_out(_ground.behavior_at(map, cell)) or _header(Vector2i(int(warp["group"]), int(warp["number"]))).is_empty():
			continue
		for change: Dictionary in changes:
			if _ground.leads_out(int(change["behavior"])):
				var opened: String = "c:%d:%d:%d:%d" % [map.x, map.y, cell.x, cell.y]
				_story.add_setter([opened], change["conds"], [change["at"]])
				_story.links.append({"at": [[map.x, map.y, cell.x, cell.y]], "requires": [opened], "to": _landing([warp["group"], warp["number"], warp["warp_id"], 0, 0])})


func _shape_object(map: Vector2i, object: Dictionary) -> void: # One who never walks fills a cell until the flag that hides it is set, or a script stands it elsewhere.
	if not object.has("movement_type") or bool(_data.world_movement_type(int(object["movement_type"])).get("ranged", false)) or not _ground.bare(map, Vector2i(int(object["x"]), int(object["y"]))):
		return
	var cell := Vector2i(int(object["x"]), int(object["y"]))
	if _story.obstacle_at(map, cell) != 0:
		return
	var closing: Array = [] if int(object.get("flag", 0)) == 0 else ["!" + _flow.flag(int(object["flag"]), map)]
	var moves: Array = _moved.get("%d:%d:%d" % [map.x, map.y, int(object["local_id"])], [])
	if moves.any(func(conds: Array) -> bool: return conds.is_empty()):
		return
	if not moves.is_empty():
		moves.sort_custom(func(first: Array, second: Array) -> bool: return first.size() < second.size())
		closing.append(Gen2WorldStory.negate(moves[0][0]))
	if closing.is_empty():
		_story.add_wall(map, cell)
	else:
		_story.add_gate(map, [cell], closing)


static func site_id(kind: StringName, at: int) -> int:
	return pack_id(kind, at >> HALF, at & (ID_EVENT_BIT - 1))


func badge_for_engine_flag(flag: int) -> int:
	var badge: int = flag - int(Gen3PartyScreen.BADGE_FLAGS[Gen3FieldInput.ENGINES[_data.id]])
	return badge if badge >= 0 and badge < 8 else -1


func badge_for_hm_item(_item: int) -> int: # A script asks for the badge itself.
	return -1


func badge_for_move(move: int) -> int:
	var engine: StringName = Gen3FieldInput.ENGINES[_data.id]
	var row: int = (Gen3PartyScreen.FIELD_MOVES[engine] as Array).find(move)
	return row if row >= 0 and row < int(Gen3PartyScreen.BADGE_MOVES[engine]) else -1


func move_for_hm_item(item: int) -> int:
	var number: int = item - Gen3FieldMoves.HM01
	return Gen3FieldMoves.HMS[number] if number >= 0 and number < Gen3FieldMoves.HMS.size() else 0


func field_move_for_item(item: int) -> int:
	return move_for_hm_item(item) if move_for_hm_item(item) > 0 else int(BIKES[Gen3FieldInput.ENGINES[_data.id]].get(item, 0))


func field_hm_items() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(Gen3FieldMoves.HM01, Gen3FieldMoves.HM01 + Gen3FieldMoves.HMS.size()).filter(func(item: int) -> bool: return item_sources().has(item)))
	return out


func _machines() -> Array[int]:
	var out: Array[int] = field_hm_items()
	out.assign(out + (BIKES[Gen3FieldInput.ENGINES[_data.id]] as Dictionary).keys())
	return out


func rewritten(at: int, row: Dictionary) -> Dictionary: # A script command with what a mod's patches put in its operands.
	if _by_operand.is_empty():
		for id: int in _rows:
			for operand: Array in _rows[id].get("operands", []):
				_by_operand.get_or_add(int(operand[1]), []).append([id, String(operand[0]), int(operand[2])])
	for site: Array in _by_operand.get(at, []):
		var value: Variant = check(site[0]).get(site[1])
		if value == _rows[site[0]].get(site[1]) or value == null:
			continue
		match site[1]:
			"species": value = _data.gen3_species_id(int(value))
			"badge": value = int(Gen3PartyScreen.BADGE_FLAGS[Gen3FieldInput.ENGINES[_data.id]]) + int(value)
		row["operands"][site[2]] = int(value)
	return row


func site_of(kind: StringName, field: String, value: int) -> Dictionary: # The site the cartridge gives that value, as mods leave it.
	for id: int in _by_kind.get(kind, []):
		if int(_rows[id].get(field, -1)) == value:
			return check(id)
	return {}


func stocked(at: int, row: Dictionary) -> Dictionary: # The same for a shop's shelf.
	var shelf: Dictionary = check(site_id(KIND_SHOP, at))
	return row if shelf.is_empty() else {"entries": shelf["items"]}


func buried(group: int, number: int, events: Dictionary) -> Dictionary: # And for the items hidden on a map.
	var objects: int = (events["objects"] as Array).size()
	var signs: Array = events["backgrounds"]
	for index: int in signs.size():
		if int(signs[index]["kind"]) == HIDDEN_ITEM:
			var site: Dictionary = check(pack_event_id(KIND_ITEM, group, number, objects + index))
			signs[index].merge({"item": int(site.get("item", signs[index]["item"])), "quantity": int(site.get("quantity", 1))}, true)
	return events
