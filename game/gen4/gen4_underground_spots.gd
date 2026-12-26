class_name Gen4UndergroundSpots
extends RefCounted
## Where things lie in the walls and under the floor of the Underground (`mining.c`, `traps.c`): laying them anew
## after a day, and finding them by touch and by standing still.

const MOST_IN_WALLS: int = 250
const HEAPS: int = 14
const SPREAD: int = 20 ## A heap's things lie within half of it from its middle.
const TRIES: int = 100
const MIDDLE_TRIES: int = 20000 ## The cartridge has no end here, and its map has walls enough.
const FEWEST: int = 6
const MORE: int = 6
const MOST_TRAPS: int = 6
const LAID_TRAPS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 13, 14, 18, 19, 23, 29, 24, 25, 26, 27, 30, 31, 20, 21, 22, 28]
const NOWHERE := Vector2i.ZERO

const JOINED: int = 5 ## How much of the smaller sphere goes into the larger.
const REACH: int = 6 ## Steps from the touched square.
const MOST_FOUND: int = 8 ## Of one kind.
const EARSHOT: int = 80 ## Squares either way that standing still tells of.
const NEAREST_WEST: int = 64 ## The cartridge's mistake: the row's limit is used for the column.
const FURTHEST := Vector2i(512, 480)

var spots: Array[Vector2i] = [] ## In the walls, row by row.
var _own: Gen4Underground
var _walled: Callable ## Asked whether a square is wall.


func _init(own: Gen4Underground, walled: Callable) -> void:
	_own = own
	_walled = walled
	for row: Array in own.list("spots"):
		spots.append(Vector2i(int(row[0]), int(row[1])))
	_sort()


func _sort() -> void:
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or a.y == b.y and a.x < b.x)


func lay(size: Vector2i) -> void: ## `MiningEnv_Init`, once a day; [param size] is the map's, in squares.
	if not _own.lays_anew():
		return
	var random := Gen4SdkRandom.new(_own.random_seed(), true)
	spots.clear()
	_own.list("spots").clear()
	_own.list("spawned").clear()
	for sphere: Array in _own.list("buried"):
		_add_spot(_find(Vector2i(int(sphere[1]), int(sphere[2])), random, _may_hold))
	for heap: int in HEAPS:
		_lay_heap(size - Vector2i.ONE * Gen4Matrix.BLOCK * 2, random)
	_sort()
	_own.kept["spawn"] = false


func _lay_heap(room: Vector2i, random: Gen4SdkRandom) -> void: ## `Mining_SpawnMiningSpotsAndTraps`
	var middle: Vector2i = _draw(room, random) + Gen4Underground.CORNER
	var tries: int = MIDDLE_TRIES
	while not _may_hold(middle):
		tries -= 1
		if tries == 0:
			return
		middle = _draw(room, random) + Gen4Underground.CORNER
	for index: int in random.below(MORE) + FEWEST:
		_add_spot(_find(middle, random, _may_hold))
	for index: int in random.below(MOST_TRAPS):
		_lay_trap(middle, random)


static func _draw(room: Vector2i, random: Gen4SdkRandom) -> Vector2i:
	var x: int = random.below(room.x)
	return Vector2i(x, random.below(room.y))


static func _find(middle: Vector2i, random: Gen4SdkRandom, fits: Callable) -> Vector2i:
	for attempt: int in TRIES:
		var at: Vector2i = middle + _draw(Vector2i.ONE * SPREAD, random) - Vector2i.ONE * (SPREAD / 2)
		if fits.call(at):
			return at
	return NOWHERE


func _add_spot(at: Vector2i) -> void:
	if at != NOWHERE and spots.size() < MOST_IN_WALLS:
		spots.append(at)
		_own.list("spots").append([at.x, at.y])


func _lay_trap(middle: Vector2i, random: Gen4SdkRandom) -> void: ## A square that turns out taken costs a draw of its trap as well (`Traps_SpawnRandomTrap`).
	for attempt: int in TRIES:
		var at: Vector2i = middle + _draw(Vector2i.ONE * SPREAD, random) - Vector2i.ONE * (SPREAD / 2)
		if _walled.call(at.x, at.y) or _own.list("spawned").size() >= Gen4Underground.MOST_SPAWNED:
			continue
		var trap: int = LAID_TRAPS[random.below(LAID_TRAPS.size())]
		if trap_at(at) == 0:
			_own.list("spawned").append([trap, at.x, at.y])
			return


func _may_hold(at: Vector2i) -> bool: ## `Mining_CanSpawnMiningSpotOnCoordinates`: wall with floor beside it.
	if not Gen4Underground.in_tunnels(at.x, at.y) or not _walled.call(at.x, at.y):
		return false
	return Gen4Object.STEPS.any(func(way: Vector2i) -> bool: return not _walled.call(at.x + way.x, at.y + way.y))


func has(at: Vector2i) -> bool:
	return at in spots


func remove(at: Vector2i) -> void: ## `Underground_RemoveMiningSpotAtIndex`: one of them, where two fell on the same square.
	spots.erase(at)
	var rows: Array = _own.list("spots")
	for index: int in rows.size():
		if int(rows[index][0]) == at.x and int(rows[index][1]) == at.y:
			rows.remove_at(index)
			return


func trap_at(at: Vector2i) -> int: ## Its number, or 0.
	for row: Array in _own.list("spawned") + _own.list("laid"):
		if int(row[1]) == at.x and int(row[2]) == at.y:
			return int(row[0])
	return 0


func laid_by_player(at: Vector2i) -> bool:
	return _own.list("laid").any(func(row: Array) -> bool: return int(row[1]) == at.x and int(row[2]) == at.y)


func lay_trap(trap: int, at: Vector2i) -> void: ## `Traps_AddPlacedTrapCurrentPlayer`: the oldest makes room.
	var laid: Array = _own.list("laid")
	if laid.size() >= Gen4Underground.MOST_LAID:
		laid.remove_at(0)
	laid.append([trap, at.x, at.y])


func take_trap(at: Vector2i) -> int: ## Out of the ground, whoever laid it. 0 where there is none.
	for whose: String in ["spawned", "laid"]:
		var rows: Array = _own.list(whose)
		for index: int in rows.size():
			if int(rows[index][1]) == at.x and int(rows[index][2]) == at.y:
				return int(rows.pop_at(index)[0])
	return 0


func bury(type: int, size: int, at: Vector2i) -> bool: ## `Spheres_TryBurySphere`: two of one type grow together. False where another lies.
	var there: Array = sphere_at(at)
	if there.is_empty():
		_own.list("buried").append([type, at.x, at.y, size, 0])
		return true
	if int(there[0]) != type:
		return false
	var grown: int = int(there[3])
	there[3] = mini(maxi(size, grown) + mini(size, grown) / JOINED + 1, Gen4Underground.MOST_SIZE)
	return true


func sphere_at(at: Vector2i) -> Array: ## The row of `buried`, or nothing.
	for row: Array in _own.list("buried"):
		if int(row[1]) == at.x and int(row[2]) == at.y:
			return row
	return []


## `UndergroundMan_TouchRadarSearch`: the squares that [param holds] is true for around the touched one, the nearest first.
static func around(touched: Vector2i, holds: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for ring: int in REACH + 1:
		for index: int in maxi(ring * 4, 1):
			var z: int = ring - index if index < ring * 2 else index - ring * 3
			var x: int = index if index < ring else ring * 2 - index if index < ring * 3 else index - ring * 4
			if out.size() < MOST_FOUND and holds.call(touched + Vector2i(x, z)):
				out.append(touched + Vector2i(x, z))
	return out


func within_earshot(from: Vector2i, random: Gen3Random) -> Vector2i: ## `Mining_GetRandomNearbyMiningSpotIndex`, or [constant NOWHERE].
	if not Gen4Underground.in_tunnels(from.x, from.y):
		return NOWHERE
	var west: int = maxi(from.x - EARSHOT, NEAREST_WEST)
	var east: int = mini(from.x + EARSHOT, FURTHEST.x)
	var near: Array[Vector2i] = spots.filter(func(at: Vector2i) -> bool:
		return absi(at.y - from.y) <= EARSHOT and at.y <= FURTHEST.y and at.x > west and at.x < east)
	return near[random.next() % near.size()] if not near.is_empty() else NOWHERE
