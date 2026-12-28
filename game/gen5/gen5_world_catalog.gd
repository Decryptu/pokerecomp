class_name Gen5WorldCatalog
extends Gen4WorldCatalog
## Unova's sites and story, read as Generation 4's are. A map is `(0, zone)`, its rails a block of squares of their own.

const HIDDEN_MACHINES: Array[int] = [420, 425]
const CLEARED: int = 2400
const DIVE: int = 291
const OFFER: Dictionary[String, int] = {"species": 4, "requested_species": 92, "item": 76} ## Where a trade's row has them.

var _later: Array[Dictionary] = [] ## `{map, script, conds}` of what a script has the next zone start with.


func _family_of(id: StringName) -> StringName:
	return Gen5Layout.family(id)


func _new_ground(files: Gen4Files) -> Gen4WorldGround:
	_traded = OFFER
	_obstacles = {Gen5FieldUses.TREE: Gen4FieldMoves.Id.CUT}
	for gfx: int in Gen5FieldPushing.BOULDERS:
		_obstacles[gfx] = Gen4FieldMoves.Id.STRENGTH
	Gen5Script.of(_family, -1)
	for zone: int in _maps: # Before the threads ask for them.
		Gen5Script.of(_family, zone)
	return Gen5WorldGround.new(files, _data.id, _maps)


func _new_paths(files: Gen4Files) -> Gen4ScriptPaths:
	return Gen5ScriptPaths.new(files, _data.id, (_ground as Gen5WorldGround).homes)


func _new_game() -> int:
	return Gen5ScriptHost.NEW_GAME


func _absorb(part: Gen4WorldCatalog) -> void:
	super(part)
	_later.append_array((part as Gen5WorldCatalog)._later)


func _read_rest() -> void:
	var read: Dictionary = {}
	while not _later.is_empty():
		var next: Dictionary = {} # By zone and script, what every way to it asks for.
		for one: Dictionary in _later:
			var key := Vector2i(one["map"].y, one["script"])
			if not read.has(key) and _maps.has(key.x):
				next[key] = (next[key] as Array).filter(func(condition: String) -> bool: return (one["conds"] as Array).has(condition)) if next.has(key) else one["conds"]
		read.merge(next)
		_later.clear()
		if not next.is_empty():
			_spread(func(part: Gen4WorldCatalog) -> void: (part as Gen5WorldCatalog)._read_later(next))


func _read_later(scripts: Dictionary) -> void:
	var out: Array[Dictionary] = []
	for key: Vector2i in scripts:
		if _maps.has(key.x):
			_note(out, _maps[key.x]["header"], key.y, {"map": Vector2i(0, key.x), "kind": &"map", "conds": scripts[key]})
	for root: Dictionary in out:
		_read(root)


func _roots(number: int, header: Dictionary, events: Gen4Events) -> Array[Dictionary]:
	var machine: StringName = (_ground as Gen5WorldGround).machine(_data.gen4_files(), number)
	if machine == &"subway": # Its long talks lead nowhere else.
		return []
	var out: Array[Dictionary] = super(number, header, events)
	if not machine.is_empty() or Gen5FieldPuzzle.number_of(_data.gen4_files(), number) >= 0: # It starts the rest.
		for script: int in range(1, NdsScript.entries(_paths.member(header["scripts"])).size() + 1):
			if not out.any(func(root: Dictionary) -> bool: return root["script"] == script):
				_note(out, header, script, {"map": Vector2i(0, number), "kind": &"sign", "conds": []})
	return out


func _read(root: Dictionary) -> void:
	var setters: int = _story.setters.size()
	var links: int = _story.links.size()
	super(root)
	_once(_story.setters, setters)
	_once(_story.links, links)
	if Gen5ItemScripts.is_hidden(root["script"]):
		for id: int in _here:
			_found[id]["fields"]["hidden"] = true


func _count_starts(key: String) -> Array:
	var out: Dictionary = {}
	for setter: Dictionary in _story.setters:
		for fact: String in setter["sets"]:
			if fact.begins_with(key + "=") and fact.get_slice("=", 1).is_valid_int() and not (setter["at"] as Array).is_empty():
				out[fact.get_slice("=", 1).to_int()] = true
	return out.keys()


static func _once(rows: Array, from: int) -> void: ## Drops the repeated ones of those from there on.
	var seen: Dictionary = {}
	for row: Dictionary in rows.slice(from):
		seen[row] = true
	rows.resize(from)
	rows.append_array(seen.keys())


func _add_mon(root: Dictionary, node: Dictionary, kind: StringName, levelled: bool) -> void:
	var first: Array = _choices(node["values"][0], node["at"], node["known"]["v"], node["places"][0])
	super(root, node, KIND_STARTER if not first.is_empty() and int(first[0]["value"]) in Gen5StarterMons.SPECIES else kind, levelled)


func _read_change(root: Dictionary, node: Dictionary) -> void:
	var values: PackedInt32Array = node["values"]
	var known: Dictionary = node["known"]
	var map: Vector2i = root["map"]
	match String(node["name"]):
		"set_game_completed": _set_facts(root, known, ["e:%d" % CLEARED])
		"dex_give_national": _set_facts(root, known, ["e:%d" % Gen4ScriptPaths.NATIONAL])
		"obj_init_npc_tile":
			var people: Array[Dictionary] = (_maps[map.y]["events"] as Gen4Events).objects
			if values[0] < people.size():
				_stand_elsewhere(root, known, int(people[values[0]]["id"]), Vector2i(values[2], values[4]))
		"actor_walk_route" when values[0] != Gen4Object.PLAYER: _stand_elsewhere(root, known, values[0], Vector2i(values[1], values[2]))
		"set_position": _stand_elsewhere(root, known, PokeScriptPaths.value_of(known["v"], values[0]), Vector2i(values[1], values[3]))
		_: super(root, node)


func _read_way(root: Dictionary, node: Dictionary) -> void:
	var values: PackedInt32Array = node["values"]
	var conds: Array = (node["known"]["c"] as Dictionary).keys()
	match String(node["name"]):
		"warp":
			_add_link(root, conds, PackedInt32Array([_zone(values[0]), values[2], values[3]]))
			if node["known"].has(Gen5ScriptPaths.RESERVED):
				_later.append({"map": Vector2i(0, _zone(values[0])), "script": node["known"][Gen5ScriptPaths.RESERVED], "conds": conds})
		"floors":
			for at: int in range(0, values.size(), 3):
				_add_link(root, conds, PackedInt32Array([_zone(values[at]), values[at + 1], values[at + 2]]))
		"call_league_lift_warp": _add_link(root, conds, PackedInt32Array([Gen5FieldPuzzleStatue.BELOW, Gen5FieldPuzzleLift.STANDS.x, Gen5FieldPuzzleLift.STANDS.z]))
		"hidden_hollow_call_warp_in": _add_link(root, conds, PackedInt32Array([Gen5Grottoes.ZONE, Gen5Grottoes.ARRIVAL.x, Gen5Grottoes.ARRIVAL.z]))
		"call_diving" when values[0] != 0: _add_link(root, conds, PackedInt32Array([Gen5FieldChanges.BAY, Gen4Matrix.NO_LAND, 0]))
		_: super(root, node)


func _zone(number: int) -> int:
	return (_ground as Gen5WorldGround).zone_of(number)


func _find_links() -> void:
	super()
	for dive: Vector3i in Gen5FieldChanges.DIVES if _maps.has(Gen5FieldChanges.BAY) else []:
		var from: Array = Gen2WorldStory.place(Vector2i(0, Gen5FieldChanges.BAY), Vector2i(dive.x, dive.y))
		_story.links.append({"at": [from], "requires": ["m:%d" % DIVE], "to": [0, dive.z]})


func _scan_hidden(_files: Gen4Files) -> void: ## Each has a script of its own.
	pass


func _shelf(files: Gen4Files, which: int) -> Array:
	return Gen5MartGoods.shelf(files, _data.id, which).map(func(item: int) -> Dictionary: return {"item": item, "price": int(_data.item(item).get("price", 0))})


func _settle(id: int, found: Dictionary) -> void:
	super(id, found)
	if _rows.has(id) and _rows[id].has("cell") and (_rows[id]["cell"] as Vector2i).x >= Gen5WorldGround.RAILS * Gen4WorldGround.SIDE:
		_rows[id].erase("cell")


func badge_for_move(_move: int) -> int: ## None is asked for.
	return -1


func move_for_hm_item(item: int) -> int:
	return Gen5Bag.machine_move(_data, item) if item >= HIDDEN_MACHINES[0] and item <= HIDDEN_MACHINES[1] else 0


func _language() -> NdsScript:
	return Gen5Script.of(Gen5Layout.family(_data.id), -1)
