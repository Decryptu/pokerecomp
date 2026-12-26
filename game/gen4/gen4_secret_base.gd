class_name Gen4SecretBase
extends RefCounted
## The player's own Secret Base (`underground.c`, `secret_bases.c`): where its entrance is, the boulders in it and the
## goods on display. A piece is `[thing, x, z]` by its place: the PC first, then up to fifteen goods, then the boulders.

const WIDTH: int = 32 ## Squares of the map, either way; the room itself is in the middle.
const ROOM := Rect2i(10, 12, 12, 12)
const PC := Vector2i(15, 12)
const EXIT := Vector2i(15, 24)
const DOORSTEP := Vector2i(15, 23)
const MOST_GOODS: int = 15
const MOST_BOULDERS: int = 16
const PIECES: int = 1 + MOST_GOODS + MOST_BOULDERS
const BOULDER: int = 6 ## `UG_GOOD_BIG_BOULDER`; the five before it are the PC with each flag.
const LIMITS: Array[int] = [10, 12, 15, 15, 15] ## By the player's own flag.
const STAYING: Array[int] = [16, 15, 11, 6, 0] ## Boulders that cannot be removed.
const HALVES := Vector3i(5, 6, 2) ## Columns and rows that a boulder is drawn from, and how many of the columns are left of the PC.
const RIGHT: int = 18
const NOWHERE: int = -1

const GOOD: int = 28 ## Bytes a row of `sGoodData`.
const SHAPE: int = 2 ## In it, three rows of three squares: whether each is in the way.
const SHAPE_WIDTH: int = 3
const SAYS: int = 20
const FLAG: int = 0x971 ## `FLAG_CREATED_SECRET_BASE`
const DECORATED: int = 0x972
const TOOLS: Dictionary[int, int] = { ## Goods that work as a trap. `SecretBases_GetTrapIDFromGoodID`
	56: 11, 57: 12, 58: 18, 59: 19, 60: 20, 61: 21, 62: 22, 63: 23, 64: 24, 65: 25, 66: 26, 67: 27, 68: 28, 69: 29, 70: 30, 71: 31,
}

var kept: Dictionary
var _own: Gen4Underground
var _goods: PackedByteArray


func _init(own: Gen4Underground, goods: PackedByteArray) -> void:
	_own = own
	_goods = goods
	kept = own.kept.get_or_add("base", {})
	(kept.get_or_add("goods", []) as Array).resize(MOST_GOODS)
	(kept.get_or_add("boulders", []) as Array).resize(MOST_BOULDERS)


func active() -> bool:
	return kept.get("active", false)


func entrance() -> Vector2i:
	return Vector2i(int(kept.get("x", 0)), int(kept.get("z", 0)))


func way() -> int: ## Out of it.
	return int(kept.get("way", Gen4Object.Way.NORTH))


func open_at(at: Vector2i, facing: int) -> void: ## `SecretBase_SetEntrance`
	kept.merge({"active": true, "x": at.x, "z": at.y, "way": facing}, true)


func dig(random: Gen4SdkRandom) -> void: ## `SecretBases_CreateBase`: nothing on display, and boulders all over the place.
	kept["goods"].fill(null)
	var taken: Array[Vector2i] = [PC + Vector2i.RIGHT]
	while taken.size() <= MOST_BOULDERS:
		var column: int = random.below(HALVES.x)
		var x: int = column * 2 + ROOM.position.x if column < HALVES.z else (column - HALVES.z - 1) * 2 + RIGHT
		var at := Vector2i(x, random.below(HALVES.y) * 2 + ROOM.position.y)
		if at not in taken:
			kept["boulders"][taken.size() - 1] = [at.x, at.y]
			taken.append(at)


func piece(place: int) -> Array: ## Empty for none. `SecretBase_GetGoodIDAtIndex` and its like.
	if place == 0:
		return [1 + Gen4UndergroundRecords.flag(_own), PC.x, PC.y]
	if place <= MOST_GOODS:
		var good: Variant = kept["goods"][place - 1]
		return [int(good[0]), int(good[1]), int(good[2])] if good != null else []
	var boulder: Variant = kept["boulders"][place - 1 - MOST_GOODS]
	return [BOULDER, int(boulder[0]), int(boulder[1])] if boulder != null else []


func size_of(thing: int) -> Vector2i:
	return Vector2i(_goods[thing * GOOD], _goods[thing * GOOD + 1])


func area(place: int) -> Rect2i: ## Empty for none.
	var there: Array = piece(place)
	return Rect2i(Vector2i(there[1], there[2]), size_of(there[0])) if not there.is_empty() else Rect2i()


func _in_the_way(thing: int, square: Vector2i) -> bool: ## `SecretBases_CalculateBaseCollision`, a square counted from the piece's corner.
	if square.x < 0 or square.y < 0 or square.x >= SHAPE_WIDTH or square.y >= SHAPE_WIDTH:
		return false
	if thing < BOULDER:
		return square.y == 0 and square.x < 2
	if thing == BOULDER:
		return square.x < 2 and square.y < 2
	return _goods[thing * GOOD + SHAPE + square.y * SHAPE_WIDTH + square.x] != 0


func good_at(at: Vector2i) -> int: ## What stops the player on a square of the map, 0 for nothing.
	var square: Vector2i = at % WIDTH
	for place: int in PIECES:
		var there: Array = piece(place)
		if not there.is_empty() and _in_the_way(there[0], square - Vector2i(there[1], there[2])):
			return there[0]
	return 0


func says(thing: int) -> int: ## The entry of the records that a trophy tells when looked at, 0 for none.
	return _goods.decode_s32(thing * GOOD + SAYS) if thing > BOULDER else 0


func tool_at(at: Vector2i) -> int: ## The trap that a square works as.
	for place: int in MOST_GOODS:
		var there: Array = piece(place + 1)
		if not there.is_empty() and at % WIDTH == Vector2i(there[1], there[2]):
			return TOOLS.get(there[0], 0)
	return 0


func on_display() -> int:
	return kept["goods"].filter(func(good: Variant) -> bool: return good != null).size()


func limit() -> int: ## `SecretBase_GetPlacedGoodsLimit`
	return LIMITS[Gen4UndergroundRecords.flag(_own)]


func boulders() -> int:
	return kept["boulders"].filter(func(boulder: Variant) -> bool: return boulder != null).size()


func staying() -> int: ## `SecretBase_GetUnremovableBoulderCount`
	return STAYING[Gen4UndergroundRecords.flag(_own)]


func place_at(square: Vector2i) -> int: ## `BaseDecoration_FindGoodOccupyingCoordinates`
	for place: int in PIECES:
		if area(place).has_point(square):
			return place
	return NOWHERE


## `BaseDecoration_CanPlaceGood`: the squares before the PC and inside the exit stay free. The piece at [param but] is
## the one being moved.
func fits(there: Rect2i, but: int = NOWHERE) -> bool:
	for place: int in PIECES:
		if place != but and area(place).intersects(there):
			return false
	return not Rect2i(PC + Vector2i.DOWN, Vector2i(2, 1)).intersects(there) and not there.has_point(DOORSTEP)


func put(slot: int, at: Vector2i) -> int: ## Puts the good in [param slot] of the PC on display, and answers its place.
	var free: int = kept["goods"].find(null)
	kept["goods"][free] = [int(_own.list("goods")[slot]), at.x, at.y, slot]
	return free + 1


func move(place: int, at: Vector2i) -> void:
	var good: Array = kept["goods"][place - 1]
	good[1] = at.x
	good[2] = at.y


func remove(place: int) -> void: ## A good is back in the PC, a boulder is gone.
	if place <= MOST_GOODS:
		kept["goods"][place - 1] = null
	else:
		kept["boulders"][place - 1 - MOST_GOODS] = null


func shows(slot: int) -> bool: ## `Underground_IsGoodAtSlotPlacedInBase`
	return kept["goods"].any(func(good: Variant) -> bool: return good != null and int(good[3]) == slot)


func took(slot: int) -> void: ## A good that was not on display left the PC.
	_shift(slot, -1)


func _shift(after: int, by: int) -> void: ## `Underground_UpdatePlacedGoodSlots`
	for good: Variant in kept["goods"]:
		if good != null and int(good[3]) > after:
			good[3] = int(good[3]) + by


func moved(from: int, after: int) -> void: ## The PC's goods are in another order. `Underground_MoveGoodPC`
	var held: Array = kept["goods"].filter(func(good: Variant) -> bool: return good != null and int(good[3]) == from)
	_shift(after, 1)
	_shift(from, -1)
	for good: Array in held:
		good[3] = after if from < after else after + 1
