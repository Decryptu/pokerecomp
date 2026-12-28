class_name Gen2WorldProgression
extends RefCounted

## Whether a proposed placement can still be finished: one closure over the
## [Gen2WorldCatalog], its [Gen2WorldStory] and the regions of
## [Gen2WorldReachability]. A check or a story script counts once its place is
## reached and its conditions hold, what it sets holds from then on, and a gate
## opens once a condition closing it flips. Answers with the first critical
## check that never became reachable.

const REASON_UNREACHABLE: StringName = &"unreachable_check"
const REASON_NO_CATALOG: StringName = &"missing_catalog"

const MAX_ROUNDS: int = 512
## The change every badge raises, which flags, counts and HM badges wait on.
const BADGE_KEY: String = "#badge"
const OWNED_KEY: String = "#owned"

## `Gen2WorldSpawn`'s new-game map; Generation 1's is `NewGameWarp`'s row.
const START_MAP := Vector2i(Gen2WorldSpawn.NEW_BARK_GROUP, Gen2WorldSpawn.PLAYERS_HOUSE_2F)


static func start_map(data: GameData) -> Vector2i:
	if data.generation == RomRegistry.GEN1:
		return Vector2i(0, int(data.gen1_new_game_warp().get("map", 0)))
	if data.generation == RomRegistry.GEN3:
		return Gen3NewGame.first_map(data)
	if data.generation == RomRegistry.GEN4:
		var starts: Dictionary = Gen4Code.of(&"gen4/gen4_field").STARTS
		return Vector2i(0, int(starts.get(Gen4Layout.family(data.id), starts[&"platinum"])[0][0]))
	if data.generation == RomRegistry.GEN5:
		return Vector2i(0, int(Gen4Code.of(&"gen5/gen5_field").STARTS[Gen5Layout.family(data.id)]))
	return START_MAP


## Where a new game stands, as a [Gen2WorldStory] place.
static func start_place(data: GameData) -> Array:
	if data.generation == RomRegistry.GEN1:
		var warp: Dictionary = data.gen1_new_game_warp()
		return [0, int(warp.get("map", 0)), int(warp.get("x", 0)), int(warp.get("y", 0))]
	if data.generation in [RomRegistry.GEN3, RomRegistry.GEN4, RomRegistry.GEN5]:
		return Gen2WorldStory.place(start_map(data))
	return Gen2WorldStory.place(START_MAP, Gen2WorldSpawn.HOME_CELL)


## Cache directory to the scratch cache, overlay, catalog, graph and plan.
static var _scratch: Dictionary = {}


## Drops the scratch caches. For a test that rewrote a cache under the same path.
static func reset() -> void:
	_scratch.clear()


## Validates [param patches], check id to the fields a mod proposes, WITHOUT
## installing them: rows resolve through an overlay of this call's own. Answers
## `{ok, reached, critical, missing: {check, requirement, kind}}`, deterministic.
static func validate(data: GameData, patches: Dictionary = {}) -> Dictionary:
	var scratch: Dictionary = _prepared(data, patches)
	if scratch.is_empty():
		return {"ok": false, "reason": REASON_NO_CATALOG, "reached": 0, "critical": 0}
	return _answer(_run(scratch))


## The check ids, ascending, [param patches] reaches with [param held] (`{items, badges}`)
## in hand from the start; `{"item": 0}` and `{"badge": -1}` sites hand nothing.
static func reachable(data: GameData, patches: Dictionary = {}, held: Dictionary = {}) -> Dictionary:
	var scratch: Dictionary = _prepared(data, patches)
	if scratch.is_empty():
		return {"reached": []}
	var reached: Array = (_run(scratch, held)["reached_rows"] as Dictionary).keys()
	reached.sort()
	return {"reached": reached}


static func _prepared(data: GameData, patches: Dictionary) -> Dictionary:
	if data == null:
		return {}
	if not _scratch.has(data.directory):
		var opened: GameData = GameData.open_directory(data.directory)
		if opened == null:
			return {}
		var fresh := Gen2ContentOverlay.new()
		opened.set_content_overlay(fresh)
		var catalog: Gen2WorldCatalog = opened.catalog()
		var plan: Dictionary = _plan(catalog)
		plan["wild"] = _wild_places(opened)
		_scratch[data.directory] = {
			"overlay": fresh, "catalog": catalog, "start": start_place(opened),
			"walk": Gen2WorldReachability.build(opened, catalog.story()),
			"plan": plan,
		}
	var scratch: Dictionary = _scratch[data.directory]
	var overlay: Gen2ContentOverlay = scratch["overlay"]
	overlay.clear_owner(&"progression")
	var ids: Array = patches.keys()
	ids.sort()
	for id: Variant in ids:
		overlay.patch(
			Gen2ContentOverlay.KIND_CHECK, &"progression", int(id), patches[id]
		)
	return scratch


## What no placement changes: rows' places and conditions, the setters read,
## what can be set at all, the new game's facts, the gates each change opens.
static func _plan(catalog: Gen2WorldCatalog) -> Dictionary:
	var story: Gen2WorldStory = catalog.story()
	var rows: Dictionary = {}
	var read: Dictionary = {}
	for row: Dictionary in catalog.rows():
		var conds: Array = []
		for requirement: Variant in row.get("requires", []):
			var condition: String = Gen2WorldStory.condition_of(requirement)
			if not condition.is_empty():
				conds.append(condition)
				read[_read_key(condition)] = true
		var place: Array = _place_of(row)
		rows[int(row["id"])] = {"conds": conds, "places": [] if place.is_empty() else [place]}
	var gate_index: Dictionary = {}
	for index: int in story.gates.size():
		for list: Array in story.gates[index]["closing"]:
			for condition: String in list:
				var flip: String = _flip_key(condition)
				read[flip] = true
				_index(gate_index, flip, index)
				if flip.begins_with("b:") or flip.begins_with("f:"):
					_index(gate_index, BADGE_KEY, index)
	for link: Dictionary in story.links:
		for condition: String in link["requires"]:
			read[_read_key(condition)] = true
	var initial: Dictionary = {}
	var first: Dictionary = {}
	for fact: String in story.initial:
		initial[fact] = true
		if fact.begins_with("v:"):
			first[Gen2WorldStory.var_key(fact)] = fact.get_slice("=", 1).to_int()
	var setters: Array = _setters_read(story, read)
	var settable: Dictionary = {}
	for setter: Dictionary in setters:
		for fact: String in setter["sets"]:
			settable[_read_key(fact)] = true
	return {
		"rows": rows, "setters": setters, "settable": settable, "initial": initial, "first": first, "tests": {}, "negated": {},
		"gates": story.gates, "items": catalog.item_sources(), "links": story.links,
		"gate_index": gate_index, "badge_of": {}, "moves_of": {}, "transient": story.transient,
	}


## Each map's grass and cave species, catchable with nothing in hand.
static func _wild_places(data: GameData) -> Array:
	var out: Array = []
	if data.generation == RomRegistry.GEN3:
		for header: Dictionary in data.world_map_headers():
			var found: Dictionary = {}
			_note_species(data.world_encounter(&"land", int(header["group"]), int(header["number"])).get("slots", []), found)
			if not found.is_empty():
				out.append([[int(header["group"]), int(header["number"])], found.keys()])
		return out
	if data.generation >= RomRegistry.GEN4:
		for site: Dictionary in data.world_encounter_sites():
			var walked: Dictionary = {}
			if site["method"] == &"grass":
				_note_species(data.world_encounter(&"grass", 0, int(site["number"])).get("slots", []), walked)
			if not walked.is_empty():
				out.append([[0, int(site["number"])], walked.keys()])
		return out
	for map: Gen2WorldMap in data.world_maps():
		var species: Dictionary = {}
		_note_species(data.world_encounter(&"grass", map.group, map.number).get("slots", []), species)
		if not species.is_empty():
			out.append([Gen2WorldStory.place(Vector2i(map.group, map.number)), species.keys()])
	return out


static func _note_species(slots: Variant, species: Dictionary) -> void:
	for slot: Variant in slots if slots is Array else []:
		if slot is Array:
			_note_species(slot, species)
		elif slot is Dictionary and int((slot as Dictionary).get("species", 0)) > 0:
			species[int((slot as Dictionary)["species"])] = true


static func _owned_count(state: Dictionary) -> int:
	var left: Array = []
	for ground: Array in state["wild"]:
		if not _stands(state, [ground[0]]):
			left.append(ground)
			continue
		for species: int in ground[1]:
			state["owned"][species] = true
	state["wild"] = left
	return (state["owned"] as Dictionary).size()


## The change that can flip [param condition]: its negation, or any scene.
static func _flip_key(condition: String) -> String:
	if condition.begins_with("v:"):
		return Gen2WorldStory.var_key(condition)
	return condition.get_slice("=", 0) if condition.begins_with("s:") \
		else Gen2WorldStory.negate(condition)


static func _read_key(condition: String) -> String: # What a setter writes for it: a var is asked for in more ways than it is set.
	return Gen2WorldStory.var_key(condition) if condition.begins_with("v:") else condition


static func _index(index: Dictionary, key: String, value: int) -> void:
	var list: Array = index.get(key, [])
	if not list.has(value):
		list.append(value)
	index[key] = list


static func _place_of(row: Dictionary) -> Array:
	if not row.has("map"):
		return []
	var map: Vector2i = row["map"]
	return Gen2WorldStory.place(map, row.get("cell", null))


static func _setters_read(story: Gen2WorldStory, read: Dictionary) -> Array:
	var kept: Dictionary = {}
	var grew: bool = true
	while grew:
		grew = false
		for index: int in story.setters.size():
			if kept.has(index) or not _read_any(story.setters[index]["sets"], read):
				continue
			kept[index] = true
			grew = true
			for condition: String in story.setters[index]["requires"]:
				read[_read_key(condition)] = true
	var out: Dictionary = {}
	for index: int in story.setters.size():
		if kept.has(index):
			_merge_setter(out, story.setters[index], read)
	return out.values()


static func _merge_setter(out: Dictionary, setter: Dictionary, read: Dictionary) -> void: # One for all that set the same on the same conditions, with its places together and no fact nobody reads.
	var sets: Array = setter["sets"].filter(func(fact: String) -> bool: return _read_any([fact], read))
	var key: Array = [setter["requires"], sets]
	if not out.has(key):
		out[key] = {"conds": setter["requires"], "sets": sets, "places": (setter["at"] as Array).duplicate()}
	elif (setter["at"] as Array).is_empty() or (out[key]["places"] as Array).is_empty():
		out[key]["places"] = []
	else:
		(out[key]["places"] as Array).append_array(setter["at"])


static func _read_any(sets: Array, read: Dictionary) -> bool:
	for fact: String in sets:
		if read.has(fact) or read.has(fact.get_slice("=", 0)):
			return true
	return false


## The closure, answering with its final state. A task, a row or a setter,
## waits for its place, then on its first condition that does not hold.
static func _run(scratch: Dictionary, held: Dictionary = {}) -> Dictionary:
	var catalog: Gen2WorldCatalog = scratch["catalog"]
	var plan: Dictionary = scratch["plan"]
	var rows: Array = catalog.rows()
	rows.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
		return int(first["id"]) < int(second["id"])
	)
	var tasks: Array = _tasks(plan, rows)
	var placed := PackedByteArray()
	placed.resize(tasks.size())
	var state: Dictionary = {
		"catalog": catalog, "plan": plan, "items": {}, "badges": {},
		"facts": (plan["initial"] as Dictionary).duplicate(), "scenes": {},
		"walk": scratch["walk"], "start": scratch["start"], "moves": {}, "open": {},
		"changed": {}, "blocked": {}, "tasks": tasks, "placed": placed, "reached_rows": {},
		"rows": rows, "fresh": [], "new_items": [], "teaching": [], "usable": {},
		"owned": {}, "wild": plan["wild"],
	}
	for item: Variant in held.get("items", []):
		state["items"][int(item)] = true
		(state["new_items"] as Array).append(int(item))
	for badge: Variant in held.get("badges", []):
		state["badges"][int(badge)] = true
	_refresh_moves(state)
	state["moves"] = state["usable"]
	if not plan.has("closed"):
		plan["closed"] = _closed_at_start(state)
	var closed: Dictionary = (plan["closed"] as Dictionary).duplicate()
	for gate: int in (plan["gates"] as Array).size():
		if not closed.has(gate):
			state["open"][gate] = true
	_reflood(state)
	var links: Dictionary = {"": range((plan["links"] as Array).size())}
	var changed: Variant = null
	for _round: int in MAX_ROUNDS:
		_open_gates(state, closed, changed)
		_open_links(state, links, changed)
		if changed == null or (changed as Dictionary).has(BADGE_KEY) or not (state["new_items"] as Array).is_empty():
			_refresh_moves(state)
		if changed != null:
			_unblock(state, changed)
		var grew: bool = not (state["fresh"] as Array).is_empty()
		_place_fresh(state)
		if grew and (state["blocked"] as Dictionary).has(OWNED_KEY):
			state["changed"][OWNED_KEY] = true
		changed = state["changed"]
		state["changed"] = {}
		if not (changed as Dictionary).is_empty() or grew:
			continue
		## A new move set's graph is taken once nothing else moves.
		if state["usable"] == state["moves"]:
			break
		state["moves"] = state["usable"]
		_reflood(state)
	return state


## One task per row, then the setters, in the order `tasks_at` numbers them by.
static func _tasks(plan: Dictionary, rows: Array) -> Array:
	var out: Array = rows.map(func(row: Dictionary) -> Dictionary:
		var fixed: Dictionary = (plan["rows"] as Dictionary).get(int(row["id"]), {})
		return {"conds": fixed.get("conds", []), "places": fixed.get("places", []), "row": row})
	out.append_array(plan["setters"])
	return out


## The first critical check never reached, as `missing`.
static func _answer(state: Dictionary) -> Dictionary:
	var catalog: Gen2WorldCatalog = state["catalog"]
	var reached: Dictionary = state["reached_rows"]
	var critical: Array = (state["rows"] as Array).filter(func(row: Dictionary) -> bool:
		return catalog.is_progression(row))
	for row: Dictionary in critical:
		if not reached.has(int(row["id"])):
			return {
				"ok": false, "reason": REASON_UNREACHABLE,
				"reached": reached.size(), "critical": critical.size(),
				"missing": {
					"check": int(row["id"]), "kind": StringName(row["kind"]),
					"requirement": _blocker(state, row),
				},
			}
	return {"ok": true, "reached": reached.size(), "critical": critical.size(), "missing": {}}


static func _reflood(state: Dictionary) -> void:
	var walk: Gen2WorldReachability = state["walk"]
	var built: Dictionary = walk.graph(state["moves"])
	var reached := PackedByteArray()
	reached.resize(int(built["count"]))
	Gen2WorldReachability.spread(
		built, reached, Array(walk.place_nodes(built, state["start"])), state["open"], state["fresh"]
	)
	state["graph"] = built
	state["reached"] = reached


static func _closed_at_start(state: Dictionary) -> Dictionary:
	var closed: Dictionary = {}
	var gates: Array = state["plan"]["gates"]
	for index: int in gates.size():
		var lists: Array = []
		for list: Array in gates[index]["closing"]:
			if _all_hold_at_start(state, list):
				lists.append(list)
		if not lists.is_empty():
			closed[index] = lists
	return closed


static func _all_hold_at_start(state: Dictionary, list: Array) -> bool:
	for condition: String in list:
		if not _holds_at_start(state, condition):
			return false
	return true


static func _holds_at_start(state: Dictionary, condition: String) -> bool:
	var initial: Dictionary = state["plan"]["initial"]
	if condition.begins_with("s:"):
		return initial.has(condition) or condition.ends_with("=0")
	if condition.begins_with("v:"):
		return Gen2WorldStory.var_holds(condition, _first_value(state, Gen2WorldStory.var_key(condition)))
	if condition.begins_with("!"):
		return not initial.has(condition.substr(1))
	if condition.begins_with("b:") or (condition.begins_with("f:") and _badge_of_flag(state, condition) >= 0):
		return false
	return initial.has(condition)


static func _first_value(state: Dictionary, key: String) -> int: # What a new game writes to a var last, or zero.
	return int((state["plan"]["first"] as Dictionary).get(key, 0))


static func _var_holds(state: Dictionary, condition: String) -> bool: # Any value the story has given it so far, or that something outside the scripts could.
	var tests: Dictionary = state["plan"]["tests"]
	if not tests.has(condition):
		var asked: String = Gen2WorldStory.var_key(condition)
		tests[condition] = {"key": asked, "known": {"*": true}, "free": not (state["plan"]["settable"] as Dictionary).has(asked) \
			or Gen2WorldStory.var_holds(condition, _first_value(state, asked))}
	var test: Dictionary = tests[condition]
	if test["free"]:
		return true
	var known: Dictionary = test["known"]
	for value: String in (state["scenes"] as Dictionary).get(test["key"], {}):
		if not known.has(value):
			known[value] = Gen2WorldStory.var_holds(condition, value.to_int())
		if known[value]:
			return true
	return false


## Opens each closed gate [param changed] reaches (all at first) whose lists all flipped.
static func _open_gates(state: Dictionary, closed: Dictionary, changed: Variant) -> void:
	var candidates: Array = closed.keys()
	if changed != null:
		var index: Dictionary = state["plan"]["gate_index"]
		var asked: Dictionary = {}
		for key: String in changed:
			for gate: int in index.get(key, []):
				asked[gate] = true
		candidates = asked.keys().filter(func(gate: int) -> bool: return closed.has(gate))
	for gate: int in candidates:
		var lists: Array = []
		for list: Array in closed[gate]:
			if not _any_flipped(state, list):
				lists.append(list)
		closed[gate] = lists
		if lists.is_empty():
			closed.erase(gate)
			Gen2WorldReachability.open_gate(state["graph"], state["reached"], gate, state["open"], state["fresh"])


static func _any_flipped(state: Dictionary, list: Array) -> bool:
	for condition: String in list:
		if _flipped(state, condition):
			return true
	return false


static func _open_links(state: Dictionary, pending: Dictionary, changed: Variant) -> void: # [param pending] by the change each waits on.
	var base: int = (state["plan"]["gates"] as Array).size()
	for key: String in [""] if changed == null else (changed as Dictionary).keys():
		var asked: Array = pending.get(key, [])
		pending.erase(key)
		for index: int in asked:
			var unmet: String = _first_unmet(state, state["plan"]["links"][index]["requires"])
			if not unmet.is_empty():
				pending.get_or_add(unmet, []).append(index)
				continue
			Gen2WorldReachability.open_gate(
				state["graph"], state["reached"], base + index, state["open"], state["fresh"]
			)


## Whether a closing condition no longer holds: its negation holds, or the
## map's scene moved off it to other than the push's own step.
static func _flipped(state: Dictionary, condition: String) -> bool:
	if condition.begins_with("s:"):
		var map: String = condition.get_slice("=", 0)
		var transient: Dictionary = state["plan"]["transient"]
		for value: Variant in (state["scenes"] as Dictionary).get(map, {}):
			var fact: String = map + "=" + str(value)
			if fact != condition and not transient.has(fact):
				return true
		return false
	if condition.begins_with("i:"):
		return false
	var negated: Dictionary = state["plan"]["negated"]
	if not negated.has(condition):
		negated[condition] = Gen2WorldStory.negate(condition)
	return _holds(state, negated[condition])


## Whether [param condition] can hold: a fact set or one no script sets (the
## engine's own), an item in hand or on no check, a badge for its flag.
static func _holds(state: Dictionary, condition: String) -> bool:
	var plan: Dictionary = state["plan"]
	if condition.begins_with("v:"):
		return _var_holds(state, condition)
	if condition.begins_with("i:"):
		var item: int = condition.substr(2).to_int()
		return (state["items"] as Dictionary).has(item) or not (plan["items"] as Dictionary).has(item)
	if condition.begins_with("!i:") or condition.begins_with("!b:"):
		return true
	if condition.begins_with("b:"):
		return (state["badges"] as Dictionary).size() >= condition.substr(2).to_int()
	if condition.begins_with("o:"):
		return _owned_count(state) >= condition.substr(2).to_int()
	if condition.begins_with("m:"):
		return (state["usable"] as Dictionary).has(condition.substr(2).to_int())
	if condition.begins_with("x:"):
		return false
	if condition.begins_with("f:") and _badge_of_flag(state, condition) >= 0:
		return (state["badges"] as Dictionary).has(_badge_of_flag(state, condition))
	if (state["facts"] as Dictionary).has(condition) or not (plan["settable"] as Dictionary).has(condition):
		return true
	if condition.begins_with("!"):
		return not (plan["initial"] as Dictionary).has(condition.substr(1))
	return condition.begins_with("s:") and condition.ends_with("=0")


static func _badge_of_flag(state: Dictionary, condition: String) -> int:
	var flag: int = condition.trim_prefix("!").substr(2).to_int()
	var known: Dictionary = state["plan"]["badge_of"]
	if not known.has(flag):
		known[flag] = (state["catalog"] as Gen2WorldCatalog).badge_for_engine_flag(flag)
	return int(known[flag])


## The change the first unmet condition waits on, or empty when all hold.
static func _first_unmet(state: Dictionary, conds: Array) -> String:
	var catalog: Gen2WorldCatalog = state["catalog"]
	for condition: String in conds:
		if not _holds(state, condition):
			if condition.begins_with("o:"):
				return OWNED_KEY
			var counted: bool = condition.begins_with("b:") \
				or (condition.begins_with("f:") and _badge_of_flag(state, condition) >= 0)
			return BADGE_KEY if counted else _read_key(condition)
		if condition.begins_with("i:"):
			var badge: int = catalog.badge_for_hm_item(condition.substr(2).to_int())
			if badge >= 0 and not (state["badges"] as Dictionary).has(badge):
				return BADGE_KEY
	return ""


static func _tasks_at(state: Dictionary) -> Array: # By node, and those with no place last; kept with the graph, which outlives the run.
	var graph: Dictionary = state["graph"]
	if not graph.has("tasks_at"):
		var out: Array = range(int(graph["count"]) + 1).map(func(_node: int) -> Array: return [])
		for number: int in (state["tasks"] as Array).size():
			var places: Array = state["tasks"][number]["places"]
			for node: int in _nodes_of(state, places) if not places.is_empty() else PackedInt32Array([-1]):
				(out[node] as Array).append(number)
		graph["tasks_at"] = out
	return graph["tasks_at"]


static func _nodes_of(state: Dictionary, places: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for place: Array in places:
		out.append_array((state["walk"] as Gen2WorldReachability).place_nodes(state["graph"], place))
	return out


static func _stands(state: Dictionary, places: Array) -> bool:
	var reached: PackedByteArray = state["reached"]
	for node: int in _nodes_of(state, places):
		if reached[node] != 0:
			return true
	return false


## Asks the tasks at nodes newly reached.
static func _place_fresh(state: Dictionary) -> void:
	var fresh: Array = state["fresh"]
	state["fresh"] = []
	var tasks_at: Array = _tasks_at(state)
	var placed: PackedByteArray = state["placed"]
	for node: int in fresh + [-1]:
		for number: int in tasks_at[node]:
			if placed[number] == 0:
				placed[number] = 1
				_try(state, state["tasks"][number])


static func _unblock(state: Dictionary, changed: Dictionary) -> void:
	var blocked: Dictionary = state["blocked"]
	for key: String in changed:
		if blocked.has(key):
			var tasks: Array = blocked[key]
			blocked.erase(key)
			for task: Dictionary in tasks:
				_try(state, task)


static func _try(state: Dictionary, task: Dictionary) -> void:
	var unmet: String = _first_unmet(state, task["conds"])
	if not unmet.is_empty():
		var list: Array = (state["blocked"] as Dictionary).get(unmet, [])
		list.append(task)
		state["blocked"][unmet] = list
		return
	if task.has("row"):
		_take_row(state, task["row"])
	else:
		_apply_setter(state, task)


static func _take_row(state: Dictionary, row: Dictionary) -> void:
	state["reached_rows"][int(row["id"])] = true
	## What the check hands over is in hand from now on.
	if row.has("item") and int(row["item"]) > 0:
		state["items"][int(row["item"])] = true
		state["changed"]["i:%d" % int(row["item"])] = true
		(state["new_items"] as Array).append(int(row["item"]))
	if StringName(row["kind"]) == Gen2WorldCatalog.KIND_BADGE and int(row["badge"]) >= 0:
		state["badges"][int(row["badge"])] = true
		state["changed"][BADGE_KEY] = true


static func _apply_setter(state: Dictionary, setter: Dictionary) -> void:
	for fact: String in setter["sets"]:
		if (state["facts"] as Dictionary).has(fact):
			continue
		state["facts"][fact] = true
		state["changed"][fact] = true
		if fact.begins_with("s:"):
			var map: String = fact.get_slice("=", 0)
			var scenes: Dictionary = (state["scenes"] as Dictionary).get(map, {})
			scenes[fact.get_slice("=", 1).to_int()] = true
			state["scenes"][map] = scenes
			state["changed"][map] = true
		elif fact.begins_with("v:"):
			var key: String = Gen2WorldStory.var_key(fact)
			state["scenes"].get_or_add(key, {})[fact.substr(key.length() + 1)] = true
			state["changed"][key] = true


## The first unmet condition as a requirement, an HM bringing its badge.
static func _met(state: Dictionary, conds: Array) -> Dictionary:
	var catalog: Gen2WorldCatalog = state["catalog"]
	for condition: String in conds:
		if not _holds(state, condition):
			if condition.begins_with("f:") and _badge_of_flag(state, condition) >= 0:
				return {"badge": _badge_of_flag(state, condition)}
			return Gen2WorldStory.requirement_of(condition)
		if condition.begins_with("i:"):
			var item: int = condition.substr(2).to_int()
			var badge: int = catalog.badge_for_hm_item(item)
			if badge >= 0 and not (state["badges"] as Dictionary).has(badge):
				return {"badge": badge, "for_item": item}
	return {}


static func _blocker(state: Dictionary, row: Dictionary) -> Dictionary:
	var fixed: Dictionary = (state["plan"]["rows"] as Dictionary).get(int(row["id"]), {})
	var places: Array = fixed.get("places", [])
	if not places.is_empty() and not _stands(state, places):
		return {"map": row["map"]}
	return _met(state, fixed.get("conds", []))


## The field moves in use: a TM or HM in the bag and its badge, if any.
static func _refresh_moves(state: Dictionary) -> void:
	var catalog: Gen2WorldCatalog = state["catalog"]
	var known: Dictionary = state["plan"]["moves_of"]
	var teaching: Array = state["teaching"]
	for item: int in state["new_items"]:
		if not known.has(item):
			var move: int = catalog.field_move_for_item(item)
			known[item] = [move, catalog.badge_for_move(move) if move > 0 else -1]
		if int(known[item][0]) > 0:
			teaching.append(known[item])
	(state["new_items"] as Array).clear()
	var usable: Dictionary = {}
	for pair: Array in teaching:
		if int(pair[1]) < 0 or (state["badges"] as Dictionary).has(int(pair[1])):
			usable[int(pair[0])] = true
			state["changed"]["m:%d" % int(pair[0])] = not (state["usable"] as Dictionary).has(int(pair[0]))
	state["usable"] = usable
