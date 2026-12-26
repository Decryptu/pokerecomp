class_name Gen4SramField
extends RefCounted
## What a cartridge's field keeps besides the place, as [Gen4Field]'s `memory` names it: the Day Care, Sinnoh's berry
## patches and honey trees, who wanders, the best Poké Radar chains, and what the day drew.

const DAY_CARE: Dictionary = {"egg": [0x1D8, 4], "steps": [0x1DC, 1]} ## `Daycare`, behind its two Pokémon.
const DAY_CARE_MON: int = 0xEC
const LETTER_AT: int = 0x88 ## Of the Pokémon's own in the party, kept beside it. The names behind it are never written.
const WALKED_AT: int = 0xE8
const PATCH_SIZE: int = 14
const PATCH: Dictionary = { ## `BerryPatch`
	"berry": [0, 1], "stage": [1, 1], "stage_left": [2, 2], "dry_left": [4, 2], "turns": [6, 1], "yield": [8, 2], "moisture": [10, 1], "rating": [11, 1], "mulch": [12, 1],
}
const PATCH_GROWS_AT: int = 13
const DAILY: Array[int] = [0, 4] ## The day's number, once for the marsh and once for the swarms. Only the first game's day has two.
const GUESTS_AT: int = 12
const LAST_TREE_AT: int = 16
const TREES_AT: int = 20
const TREE_SIZE: int = 8
const TREE: Dictionary = {"minutes": [0, 4], "slot": [4, 1], "group": [6, 1], "shakes": [7, 1]} ## `HoneyTree`, without the group's list.
const CHAINS_AT: int = 188
const WANDERERS: Dictionary[StringName, Array] = {&"diamond": [200, 3], &"platinum": [200, 6], &"heartgold": [8, 4]} ## Where the player last was, and how many slots follow.
const WANDERER_SIZE: int = 20
const WANDERER: Dictionary = {"personality": [8, 4], "species": [12, 2], "hp": [14, 2], "level": [16, 1], "status": [17, 1]} ## `Roamer`
const ACTIVE_AT: int = 18
const LATER: Dictionary = {"repel": [1, 1], "radar_charge": [2, 1], "flute": [3, 1]} ## Behind the wanderers' routes, and whether there are swarms.

var _block: Gen4SramBlock
var _entries: Dictionary
var _family: StringName
var _data: GameData


func _init(block: Gen4SramBlock, entries: Dictionary, family: StringName, data: GameData) -> void:
	_block = block
	_entries = entries
	_family = family
	_data = data


func run(extra: Dictionary, mons: Gen4SramMons) -> String: ## What stands in the way, or nothing.
	var field: Dictionary = extra.get_or_add("field", {})
	Gen4SramFeatures.new(_block, int(_entries["misc"]) + int(Gen4SramWorld.RIVAL_AT[_family]), _family).run(field)
	_day(field, _entries["wild"])
	if _family != &"heartgold":
		_patches(field)
		_sinnoh(field, _entries["wild"])
	else:
		Gen4SramJohto.new(_block, _entries).run(extra)
		Gen4SramAthletics.new(_block, _entries).run(extra)
	_wanderers(field, _entries["wild"])
	return _day_care(field, _entries["daycare"], mons)


func _day(field: Dictionary, at: int) -> void:
	if not _block.writing:
		field["daily"] = _block.peek(at + DAILY[1], 4)
		return
	for place: int in DAILY if int(field.get("daily", 0)) != _block.peek(at + DAILY[1], 4) else [] as Array[int]:
		_block.put(at + place, 4, int(field.get("daily", 0)))


func _day_care(field: Dictionary, at: int, mons: Gen4SramMons) -> String:
	var record: Dictionary = field.get_or_add("daycare", {"mons": [], "egg": 0, "steps": 0})
	_block.fields(record, DAY_CARE, at)
	for slot: int in 2:
		var here: int = at + slot * DAY_CARE_MON
		var kept: Dictionary = record["mons"][slot] if slot < record["mons"].size() else {}
		if _block.writing:
			mons.put_boxed(_block, here, _put_letter(kept.get("mon", {}), here + LETTER_AT))
			_block.put(here + WALKED_AT, 4, int(kept.get("steps", 0)))
			continue
		var mon: Variant = mons.boxed(_block, here)
		if mon == null:
			return Gen4SramMons.DAMAGED
		if not mon.is_empty():
			if Gen4Mail.is_mail(int(mon["item"])):
				mon["mail"] = Gen4Mail.keep(_data.id, _block.bytes.slice(here + LETTER_AT, here + LETTER_AT + Gen4Mail.SIZE))
			record["mons"].append({"mon": mon, "steps": _block.peek(here + WALKED_AT, 4)})
	return ""


func _put_letter(mon: Dictionary, at: int) -> Dictionary: ## The Pokémon as a box keeps it, without the letter written here.
	if mon.is_empty() or not Gen4Mail.is_mail(int(mon["item"])):
		return mon
	var letter: PackedByteArray = Gen4Mail.raw_of(_data.id, String(mon.get("mail", "")))
	for index: int in letter.size():
		_block.bytes[at + index] = letter[index]
	return mon.merged({"mail": ""}, true)


func _patches(field: Dictionary) -> void:
	var count: int = _data.gen4_files().member(&"table/berry_patches").size() / 4
	var patches: Array = field.get_or_add("patches", [])
	for index: int in patches.size() if _block.writing else count:
		if not _block.writing:
			patches.append({})
		var here: int = int(_entries["misc"]) + index * PATCH_SIZE
		_block.fields(patches[index], PATCH, here)
		_block.switch(patches[index], "grows", here + PATCH_GROWS_AT)


func _sinnoh(field: Dictionary, at: int) -> void:
	var honey: Dictionary = field.get_or_add("honey", {"trees": [], "last": -1})
	var trees: int = _data.gen4_files().member(&"table/honey_trees").size() / 4
	if _block.writing:
		_block.put(at + LAST_TREE_AT, 1, int(honey["last"]) if int(honey["last"]) >= 0 else trees)
	else:
		honey["last"] = _block.peek(at + LAST_TREE_AT, 1) if _block.peek(at + LAST_TREE_AT, 1) < trees else -1
	for index: int in honey["trees"].size() if _block.writing else trees:
		if not _block.writing:
			honey["trees"].append({})
		var here: int = at + TREES_AT + index * TREE_SIZE
		_block.fields(honey["trees"][index], TREE, here)
		if _block.writing:
			_block.put(here + 5, 1, maxi(int(honey["trees"][index]["group"]) - 1, 0))
	_pairs(field, "garden", at + GUESTS_AT, 2, 1, 0xFFFF)
	_pairs(field, "chains", at + CHAINS_AT, Gen4FieldRadar.BEST, 2, 0)


## Rows of [param width] 16-bit numbers, or the numbers themselves for one, the first of them [param none] where there is no row.
func _pairs(field: Dictionary, name: String, at: int, count: int, width: int, none: int) -> void:
	var rows: Array = field.get(name, [])
	for index: int in count:
		var here: int = at + index * width * 2
		if _block.writing:
			var row: Array = [none, 0] if index >= rows.size() else (rows[index] if width > 1 else [rows[index]])
			for part: int in width:
				_block.put(here + part * 2, 2, int(row[part]))
		elif _block.peek(here, 2) != none:
			rows.append(range(width).map(func(part: int) -> int: return _block.peek(here + part * 2, 2)) if width > 1 else _block.peek(here, 2))
	if not _block.writing and not rows.is_empty():
		field[name] = rows


func _wanderers(field: Dictionary, at: int) -> void:
	var here: int = at + int(WANDERERS[_family][0])
	var slots: int = WANDERERS[_family][1]
	var routes: int = here + 8 + slots * WANDERER_SIZE
	var record: Dictionary = field.get_or_add("roamers", {"list": [], "now": 0, "before": 0})
	_block.fields(record, {"now": [0, 4], "before": [4, 4]}, here)
	for slot: int in slots:
		var place: int = here + 8 + slot * WANDERER_SIZE
		if not _block.writing:
			record["list"].append(_wanderer(place, _block.peek(routes + slot, 1)) if _block.peek(place + ACTIVE_AT, 1) != 0 else {})
		elif slot < record["list"].size():
			_put_wanderer(record["list"][slot], place, routes + slot)
	_block.switch(field, "swarms", routes + slots)
	_block.fields(field, LATER, routes + slots)


func _wanderer(at: int, route: int) -> Dictionary:
	var out: Dictionary = {"route": route, "ivs": range(6).map(func(stat: int) -> int: return _block.peek(at + 4, 4) >> stat * 5 & 31)}
	_block.fields(out, WANDERER, at)
	return out


func _put_wanderer(roamer: Dictionary, at: int, route_at: int) -> void:
	_block.put(at + ACTIVE_AT, 1, int(not roamer.is_empty()))
	if roamer.is_empty():
		return
	_block.fields(roamer, WANDERER, at)
	var ivs: int = 0
	for stat: int in 6:
		ivs |= int(roamer["ivs"][stat]) << stat * 5
	_block.put(at + 4, 4, ivs)
	_block.put(route_at, 1, int(roamer["route"]))
	_block.put(at, 4, _data.gen4_files().member(&"table/roamer_routes").decode_u32(int(roamer["route"]) * 4))
