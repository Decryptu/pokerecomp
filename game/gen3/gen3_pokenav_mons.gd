class_name Gen3PokenavMons
extends RefCounted # The party's and the boxes' Pokémon as the PokéNav lists them: rows of `mon`, `box`, `slot` and the `value` they are sorted by, highest first.

const PARTY: int = Gen3Storage.BOXES # `box` of the party's.
const CATEGORIES: Array[String] = ["cool", "beauty", "cute", "smart", "tough"]

var engine: StringName
var _data: GameData
var _events: Gen3EventData


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events = events
	engine = Gen3FieldInput.ENGINES[data.id]


func party() -> Array[Dictionary]:
	return _rows(_events.party, PARTY)


func _rows(mons: Array, box: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: int in mons.size():
		var mon: Dictionary = mons[slot]
		if not mon.is_empty() and not bool(mon.get("egg", false)):
			out.append({"mon": mon, "box": box, "slot": slot, "value": 0})
	return out


func _everybody() -> Array[Dictionary]: # Emerald looks at the party first, Ruby last; equal ones stay in that order.
	var stored: Array[Dictionary] = []
	for box: int in Gen3Storage.BOXES:
		stored.append_array(_rows(Gen3Storage.of(_data, _events).boxes[box], box))
	return stored + party() if engine == &"ruby" else party() + stored


func _sorted(rows: Array[Dictionary], value: Callable) -> Array[Dictionary]:
	for order: int in rows.size():
		rows[order]["value"] = value.call(rows[order]["mon"])
		rows[order]["order"] = order
	rows.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one["value"] > other["value"] or (one["value"] == other["value"] and one["order"] < other["order"]))
	return rows


func search(category: int) -> Array[Dictionary]: # Everybody by one condition, with their `rank`; equals share it.
	var rows: Array[Dictionary] = _sorted(_everybody(), func(mon: Dictionary) -> int: return int(mon["contest"][category]))
	for index: int in rows.size():
		rows[index]["rank"] = rows[index - 1]["rank"] if index > 0 and rows[index]["value"] == rows[index - 1]["value"] else index + 1
	return rows


func winners() -> Array[Dictionary]: # Whoever has a ribbon, by how many.
	return _sorted(_everybody().filter(func(row: Dictionary) -> bool: return Gen3SummaryFacts.ribbons(row["mon"]) > 0), Gen3SummaryFacts.ribbons)


func place(row: Dictionary) -> Variant: # The box's name, or null for the party.
	return null if int(row["box"]) == PARTY else Gen3Storage.of(_data, _events).names[row["box"]]


func gender(mon: Dictionary, always: bool = false) -> String: # "♂", "♀" or nothing; a Nidoran without a nickname says it already, but not to Emerald's lists.
	var species: int = int(mon["species"])
	if not always and species in Gen3SummaryFacts.NIDORANS and String(mon["nickname"]) == String(_data.species(species)["name"]):
		return ""
	return {Gen3Mon.GENDER_MALE: "♂", Gen3Mon.GENDER_FEMALE: "♀"}.get(Gen3Mon.gender(_data, mon), "")
