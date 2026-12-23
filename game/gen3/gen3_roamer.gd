class_name Gen3Roamer
extends RefCounted # roamer.c over `events.roamer`: the Pokémon, its map and the two maps the player left last.

const MAP_GROUP: Dictionary = {&"ruby": 0, &"firered": 3, &"emerald": 0}
const ROW: Dictionary = {&"ruby": 6, &"firered": 7, &"emerald": 6}
const BEASTS: Array[int] = [244, 243, 245] # By FireRed's starter: Entei, Raikou, Suicune.
const UNDEFINED: int = 0xFF


static func create(data: GameData, events: Gen3EventData, latios: bool, starter: int) -> void: # `CreateInitialRoamerMon`.
	var kanto: bool = Gen3FieldInput.ENGINES[data.id] == &"firered"
	var species: int = BEASTS[clampi(starter, 0, 2)] if kanto else (381 if latios else 380)
	var options: Dictionary = {"ot_id": events.trainer_id, "ot_name": events.player_name, "ot_gender": events.gender}
	var mon: Dictionary = Gen3Mon.create(data, species, 50 if kanto else 40, events.random, options)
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
	if events.roamer.is_empty() or map != Vector2i(MAP_GROUP[Gen3FieldInput.ENGINES[data.id]], int(events.roamer["number"])) or events.random.next() % 4 != 0:
		return {}
	return events.roamer["mon"]


static func finish(data: GameData, events: Gen3EventData, mon: Dictionary, gone: bool) -> void: # `UpdateRoamerHPStatus`, or `SetRoamerInactive` once caught or beaten.
	if gone:
		events.roamer = {}
		return
	events.roamer["mon"] = mon
	jump(data, events)
