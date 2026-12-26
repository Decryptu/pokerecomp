class_name Gen4FieldPlaces
extends RefCounted
## Where the player was, came in, blacks out to and flies to (`field_overworld_state.c`, `spawn_locations.c`). A
## place is `{map, warp, x, z, way}`, with warp -1 for a plain square; they live in the saved record of the field.

const NO_WARP: int = -1
const DYNAMIC: int = 0x100 ## `WARP_ID_DYNAMIC`: the warp leads back to where the player came from.
const ROW: int = 16
const HEARTGOLD_ROW: int = 18
const BLOCK: int = 32
const TRAIL: int = 6 ## `OVERWORLD_MAP_HISTORY_LENGTH`

var memory: Dictionary ## `previous`, `entrance`, `exit`, `special` and `blackout`, JSON-safe.
var spawns: Array[Dictionary] = [] ## `{home, fly, special, blackout_point, unlocks, flag}`, the first three being places.
var _state: Gen4State


func _init(files: Gen4Files, state: Gen4State, record: Dictionary, family: StringName) -> void:
	memory = record
	_state = state
	var bytes: PackedByteArray = files.member(&"table/spawns")
	var size: int = HEARTGOLD_ROW if family == &"heartgold" else ROW
	for at: int in range(0, bytes.size() - size + 1, size):
		spawns.append(_heartgold_spawn(bytes, at) if family == &"heartgold" else _spawn(bytes, at))


static func place(map: int, warp: int, x: int = 0, z: int = 0, way: int = Gen4Object.Way.SOUTH) -> Dictionary: ## `Location_Set`
	return {"map": map, "warp": warp, "x": x, "z": z, "way": way}


static func _spawn(bytes: PackedByteArray, at: int) -> Dictionary:
	var fly: Dictionary = place(bytes.decode_u16(at + 6), NO_WARP, bytes.decode_u16(at + 8), bytes.decode_u16(at + 10))
	return {
		"home": place(bytes.decode_u16(at), NO_WARP, bytes.decode_u16(at + 2), bytes.decode_u16(at + 4), Gen4Object.Way.NORTH), "fly": fly, "special": fly,
		"blackout_point": bytes[at + 12] != 0, "unlocks": bytes[at + 13] != 0, "flag": bytes.decode_u16(at + 14),
	}


static func _heartgold_spawn(bytes: PackedByteArray, at: int) -> Dictionary:
	return {
		"home": place(bytes.decode_u16(at + 2), NO_WARP, bytes[at + 4], bytes[at + 5], Gen4Object.Way.NORTH),
		"fly": place(bytes.decode_u16(at + 6), NO_WARP, bytes.decode_u16(at + 8), bytes.decode_u16(at + 10)),
		"special": place(bytes.decode_u16(at + 12), NO_WARP, bytes.decode_u16(at + 14), bytes.decode_u16(at + 16)),
		"blackout_point": bytes[at + 1] & 1 != 0, "unlocks": bytes[at + 1] & 2 != 0, "flag": bytes[at],
	}


func remember(name: String, where: Dictionary) -> void:
	memory[name] = where.duplicate()


func recall(name: String) -> Dictionary: ## Whole numbers again, whatever the save made of them.
	var out: Dictionary = {}
	var row: Dictionary = memory.get(name, {})
	for key: String in row:
		out[key] = int(row[key])
	return out


func spawn(number: int) -> Dictionary: ## Numbered from 1; another number gives the first.
	return spawns[number - 1 if number > 0 and number <= spawns.size() else 0] if not spawns.is_empty() else {}


func blackout() -> Dictionary: ## `Location_InitBlackOut`
	return spawn(int(memory.get("blackout", 1))).get("home", {})


func blackout_outside() -> Dictionary: ## `Location_InitFly` of the same: where Teleport leads.
	return spawn(int(memory.get("blackout", 1))).get("fly", {})


func set_blackout(number: int) -> void: ## Where the player wakes up from now on.
	memory["blackout"] = number


func home_spawn(map: int) -> int: ## `GetMapBlackOutWarpId`: 0 when nobody wakes up there.
	for index: int in spawns.size():
		if spawns[index].home.map == map and spawns[index].blackout_point:
			return index + 1
	return 0


func fly_spawn(map: int) -> int: ## `GetMapFlyWarpId`
	for index: int in spawns.size():
		if spawns[index].fly.map == map and spawns[index].blackout_point:
			return index + 1
	return 0


func visited(number: int) -> bool: ## `CheckFlyLocationUnlocked`
	return _state.flag(Gen4FieldFlags.FLY_POINTS + int(spawn(number).get("flag", 0)))


func flown_to(map: int, block: Vector2i) -> int: ## `GetSpawnIdByMapAndCoords`: the one on that block, else the map's last.
	var out: int = 0
	for index: int in spawns.size():
		var to: Dictionary = spawns[index].fly
		if to.map == map:
			out = index + 1
			if Vector2i(to.x, to.z) / BLOCK == block:
				return out
	return out


func pass_by(tile: Vector3i, way: int, warped: bool = false) -> void: ## `OverworldMapHistory_Push`: which blocks of the region the player came by, for the town map.
	var block: Array = [tile.x / BLOCK, tile.z / BLOCK]
	var trail: Array = memory.get_or_add("trail", [])
	var last: Array = memory.get("block", [])
	if not last.is_empty() and int(last[0]) == block[0] and int(last[1]) == block[1]:
		return
	trail.append(block + [way])
	if trail.size() > TRAIL:
		trail.pop_front()
	if not warped:
		memory["block"] = block


## For [Gen4TownMapPage]: the player's block, those before it, the last first, and the one that a map of
## its own stands for, which only HeartGold's headers tell.
func whereabouts(header: Dictionary, tile: Vector3i) -> Dictionary:
	var outside: bool = int(header.matrix) == 0
	var here: Dictionary = {"x": tile.x, "z": tile.z} if outside else recall("exit")
	var trail: Array[Vector2i] = []
	for row: Array in (memory.get("trail", []) as Array).slice(0, -1):
		trail.push_front(Vector2i(int(row[0]), int(row[1])))
	var inside := Vector2i.ZERO if outside else Vector2i(header.get("world_x", 0), header.get("world_y", 0))
	return {"block": Vector2i(here.get("x", 0), here.get("z", 0)) / BLOCK, "trail": trail, "inside": inside}


func arrive(map: int) -> void: ## `TryUnlockFlyLocationByMap`
	for row: Dictionary in spawns:
		if row.fly.map == map and row.unlocks:
			_state.set_flag(Gen4FieldFlags.FLY_POINTS + int(row.flag))
			return
