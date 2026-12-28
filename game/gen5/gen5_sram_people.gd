class_name Gen5SramPeople
extends RefCounted
## The people of the player's zone (`FieldActorSaveEntry`) as [method Gen5Actor.to_dict]'s rows, without the player.

const SIZE: int = 0x50
const COUNT: int = 64
const FIELDS: Dictionary = {
	"id": [0x08, 1], "movement": [0x09, 1], "first_way": [0x0C, 1], "facing": [0x0D, 1], "map": [0x10, 2], "gfx": [0x12, 2], "trainer": [0x14, 2],
	"flag": [0x16, 2], "script_id": [0x18, 2],
}
const RANGES: Dictionary = {"range_x": 0x0A, "range_z": 0x0B}
const MOVING_AT: int = 0x0E
const DATA_AT: int = 0x1A
const FIRST_AT: int = 0x20
const SQUARE_AT: int = 0x26
const HEIGHT_AT: int = 0x2C
const MIND_AT: int = 0x30 ## What each movement keeps, laid out in its own way.
const RAIL_AT: int = 0x34
const RAIL_WORK_AT: int = 0x3C ## Of the ones who turn: a wait and where to; of those who walk: the last with a step in hand, the side and the front they began at.
const FIRST_TURNING: int = 70
const FIRST_WALKING: int = 81
const WAIT: int = 16
const WALKS: Dictionary[int, int] = {82: 9, 83: 9} ## The ways they choose among, where not all.
const WATCH_AT: int = 0x40 ## Of the trainers who stop to look around.
const NO_WAY: int = 9
const MADE: int = 3
const FLAGS: Dictionary = {"hidden": 1 << 2, "way_locked": 1 << 3, "persistent": 1 << 5, "loose": 1 << 7, "flies": 1 << 9}
const ON_RAIL: int = 1 << 13
const LEADS: int = 1 << 5

var _block: Gen5SramBlock
var _looks: Array


func _init(parts: Gen5SramParts) -> void:
	_block = parts.block("people")
	_looks = Gen5FieldPlayer.LOOKS[parts.data.id if Gen5FieldPlayer.LOOKS.has(parts.data.id) else &"black2" if parts.later else &"black"]


func read(zone: int) -> Array:
	var out: Array = []
	for index: int in COUNT:
		var at: int = index * SIZE
		if _block.peek(at, 4) & 1 != 0 and _block.bytes[at + 8] != Gen4Object.PLAYER:
			out.append(_person(at, zone))
	return out


func _person(at: int, zone: int) -> Dictionary:
	var was: bool = _block.writing
	_block.writing = false
	var out: Dictionary = {"solid": true, "on_bridge": false, "gilt": false, "disguise": -1}
	_block.fields(out, FIELDS, at)
	for name: String in RANGES:
		_block.signed(out, name, at + int(RANGES[name]), 1)
	_block.numbers(out, "data", at + DATA_AT, 3, 2)
	var flags: int = _block.peek(at, 4)
	for name: String in FLAGS:
		out[name] = flags & int(FLAGS[name]) != 0
	out["solid"] = not out["loose"]
	out.erase("loose")
	out["first"] = _square(at + FIRST_AT)
	out["tile"] = _square(at + SQUARE_AT)
	out["height"] = _block.bytes.decode_s32(at + HEIGHT_AT)
	out["mind"] = _recalled(int(out["movement"]), at + MIND_AT)
	out["watch"] = [0, 0, 0, 0, 0, 0, 0]
	out["disguise"] = Gen5ActorMind.HIDES.get(int(out["movement"]), -1)
	out["rail"] = _rail(out, at) if flags & ON_RAIL != 0 else []
	out["map"] = zone if int(out["map"]) == 0 else out["map"]
	_block.writing = was
	return out


func _rail(out: Dictionary, at: int) -> Array: ## [Gen5Actor] knows them by the movements of those on squares.
	var place: Array = [_block.peek(at + RAIL_AT, 2), _block.peek(at + RAIL_AT + 6, 2), _block.bytes.decode_s16(at + RAIL_AT + 4)]
	var walks: bool = int(out["movement"]) >= FIRST_WALKING
	out["first"] = [place[0], _block.bytes[at + RAIL_WORK_AT + 3], _block.bytes.decode_s8(at + RAIL_WORK_AT + 2)] if walks else place.duplicate()
	out["movement"] = Gen5Actor.RAIL_MINDS.get(int(out["movement"]), out["movement"])
	return place


func _square(at: int) -> Array: ## Heights are counted in halves of a square here.
	return [_block.bytes.decode_s16(at), _block.bytes.decode_s16(at + 2) * 2, _block.bytes.decode_s16(at + 4)]


func _recalled(movement: int, at: int) -> Array: ## What [method Gen4SramPeople.mind] leaves of it.
	var side: int = _block.bytes[at + 1] if movement == Gen4ObjectMind.BACK_AND_FORTH or movement >= Gen4ObjectMind.FIRST_ROUND else 0
	return [0, side, int(movement in [Gen4ObjectMind.ROTATE_RIGHT, Gen4ObjectMind.SPIN]), 0, 0, 0, 0, 0]


func write(place: Dictionary, player: Dictionary, people: Array, gender: int) -> void: ## The player comes first.
	_block.bytes.fill(0)
	var here: Array = [int(place["x"]), int(place["y"]) * 2, int(place["z"])]
	var leader: Dictionary = {"id": Gen4Object.PLAYER, "map": 0, "gfx": _looks[gender][int(player.get("form", 0))], "range_x": -1, "range_z": -1, "first_way": place["facing"],
		"facing": place["facing"], "first": here, "tile": here, "height": int(place["y"]) << 16, "rail": player.get("rail", []), "solid": true}
	_put(0, leader, LEADS)
	for index: int in mini(people.size(), COUNT - 1):
		_put(index + 1, people[index], 0)


func _put(index: int, row: Dictionary, status: int) -> void:
	var at: int = index * SIZE
	var rail: Array = row.get("rail", [])
	for name: String in FLAGS:
		status |= int(FLAGS[name]) if row.get(name, name == "loose" and not row.get("solid", true)) else 0
	_block.put(at, 4, MADE | status | (0 if rail.is_empty() else ON_RAIL))
	_block.put(at + 4, 2, 0x101)
	_block.fields(row, FIELDS, at)
	for name: String in RANGES:
		_block.put(at + int(RANGES[name]), 1, int(row[name]))
	_block.put(at + MOVING_AT, 1, int(row["facing"]))
	_block.numbers(row, "data", at + DATA_AT, 3, 2)
	for axis: int in 3 if rail.is_empty() else 0:
		_block.put(at + FIRST_AT + axis * 2, 2, int(row["first"][axis]) >> int(axis == 1))
		_block.put(at + SQUARE_AT + axis * 2, 2, int(row["tile"][axis]) >> int(axis == 1))
	_block.put(at + HEIGHT_AT, 4, int(row.get("height", int(row["tile"][1]) << 15)))
	if not rail.is_empty():
		_put_rail(row, rail, at)
		return
	_put_all(at + MIND_AT, _mind(int(row.get("movement", 0)), int(row.get("trainer", 0)), row.get("mind", [0, 0])))
	if Gen5ActorMind.LOOKS_OF.has(int(row.get("trainer", 0))):
		_put_all(at + WATCH_AT, [0, 0, 0, int(row["data"][1]), 0, int(Gen5ActorMind.LOOKS_OF[int(row["trainer"])] == 2)])


func _put_all(at: int, bytes: Array) -> void:
	for index: int in bytes.size():
		_block.put(at + index, 1, int(bytes[index]))


static func _mind(movement: int, trainer: int, kept: Array) -> Array:
	if Gen5ActorMind.HIDES.has(movement):
		return [0, Gen5ActorMind.HIDES[movement]]
	if movement in range(Gen5ActorMind.TURN_WITH_PLAYER, Gen5ActorMind.HUG_WALL):
		return [0, NO_WAY, int(movement >= Gen5ActorMind.TURN_WITH_PLAYER + 4)]
	if movement in range(Gen5ActorMind.HUG_WALL, Gen5ActorMind.ALONG_ROW):
		var hand: int = movement - Gen5ActorMind.HUG_WALL
		return [0, 0, 0, 0, mini(hand, 2), 0, 0, 0, hand % 2]
	var turn: int = Gen5ActorMind.SPINS.get(trainer, 0)
	if movement == Gen4ObjectMind.BACK_AND_FORTH:
		return [0, kept[1], 0, 0, 0, turn]
	return Gen4SramPeople.mind(movement, Gen4ObjectMind.SPINNERS[turn], kept)


func _put_rail(row: Dictionary, rail: Array, at: int) -> void:
	for part: Array in [[0, 2, rail[0]], [2, 1, 1], [3, 1, Gen5Rails.WAYS[int(row["facing"])]], [4, 2, rail[2]], [6, 2, rail[1]]]:
		_block.put(at + RAIL_AT + int(part[0]), part[1], int(part[2]))
	if int(row["id"]) == Gen4Object.PLAYER:
		return
	var movement: int = int(Gen5Actor.RAIL_MINDS.find_key(int(row["movement"])))
	_block.put(at + int(FIELDS["movement"][0]), 1, movement)
	if movement >= FIRST_WALKING:
		_block.put(at + RAIL_WORK_AT, 1, WALKS.get(movement, 0) << 4)
		_block.put(at + RAIL_WORK_AT + 2, 1, int(row["first"][2]))
		_block.put(at + RAIL_WORK_AT + 3, 1, int(row["first"][1]))
	elif movement >= FIRST_TURNING:
		_block.put(at + RAIL_WORK_AT, 2, WAIT)
		_block.put(at + RAIL_WORK_AT + 2, 2, movement - FIRST_TURNING)
