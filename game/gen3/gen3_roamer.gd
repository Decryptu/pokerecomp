class_name Gen3Roamer
extends RefCounted # roamer.c over `events.roamer`: the Pokémon, its map and the two maps the player left last.

const MAP_GROUP: Dictionary = {&"ruby": 0, &"firered": 3, &"emerald": 0}
const ROW: Dictionary = {&"ruby": 6, &"firered": 7, &"emerald": 6}
const BEASTS: Array[Dictionary] = [{"species": 244, "level": 50}, {"species": 243, "level": 50}, {"species": 245, "level": 50}] # By the starter chosen.
const MONS: Dictionary = { # Emerald's by the colour the player gave the television.
	&"ruby": [{"species": 381, "level": 40}], &"sapphire": [{"species": 380, "level": 40}],
	&"emerald": [{"species": 380, "level": 40}, {"species": 381, "level": 40}], &"firered": BEASTS, &"leafgreen": BEASTS}
const UNDEFINED: int = 0xFF
const MEETING: int = 64 # Of 256: one in four.


static func create(data: GameData, events: Gen3EventData, which: int) -> void: # `CreateInitialRoamerMon`.
	var rows: Array = data.world_roaming_mons()
	var row: Dictionary = rows[clampi(which, 0, rows.size() - 1)]
	release(data, events, int(row["species"]), int(row["level"]))


static func release(data: GameData, events: Gen3EventData, species: int, level: int) -> void:
	var mon: Dictionary = Gen3Mon.create(data, species, level, events.random, {"ot_id": events.trainer_id, "ot_name": events.player_name, "ot_gender": events.gender})
	events.roamer = {"mon": mon, "number": 0, "history": [-1, -1, -1]}
	jump(data, events)


static func _sets(data: GameData) -> Array: # `sRoamerLocations` without its end row.
	var bytes: PackedByteArray = data.gen3_assets(&"field").bytes("roamer_locations")
	var width: int = ROW[Gen3FieldInput.ENGINES[data.id]]
	var out: Array = []
	for at: int in range(0, bytes.size() - width, width):
		out.append(Array(bytes.slice(at, at + width)))
	return out


static func jump(data: GameData, events: Gen3EventData) -> void: # `RoamerMoveToOtherLocationSet`.
	if events.roamer.is_empty():
		return
	var sets: Array = _sets(data)
	for attempt: int in 256:
		var number: int = sets[events.random.next() % sets.size()][0]
		if number != int(events.roamer["number"]):
			events.roamer["number"] = number
			return


static func arrive(data: GameData, events: Gen3EventData, map: Vector2i, warped: bool) -> void: # `UpdateLocationHistoryForRoamer`, then a jump after a warp or `RoamerMove` across a connection.
	if events.roamer.is_empty():
		return
	var here: int = map.y if map.x == int(MAP_GROUP[Gen3FieldInput.ENGINES[data.id]]) else -1
	events.roamer["history"] = [here, events.roamer["history"][0], events.roamer["history"][1]]
	if warped or events.random.next() % 16 == 0:
		jump(data, events)
		return
	for row: Array in _sets(data):
		if row[0] != int(events.roamer["number"]):
			continue
		var open: Array = row.slice(1).filter(func(number: int) -> bool: return number != UNDEFINED and number != int(events.roamer["history"][2]))
		if not open.is_empty():
			events.roamer["number"] = open[events.random.next() % open.size()]
		return


static func encounter(data: GameData, events: Gen3EventData, map: Vector2i) -> Dictionary: # `TryStartRoamerEncounter`.
	if events.roamer.is_empty() or map != Vector2i(MAP_GROUP[Gen3FieldInput.ENGINES[data.id]], int(events.roamer["number"])):
		return {}
	var chance: int = Gen2ModHost.roam_encounter_chance({"map_group": map.x, "map_number": map.y, "roamers": abroad(data, events)}, MEETING)
	var roll: int = events.random.next()
	return events.roamer["mon"] if (roll % 4 == 0 if chance == MEETING else roll & 0xFF < chance) else {}


static func finish(data: GameData, events: Gen3EventData, mon: Dictionary, gone: bool) -> void: # `UpdateRoamerHPStatus`, or `SetRoamerInactive` once caught or beaten.
	if gone:
		events.roamer = {}
		return
	events.roamer["mon"] = mon
	jump(data, events)


static func abroad(data: GameData, events: Gen3EventData) -> Array: # [method Gen2ModHost.roamers]' rows.
	if events.roamer.is_empty():
		return []
	var mon: Dictionary = events.roamer["mon"]
	return [{"species": int(mon["species"]), "level": int(mon["level"]), "hp": int(mon["hp"]), "map_group": int(MAP_GROUP[Gen3FieldInput.ENGINES[data.id]]), "map_number": int(events.roamer["number"])}]
