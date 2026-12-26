class_name Gen4SramPeople
extends RefCounted
## The people of the player's map where CONTINUE looks for them (`MapObjectSave`, HeartGold's `SavedMapObject`), out of
## [method Gen4Object.to_dict]'s rows: between two steps, as `MapObject_InitMove` leaves their memory.

const SIZE: int = 0x50
const COUNT: int = 64
const HALF_SQUARE: int = 0x8000
const FIELDS: Dictionary = {
	"id": [0x08, 1], "movement": [0x09, 1], "range_x": [0x0A, 1], "range_z": [0x0B, 1], "first_way": [0x0C, 1], "facing": [0x0D, 1], "map": [0x10, 2],
	"gfx": [0x12, 2], "trainer": [0x14, 2], "flag": [0x16, 2], "script_id": [0x18, 2],
}
const MOVING_AT: int = 0x0E
const TRIPLES: Dictionary = {"data": 0x1A, "first": 0x20, "tile": 0x26}
const HEIGHT_AT: int = 0x2C
const MIND_AT: int = 0x30
const WATCH_AT: int = 0x40

const MADE: int = 1 << 0 | 1 << 2 | 1 << 11 | 1 << 12 ## In use, about to move, its ground and its height still to be looked up.
const WAY_LOCKED: int = 1 << 7
const PERSISTENT: int = 1 << 10
const STANDS_IN: int = 1 << 25
const ON_BRIDGE: int = 1 << 28
const LEADS: int = PERSISTENT | 1 << 13 | 1 << 29 ## The player, and HeartGold's Pokémon behind them.
const PLAYER: Dictionary = {"id": Gen4Object.PLAYER, "movement": Gen4ObjectMind.PLAYER, "map": 1, "range_x": -1, "range_z": -1}
const FIRST_WANDER: int = 11 ## The numbers of `Unk_020EEB08`'s lists of ways, which follow the movement types' own order.
const LISTS_BEFORE: int = 7
const FACES: int = 14 ## The movement types that look one way.
const WATCHERS: Array[int] = [4, 5, 6] ## Trainer types that stop to look about.

var _block: Gen4SramBlock
var _at: int


func _init(block: Gen4SramBlock, at: int) -> void:
	_block = block
	_at = at


## Whether the map must not be entered afresh, which takes the player off the mount or the Cycling Road
## (`FieldSystem_InitFlagsWarp`) and leaves a companion where the map has them.
static func matter(field: Dictionary) -> bool:
	if not field.has("people"):
		return false
	var rides: bool = int((field.get("player", {}) as Dictionary).get("ride", 0)) in [Gen4FieldPlayer.Ride.BIKE, Gen4FieldPlayer.Ride.SURF]
	return rides or (field["people"] as Array).any(func(row: Dictionary) -> bool: return int(row["movement"]) == Gen4ObjectMind.FOLLOW_PLAYER and int(row["id"]) != Gen4Object.MATE)


func write(place: Dictionary, people: Array) -> void: ## Behind the player, who stands at [param place].
	for index: int in SIZE * COUNT:
		_block.bytes[_at + index] = 0
	var here: Array = [int(place["x"]), int(place.get("y", 0)), int(place["z"])]
	_put(0, PLAYER.merged({"first_way": place["facing"], "facing": place["facing"], "first": here, "tile": here}), LEADS)
	for index: int in mini(people.size(), COUNT - 1):
		_put(index + 1, people[index], _bits(people[index]))


static func _bits(row: Dictionary) -> int:
	var out: int = LEADS if int(row["id"]) == Gen4Object.MATE else PERSISTENT if row.get("persistent", false) else 0
	out |= WAY_LOCKED if row.get("way_locked", false) else 0
	out |= ON_BRIDGE if row.get("on_bridge", false) else 0
	return out | (STANDS_IN if int(row["script_id"]) == Gen4Object.ELSEWHERE else 0)


func _put(index: int, row: Dictionary, status: int) -> void:
	var at: int = _at + index * SIZE
	_block.put(at, 4, MADE | status)
	_block.fields(row, FIELDS, at)
	_block.put(at + MOVING_AT, 1, int(row["facing"]))
	for name: String in TRIPLES:
		_block.numbers(row, name, at + int(TRIPLES[name]), 3, 2)
	_block.put(at + HEIGHT_AT, 4, int(row["tile"][1]) * HALF_SQUARE)
	_bytes(at + MIND_AT, _mind(int(row["movement"]), int(row.get("trainer", 0)), row.get("mind", [0, 0])))
	if int(row.get("trainer", 0)) in WATCHERS:
		_bytes(at + WATCH_AT, [0, 0, 0, row["data"][1], 0, 0 if int(row["trainer"]) == WATCHERS[1] else 1])


func _bytes(at: int, values: Array) -> void:
	for index: int in values.size():
		_block.put(at + index, 1, values[index])


## `unk_0206450C.c`'s structs. Whoever is not here begins with noughts, or sets itself right as it moves.
static func _mind(movement: int, trainer: int, kept: Array) -> Array:
	var turn: int = 1 if trainer == Gen4ObjectMind.SPINNERS[1] else 0
	var side: int = int(kept[1])
	if Gen4ObjectMind.LOOKS.has(movement):
		return [0, 0, 0, 0, Gen4ObjectMind.LOOKS.keys().find(movement)]
	if Gen4ObjectMind.WANDERS.has(movement):
		return [0, 0, 0, 0, 0, 0, 0, 0, Gen4ObjectAction.WALK, 0, 0, 0, FIRST_WANDER + Gen4ObjectMind.WANDERS.keys().find(movement)]
	if movement in range(FACES, FACES + 4):
		return [movement - FACES, 0, 0, 0, kept[0]]
	if movement in [Gen4ObjectMind.ROTATE_LEFT, Gen4ObjectMind.ROTATE_RIGHT, Gen4ObjectMind.SPIN]:
		return [2 if movement == Gen4ObjectMind.ROTATE_LEFT else 3]
	if movement == Gen4ObjectMind.BACK_AND_FORTH:
		return [0, 0, side, 0, 0, turn]
	if movement in range(Gen4ObjectMind.FIRST_ROUND, Gen4ObjectMind.FIRST_ROUND + Gen4ObjectMind.ROUNDS.size()):
		return [0, side, 2, 0 if movement in Gen4ObjectMind.ALONG_X else 1, movement - LISTS_BEFORE, 0, 0, 0, 0, turn]
	if movement in range(Gen4ObjectMind.DISGUISES, Gen4ObjectMind.DISGUISES + 4):
		return [0, movement - Gen4ObjectMind.DISGUISES]
	return []
