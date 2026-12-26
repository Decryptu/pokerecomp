class_name PokeScriptPaths
extends RefCounted # What is certain along the paths of a script, whatever generation's: the conditions passed, and the flags and vars known.

const VARS_START: int = 0x4000
const SPECIAL_VARS: int = 0x8000 # From here on a var lives as long as its script.
const MET: Array[String] = ["c", "v", "f", "space", "gave"] # What is known, kept where paths meet as far as they agree.

enum Mark { VALUE, AT, MEANS, ANY } # What is known of a var: its value and the command that wrote it, the condition it is 1 under, or each value and command it may be.

var _links: Dictionary = {} # Each node of the walk to those after it.
var _root: Dictionary = {}


func flag(_id: int, _map: Vector2i) -> String: # A flag as [Gen2WorldStory] spells it.
	return ""


func variable(_id: int, _map: Vector2i) -> String:
	return ""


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


static func _fork(known: Dictionary) -> Dictionary:
	var out: Dictionary = known.duplicate()
	for part: String in MET:
		out[part] = (known[part] as Dictionary).duplicate()
	return out


func _meet(held: Dictionary, other: Dictionary) -> bool: # Keeps in [param held] what both paths agree on; whether anything went.
	var changed: bool = false
	for part: String in MET:
		for key: Variant in (held[part] as Dictionary).keys():
			if (other[part] as Dictionary).get(key) != held[part][key]:
				var either: Dictionary = _either(held[part][key], other[part].get(key)) if part == "v" else {}
				if either.is_empty():
					held[part].erase(key)
				elif either == held[part][key]:
					continue
				else:
					held[part][key] = either
				changed = true
	if held["k"] != other["k"] and not (held["k"] as Array).is_empty():
		held["k"] = []
		changed = true
	for part: String in ["coins", "money", "moved"]:
		if held[part] != other[part] and held[part]:
			held[part] = {"coins": 0, "money": false, "moved": Vector2i.ZERO}[part]
			changed = true
	return changed


func _either(_one: Dictionary, _other: Variant) -> Dictionary: # What a var is known to be where two paths leave it different; empty for nothing.
	return {}


func _past(now: Dictionary, outcomes: Array) -> Dictionary: # What is certain once the last comparison came out as one of [param outcomes]; empty where it cannot.
	var asked: Array = now["k"]
	var out: Dictionary = _fork(now)
	if asked.is_empty():
		return out
	if asked[0] == &"flag":
		return _past_flag(out, int(asked[1]), [0, 1].filter(func(set_or_not: int) -> bool: return set_or_not in outcomes))
	var about: Dictionary = (now["v"] as Dictionary).get(int(asked[1]), {})
	var against: int = int(asked[2])
	if about.has(Mark.VALUE):
		return out if _compare(int(about[Mark.VALUE]), against) in outcomes else {}
	if about.has(Mark.ANY):
		var left: Array = (about[Mark.ANY] as Array).filter(func(choice: Array) -> bool: return _compare(int(choice[0]), against) in outcomes)
		if left.is_empty():
			return {}
		out["v"][int(asked[1])] = {Mark.VALUE: left[0][0], Mark.AT: left[0][1]} if left.size() == 1 else {Mark.ANY: left}
		return out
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


func _past_meaning(out: Dictionary, condition: String, against: int, outcomes: Array) -> Dictionary:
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
