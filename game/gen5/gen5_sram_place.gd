class_name Gen5SramPlace
extends RefCounted
## Where the player of a Generation 5 save stands, who is around, and what the steps have counted.

const SPAWNS: Dictionary = {"outbound": 0, "back": 0x38, "way_out": 0x54}
const COUNTS: Dictionary = {"refuge": [0x70, 2], "egg_warmth": [0x78, 4], "friendship_steps": [0x7C, 2], "ruins_steps": [0x7E, 2],
	"weather": [0x74, 1]}
const LIT_AT: int = 0x72
const HERE: int = 0x80
const SPOT_AT: int = 4 ## Then the rail, the way in a 65536th of a round and the form.
const RAIL_AT: int = 0x10
const TURN_AT: int = 0x18
const ON_RAIL_AT: int = 0x1A
const FORM_AT: int = 0x1B
const TURNS: Array[int] = [Gen4Object.Way.NORTH, Gen4Object.Way.WEST, Gen4Object.Way.SOUTH, Gen4Object.Way.EAST]
const QUARTER: int = 0x4000
const NO_WARP: int = -1

var _parts: Gen5SramParts
var _block: Gen5SramBlock
var _files: Gen4Files


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_block = parts.block("place")
	_files = parts.data.gen4_files()


func run(row: Dictionary) -> void:
	var field: Dictionary = (row.get_or_add("extra", {}) as Dictionary).get_or_add("field", {})
	_block.fields(field, COUNTS, 0)
	_block.switch(field, "lit", LIT_AT)
	for name: String in SPAWNS:
		_spawn(field, name, SPAWNS[name])
	if _parts.writing:
		_put_here(row, field)
	else:
		var here: Dictionary = _here()
		row["place"] = here["place"]
		field["player"] = here["player"]
		field["people"] = Gen5SramPeople.new(_parts).read(int(row["place"]["map"]))


func _spawn(field: Dictionary, name: String, at: int) -> void: ## `ZoneSpawnInfo`: by a warp or at a spot.
	if not _parts.writing:
		if _block.peek(at + 4, 2) != 0:
			field[name] = _spawn_at(at)
		return
	var to: Dictionary = field.get(name, {})
	if to.is_empty() or _same(to, _spawn_at(at)):
		return
	var warp: int = int(to.get("warp", NO_WARP))
	_block.put(at, 4, int(warp < 0))
	for index: int in 4:
		_block.put(at + 4 + index * 2, 2, [int(to["zone"]), warp, int(to["facing"]) + 1, 0][index])
	_block.put(at + 0xC, 4, int(to.has("rail")))
	if to.has("rail"):
		_put_rail(at + 0x10, Gen5FieldChanges.spot(to["rail"]), int(to["facing"]))
	else:
		_put_spot(at + 0x10, Gen5FieldChanges.spot(to["at"]), int(to.get("height", int(to["at"][1]) << 16)))


func _spawn_at(at: int) -> Dictionary:
	var out: Dictionary = {"zone": _block.peek(at + 4, 2), "facing": clampi(_block.peek(at + 8, 2) - 1, 0, 3)}
	if _block.peek(at, 4) == 0 and _block.bytes.decode_s16(at + 6) >= 0:
		out["warp"] = _block.peek(at + 6, 2)
	if _block.peek(at + 0xC, 4) != 0:
		var rail: Vector3i = _rail(at + 0x10, out["zone"])
		return out.merged({"rail": [rail.x, rail.y, rail.z]})
	var spot: Vector3i = _spot(at + 0x10)
	return out.merged({"at": [spot.x, spot.y >> 16, spot.z], "height": spot.y})


static func _same(one: Dictionary, other: Dictionary) -> bool:
	return ["zone", "facing", "warp", "at", "rail", "height"].all(func(key: String) -> bool: return _alike(one.get(key), other.get(key)))


static func _alike(one: Variant, other: Variant) -> bool: ## Whatever has been through a file since.
	return JSON.stringify(Gen3Mon.integers(one)) == JSON.stringify(Gen3Mon.integers(other))


func _spot(at: int) -> Vector3i: ## The square with, between its numbers, the height as it is.
	return Vector3i(_block.bytes.decode_s32(at) >> 16, _block.bytes.decode_s32(at + 4), _block.bytes.decode_s32(at + 8) >> 16)


func _put_spot(at: int, square: Vector3i, height: int) -> void:
	_block.put(at, 4, Gen4FieldGround.centre(square.x))
	_block.put(at + 4, 4, height)
	_block.put(at + 8, 4, Gen4FieldGround.centre(square.z))


func _rail(at: int, zone: int) -> Vector3i: ## Those who stand where lines meet are on the first of them.
	var number: int = _block.peek(at, 2)
	if _block.bytes[at + 2] != 0:
		return Vector3i(number, _block.peek(at + 6, 2), _block.bytes.decode_s16(at + 4))
	var rails: Gen5Rails = Gen5FieldRails.of_zone(_files, zone)
	var line: int = rails.points[number].lines[0]
	return Vector3i(line, 0 if rails.lines[line].a == number else rails.lines[line].length / Gen5Rails.STEP - 1, 0)


func _put_rail(at: int, place: Vector3i, facing: int) -> void:
	_block.put(at, 2, place.x)
	_block.put(at + 2, 1, 1)
	_block.put(at + 3, 1, Gen5Rails.WAYS[facing])
	_block.put(at + 4, 2, place.z)
	_block.put(at + 6, 2, place.y)


func _here() -> Dictionary: ## `{place, player}`
	var zone: int = _block.peek(HERE, 2)
	var spot: Vector3i = _spot(HERE + SPOT_AT)
	var facing: int = TURNS[(_block.peek(HERE + TURN_AT, 2) + QUARTER / 2) / QUARTER & 3]
	var rail: Array = []
	if _block.bytes[HERE + ON_RAIL_AT] != 0:
		var on: Vector3i = _rail(HERE + RAIL_AT, zone)
		rail = [on.x, on.y, on.z]
	return {"place": {"map": zone, "x": spot.x, "y": spot.y >> 16, "z": spot.z, "facing": facing}, "player": {"form": _block.bytes[HERE + FORM_AT], "look": -1, "rail": rail}}


func _put_here(row: Dictionary, field: Dictionary) -> void:
	var place: Dictionary = row["place"]
	var player: Dictionary = field.get("player", {})
	var was: Dictionary = _here()
	if ["map", "x", "y", "z", "facing"].all(func(key: String) -> bool: return int(place[key]) == int(was["place"][key])) and _alike(player.get("rail", []), was["player"]["rail"]) \
			and int(player.get("form", 0)) == int(was["player"]["form"]) and _alike(field.get("people", []), Gen5SramPeople.new(_parts).read(int(place["map"]))):
		return
	_block.put(HERE, 2, place["map"])
	_put_spot(HERE + SPOT_AT, Vector3i(int(place["x"]), int(place["y"]), int(place["z"])), int(place["y"]) << 16)
	var rail: Array = player.get("rail", [])
	if not rail.is_empty():
		_put_rail(HERE + RAIL_AT, Gen5FieldChanges.spot(rail), int(place["facing"]))
	_block.put(HERE + TURN_AT, 2, TURNS.find(int(place["facing"])) * QUARTER)
	_block.put(HERE + ON_RAIL_AT, 1, int(not rail.is_empty()))
	_block.put(HERE + FORM_AT, 1, int(player.get("form", 0)))
	Gen5SramPeople.new(_parts).write(place, player, field.get("people", []), int(row["gender"]))
	_reset_machinery(int(place["map"]))


func _reset_machinery(zone: int) -> void: ## A place's machinery starts anew, as on the way in.
	var block: Gen5SramBlock = _parts.block("gimmick")
	block.bytes.fill(0)
	block.put(0, 4, Gen5FieldPuzzle.number_of(_files, zone))
