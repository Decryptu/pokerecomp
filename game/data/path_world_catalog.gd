class_name PokePathCatalog
extends Gen2WorldCatalog # A catalog read off the paths a [PokeScriptPaths] walks: each site keeps the script operands that carry it, which a mod's patch then rewrites.

const TABLE_GROUP: int = 0xFF # The map group of a site that is a table's row.
const HALF: int = 23 # A script address's bits below the one that marks an event's id.

var _found: Dictionary = {} # Sites by id, each path to one still apart.
var _given: Dictionary = {} # What the root being read hands out, by field and value, to its site.
var _elsewhere: Dictionary = {} # The places a script stands an object in, by its own.
var _by_operand: Dictionary = {} # Script address to `[id, field, operand]`s, of rows a mod may patch.


func scan() -> void: # Reads the cartridge's maps and scripts into the rows and the story.
	pass


static func _written(operand: int, at: int, index: int, vars: Dictionary) -> Dictionary: # Where the value a command reads was written, `{value, at, operand}`; empty for one no script spells out.
	if operand < PokeScriptPaths.VARS_START:
		return {"value": operand, "at": at, "operand": index}
	var known: Dictionary = vars.get(operand, {})
	return {"value": int(known[PokeScriptPaths.Mark.VALUE]), "at": int(known[PokeScriptPaths.Mark.AT]), "operand": 1} if int(known.get(PokeScriptPaths.Mark.AT, -1)) >= 0 else {}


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


func _add_item(root: Dictionary, node: Dictionary, item: Dictionary, count: Dictionary) -> void:
	if item.is_empty() or int(item["value"]) <= 0 or bool(node["known"]["money"]):
		return
	var kind: StringName = KIND_PRIZE if int(node["known"]["coins"]) != 0 else KIND_ITEM
	var id: int = _find(root, node, kind, item, "item")
	_found[id]["fields"]["quantity"] = maxi(1, int(count.get("value", 1)))
	if not count.is_empty():
		_carry(id, "quantity", count)
	var space: Dictionary = node["known"]["space"]
	if space.has("at") and int(space.get("item", 0)) == int(item["value"]):
		_carry(id, "item", {"at": space["at"], "operand": 0})


func _carry(id: int, field: String, written: Dictionary) -> void:
	var operand: Array = [field, int(written["at"]), int(written["operand"])]
	if _found.has(id) and not (_found[id]["operands"] as Array).has(operand):
		(_found[id]["operands"] as Array).append(operand)


func _add_table_row(root: Dictionary, node: Dictionary, kind: StringName, index: int, fields: Dictionary) -> void:
	var id: int = pack_event_id(kind, TABLE_GROUP, index, 0)
	if not _found.has(id):
		_found[id] = {"kind": kind, "fields": fields, "operands": [], "paths": []}
	(_found[id]["paths"] as Array).append({"conds": (node["known"]["c"] as Dictionary).keys(), "map": root["map"], "cell": _cell_of(root)})


func _set_facts(root: Dictionary, known: Dictionary, facts: Array) -> void:
	_story.add_setter(facts.filter(func(fact: String) -> bool: return not fact.is_empty()), (known["c"] as Dictionary).keys(), root.get("places", [_place(root)]))


static func _cell_of(root: Dictionary) -> Variant:
	return root.get("cell", null)


static func _place(root: Dictionary) -> Array:
	return Gen2WorldStory.place(root["map"], _cell_of(root))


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


static func site_id(kind: StringName, at: int) -> int:
	return pack_id(kind, at >> HALF, at & (ID_EVENT_BIT - 1))


func badge_for_hm_item(_item: int) -> int: # A script asks for the badge itself.
	return -1


func site_of(kind: StringName, field: String, value: int) -> Dictionary: # The site the cartridge gives that value, as mods leave it.
	for id: int in _by_kind.get(kind, []):
		if int(_rows[id].get(field, -1)) == value:
			return check(id)
	return {}


func _operands_at(at: int) -> Array:
	if _by_operand.is_empty():
		for id: int in _rows:
			for operand: Array in _rows[id].get("operands", []):
				_by_operand.get_or_add(int(operand[1]), []).append([id, String(operand[0]), int(operand[2])])
	return _by_operand.get(at, [])
