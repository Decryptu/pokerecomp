class_name Gen5TowerFloors
extends RefCounted
## The floors of one area of the Black Tower or the White Treehollow (`infinity_dungeon_rooms.c`,
## `infinity_dungeon_creator.c`): from one seed always the same rooms, the same trainers in them, the same boss and the
## same gifts. The first two areas a player ever visits are laid out by hand.

enum Wall { NORTH, SOUTH, EAST, WEST }
enum Kind { START, GOAL, ORDINARY = 4 } ## And 2 and 3, rooms of another look.

const STRIDE: int = 4 ## Rooms from one to the one below it.
const ROOMS: int = 16
const BEYOND: Array[int] = [-STRIDE, STRIDE, 1, -1] ## By [enum Wall].
const SIZES: Array[int] = [3, 3, 3, 4, 4, 3, 3, 4, 4, 4] ## Rooms across and down, by area.
const MOST_FLOORS: int = 5
const MOST_PEOPLE: int = 32
const PLAIN: int = 19 ## The type of a room where nobody waits.
const NOBODY: int = 0xFFFF
const STEPS: int = 100
const TYPES: int = 20
const TYPE_ROW: int = 56
const STANDS: int = 8 ## Where the places start in such a row, 12 bytes each.
const TRAINERS: int = 640
const TRAINER_KINDS: int = 30
const VERSIONS: Array[int] = [23, 22] ## By city.
const HEALERS: Array[int] = [640, 650] ## By city: five for the first areas, five for the last.
const HEALERS_AN_AREA: int = 5
const LAST_AREA_OF_FIRST_HEALERS: int = 4
const HAND_LISTS: Array[Array] = [[[0, 5], [1, 2]], [[3, 4], [6, 7]]] ## By city and visit: the list of who waits, and that of the healers.
const HAND_FLOORS: Array[Array] = [[3, 0], [1, 2]]
const HAND_ROOM: int = 24
const HAND_TARGETS: Array[Vector3i] = [Vector3i(0, 2, 0), Vector3i(0, 9, 4)]
const PRIZES: Array[Array] = [[46, 47, 49, 52, 48, 45], [565, 566, 567, 568, 569, 570, 50], [169, 170, 171, 172, 173, 174, 50]]
const CHANCES: Array[Array] = [[17, 17, 17, 17, 16, 16], [15, 15, 15, 15, 15, 15, 10]] ## In a hundred.
const PRIZE_OF_AREA: Array[int] = [0, 0, 0, 0, 0, 1, 1, 1, 1, 2]
const PRIZE_COUNTS: Array[int] = [1, 1, 1, 2, 2, 1, 1, 2, 2, 1]


class Room extends RefCounted:
	var type: int = PLAIN
	var kind: int = Kind.ORDINARY
	var open: Array[bool] = [false, false, false, false] ## By [enum Wall].


	func dug() -> bool:
		return true in open


var floors: Array[Array] = [] ## Of [Room], [constant ROOMS] a floor.
var trainers: Array[PackedInt32Array] = [] ## By floor and place on it.
var battle_seeds: Array[PackedInt32Array] = []
var healers := PackedInt32Array()
var healer_rooms: Array[int] = [] ## By floor.
var goal := Vector2i(0, 0) ## Floor and room.
var target := Vector3i(0, 0, 0) ## The boss: floor, room and place on the floor.
var prize: int = 0
var prize_count: int = 0

var _tables: Dictionary[StringName, PackedByteArray]
var _city: int
var _area: int
var _size: int


## [param tables] by their names in [Gen5Tables]; [param by_hand] is 0 or 1 for a first visit, else -1.
func _init(tables: Dictionary[StringName, PackedByteArray], city: int, area: int, count: int, start: int, by_hand: int = -1) -> void:
	_tables = tables
	_city = city
	_area = area
	_size = SIZES[area]
	var dice: Gen5Random = _dice(start)
	var people: int = dice.draw()
	var rooms: int = dice.draw()
	var gifts: int = dice.draw()
	for index: int in MOST_FLOORS:
		var seeds := PackedInt32Array()
		for place: int in MOST_PEOPLE:
			seeds.append(dice.draw() & 0xFFFF)
		battle_seeds.append(seeds)
	if by_hand < 0:
		_dig(_dice(rooms), count)
		_fill(_dice(people))
	else:
		_copy(by_hand)
	_pick_prize(_dice(gifts))


static func _dice(start: int) -> Gen5Random:
	var out := Gen5Random.new()
	out.value = start & 0xFFFFFFFF
	return out


static func _shuffle(list: Array[int], dice: Gen5Random) -> void:
	for index: int in list.size():
		var other: int = dice.below(list.size())
		var held: int = list[other]
		list[other] = list[index]
		list[index] = held


# What is asked.


func room(on: int, index: int) -> Room:
	return floors[on][index]


func people_in(type: int) -> int:
	return _tables[&"tower_rooms"][type * TYPE_ROW + 1] if type != PLAIN else 0


func place_of(on: int, index: int, which: int = 0) -> int: ## Counted from the floor's first room.
	var before: int = 0
	for earlier: int in index:
		before += people_in(room(on, earlier).type)
	return before + which


func room_of(on: int, place: int) -> int:
	var before: int = 0
	for index: int in ROOMS:
		before += people_in(room(on, index).type)
		if place < before:
			return index
	return 0


func stand(type: int, which: int) -> Vector3i: ## Where one waits, and `x` in [method manner].
	var at: int = type * TYPE_ROW + STANDS + which * 12
	var rows: PackedByteArray = _tables[&"tower_rooms"]
	return Vector3i(rows.decode_u16(at), rows.decode_s32(at + 4), rows.decode_s32(at + 8))


func below_goal(on: int, index: int) -> bool: ## The room with the lift, whose way on the boss guards.
	return index >= STRIDE and on < floors.size() and room(on, index - STRIDE).kind == Kind.GOAL


func everyone() -> int:
	var out: int = 0
	for on: int in floors.size():
		out += place_of(on, ROOMS)
	return out


# The rooms.


func _dig(dice: Gen5Random, count: int) -> void:
	for on: int in count:
		_add_floor()
	goal = Vector2i(dice.below(count), 0)
	var able: Array[int] = []
	for index: int in range(1, (_size - 1) * STRIDE):
		if index % STRIDE < _size:
			able.append(index)
	goal.y = able[dice.below(able.size())]
	room(goal.x, goal.y).kind = Kind.GOAL
	for on: int in count:
		_wander(on, dice)
		if on == goal.x:
			_open(on, goal.y, Wall.SOUTH)
		for index: int in ROOMS:
			if _inside(index) and room(on, index).kind == Kind.ORDINARY:
				var ways: Array[int] = _ways(on, index, true)
				_open(on, index, ways[dice.below(ways.size())])
	for on: int in count:
		_furnish(on, dice)


func _add_floor() -> void:
	floors.append(range(ROOMS).map(func(_index: int) -> Room: return Room.new()))
	room(floors.size() - 1, 0).kind = Kind.START


func _inside(index: int) -> bool:
	return index % STRIDE < _size and index < _size * STRIDE


func _wander(on: int, dice: Gen5Random) -> void: ## Until there is a way to every room.
	var here: int = 0
	var trail: Array[int] = []
	for step: int in STEPS:
		var ways: Array[int] = _ways(on, here, false)
		if not ways.is_empty():
			trail.append(here)
			here = _open(on, here, ways[dice.below(ways.size())])
			continue
		here = trail.pop_back() if not trail.is_empty() else here
		if range(ROOMS).all(func(index: int) -> bool: return not _inside(index) or room(on, index).kind == Kind.GOAL or room(on, index).dug()):
			return


func _open(on: int, index: int, side: Wall) -> int: ## The room it leads to.
	var other: int = index + BEYOND[side]
	room(on, index).open[side] = true
	room(on, other).open[side ^ 1] = true
	return other


func _ways(on: int, index: int, dug_too: bool) -> Array[int]:
	var out: Array[int] = []
	for side: Wall in [Wall.EAST, Wall.WEST, Wall.SOUTH, Wall.NORTH]:
		var other: int = index + BEYOND[side]
		if other < 0 or not _inside(other) or side in [Wall.EAST, Wall.WEST] and other / STRIDE != index / STRIDE:
			continue
		var there: Room = room(on, other)
		if there.kind != Kind.GOAL and (dug_too or not there.dug()):
			out.append(side)
	return out


func _furnish(on: int, dice: Gen5Random) -> void:
	var first: int = ((_city * SIZES.size() + _area) * MOST_FLOORS + on) * TYPES
	var counts: PackedByteArray = _tables[&"tower_room_counts"].slice(first, first + TYPES)
	var types: Array[int] = []
	for type: int in TYPES:
		for copy: int in counts[type]:
			types.append(type)
	_shuffle(types, dice)
	var placed: int = 0
	for index: int in ROOMS:
		if not _inside(index) or room(on, index).kind != Kind.ORDINARY:
			continue
		if on == goal.x and index == goal.y + STRIDE:
			var able: Array = range(PLAIN).filter(func(type: int) -> bool: return counts[type] != 0 and _kind_of(type) == Kind.ORDINARY)
			_set_type(room(on, index), able[dice.below(able.size())])
			continue
		_set_type(room(on, index), types[placed] if placed < types.size() else PLAIN)
		placed += 1


func _kind_of(type: int) -> int:
	return _tables[&"tower_rooms"].decode_u32(type * TYPE_ROW + 4)


func _set_type(of: Room, type: int) -> void:
	of.type = type
	if type != PLAIN:
		of.kind = _kind_of(type)


# Who waits.


func _fill(dice: Gen5Random) -> void:
	for on: int in floors.size():
		var drawn: Array[int] = _draw_trainers(dice)
		_shuffle(drawn, dice)
		var row := PackedInt32Array(drawn)
		var known: int = row.size()
		row.resize(MOST_PEOPLE)
		for place: int in range(known, MOST_PEOPLE):
			row[place] = NOBODY
		trainers.append(row)
		healer_rooms.append(ROOMS)
	target.x = dice.below(floors.size())
	var able: Array[Vector2i] = _boss_places(target.x)
	if able.is_empty():
		return
	var chosen: Vector2i = able[dice.below(able.size())]
	target = Vector3i(target.x, chosen.x, chosen.y)
	var last: Array[int] = []
	var from: int = HEALERS[_city] + (HEALERS_AN_AREA if _area > LAST_AREA_OF_FIRST_HEALERS else 0)
	last.assign(range(from, from + HEALERS_AN_AREA))
	_shuffle(last, dice)
	for on: int in floors.size():
		_place_healer(on, last[on], dice)


func _draw_trainers(dice: Gen5Random) -> Array[int]: ## As many of each kind as the area wants.
	var rows: PackedByteArray = _tables[&"tower_challengers"]
	var by_kind: Dictionary[int, Array] = {}
	for number: int in TRAINERS:
		var at: int = number * 4
		if _area >= rows[at] and _area <= rows[at + 1] and rows[at + 2] in [0, VERSIONS[_city]]:
			by_kind.get_or_add(rows[at + 3], []).append(number)
	var out: Array[int] = []
	for kind: int in TRAINER_KINDS:
		var share: int = _tables[&"tower_shares"][((1 - _city) * SIZES.size() + _area) * TRAINER_KINDS + kind]
		if share == 0:
			continue
		var group: Array[int] = []
		group.assign(by_kind.get(kind, []))
		_shuffle(group, dice)
		out.append_array(group.slice(0, share))
	return out


func _boss_places(on: int) -> Array[Vector2i]: ## Rooms and places; never right below the goal when that comes first.
	var out: Array[Vector2i] = []
	var top: int = -1
	for index: int in ROOMS:
		var here: Room = room(on, index)
		if here.kind == Kind.GOAL:
			top = index
		elif here.kind == Kind.ORDINARY and (top < 0 or top != index - STRIDE):
			for which: int in range(people_in(here.type) - 1, -1, -1):
				out.append(Vector2i(index, place_of(on, index, which)))
	return out


func _place_healer(on: int, number: int, dice: Gen5Random) -> void: ## One a floor; whoever the boss is waits nowhere else.
	healers.append(number)
	if on != target.x:
		var twin: int = trainers[on].slice(0, place_of(on, ROOMS)).find(trainers[target.x][target.z])
		if twin >= 0:
			trainers[on][twin] = number
			healer_rooms[on] = room_of(on, twin)
			return
	var able: Array = range(ROOMS).filter(func(index: int) -> bool: return people_in(room(on, index).type) != 0 and Vector2i(on, index) != Vector2i(target.x, target.y))
	if able.is_empty():
		return
	var chosen: int = able[dice.below(able.size())]
	trainers[on][place_of(on, chosen, dice.below(people_in(room(on, chosen).type)))] = number
	healer_rooms[on] = chosen


# The first visits.


func _copy(visit: int) -> void:
	_add_floor()
	var rows: PackedByteArray = _tables[&"tower_first_floors"]
	for index: int in ROOMS:
		var at: int = (int(HAND_FLOORS[_city][visit]) * ROOMS + index) * HAND_ROOM
		var here: Room = room(0, index)
		here.type = rows[at]
		here.kind = rows[at + 1]
		for side: int in 4:
			here.open[side] = rows.decode_u32(at + 4 + side * 4) != 0
		if here.kind == Kind.GOAL:
			goal = Vector2i(0, index)
	var lists: PackedByteArray = _tables[&"tower_first_trainers"]
	var row := PackedInt32Array()
	for place: int in MOST_PEOPLE:
		row.append(lists.decode_u16((int(HAND_LISTS[_city][visit][0]) * MOST_PEOPLE + place) * 2))
		healers.append(lists.decode_u16((int(HAND_LISTS[_city][visit][1]) * MOST_PEOPLE + place) * 2))
	trainers.append(row)
	var healer: int = range(place_of(0, ROOMS)).find_custom(func(place: int) -> bool: return row[place] >= TRAINERS)
	healer_rooms.append(room_of(0, healer) if healer >= 0 else 0)
	target = HAND_TARGETS[visit]


func _pick_prize(dice: Gen5Random) -> void:
	var roll: int = dice.below(100)
	var from: Array = PRIZES[PRIZE_OF_AREA[_area]]
	for index: int in from.size():
		roll -= int(CHANCES[mini(PRIZE_OF_AREA[_area], 1)][index])
		if roll < 0:
			prize = from[index]
			break
	prize_count = PRIZE_COUNTS[_area]
