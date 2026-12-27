class_name Gen5Tower
extends Gen5Hall
## A visit to the Black Tower or the White Treehollow (`save_data_key_data.c`, `gimmick_infinity_dungeon.c`), whichever
## the player's city is. `state.extra.tower` holds `{progress, seed, beaten, healed, done, floor, room, money}`, from
## which [Gen5TowerFloors] is made again whenever it is needed.

const RECORD: String = "tower"
const FLOORS: Array[int] = [1, 1, 1, 1, 1, 2, 3, 2, 3, 4] ## By area.
const LEVELS: Array[int] = [47, 50, 53, 56, 59, 62, 65, 68, 71, 74] ## The lowest of four.
const SPREAD: int = 4
const FIRST_BODY: int = 0xB0 ## The number of the first trainer of a floor on the map.
const TEAM: int = 2
const TRAINER_SCRIPT: int = 0x29F9
const TABLES: Array[StringName] = [&"tower_rooms", &"tower_room_counts", &"tower_challengers", &"tower_shares", &"tower_first_trainers", &"tower_first_floors"]
const MANNER: int = 24
const TALKER: int = 8
const SONG: int = 1130 ## `SEQ_BGM_VS_TRAINER`
const VICTORY_SONG: int = 1149 ## `SEQ_BGM_WIN2`
const GROUNDS: Array[int] = [0x12, 0x13] ## By city.
const PRIZE: int = 10
const RICH_PRIZE: int = 50
const RICH: Array[int] = [620, 639] ## The numbers of the last area's best.
const MOST_MONEY: int = 9999999

enum Tells { WHERE, FLOOR, COMPANY, SEX, HABITS, HEALER, PLAIN, GOAL } ## What somebody met there knows of.

const NOTHING_TO_TELL: int = 0x1E0 ## Rows of the text, to which each way of speaking adds its own number.
const WHERE: int = 0xC0 ## And one of [constant WAYS] further, as for the healers and the goal.
const HEALER: Array[int] = [0x198, 0x158] ## By city.
const GOAL_WHERE: int = 0x210
const GOAL_ELSEWHERE: int = 0x200
const GOAL_HERE: int = 0x208
const DEEPER: Array[int] = [0xA0, 0xA8] ## By city, when the boss is further on; the other one when they are behind.
const THIS_FLOOR: int = 0xB0
const COMPANY: int = 0xF8 ## And eight more for each who waits in the boss's room.
const A_MAN: int = 0x120
const A_WOMAN: int = 0x128
const PLAIN: int = 0x150
const BOSS_BEFORE: int = 0x1EC
const BOSS_AFTER: int = 0x1F6

var _plan: Gen5TowerFloors
var _plan_key: Array = []
var _dice := Gen5Random.new()


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state, RECORD)
	trainers_from = &"tower_trainers"
	sets_from = &"tower_mons"


static func first_floor(area: int) -> int:
	return FLOORS.slice(0, area).reduce(func(sum: int, count: int) -> int: return sum + count, 0)


static func has_beaten(state: Gen4State, body: int) -> bool: ## The trainer with that number on the map.
	var record: Dictionary = memory_of(state, RECORD)
	var on: int = int(record.get("floor", 0)) - first_floor(_area_of(int(record.get("floor", 0))))
	var row: Array = record.get("beaten", [])
	return on < row.size() and int(row[on]) >> (body - FIRST_BODY) & 1 == 1


static func _area_of(floor_number: int) -> int:
	return range(FLOORS.size() - 1, -1, -1).filter(func(area: int) -> bool: return first_floor(area) <= floor_number)[0]


# The visit.


func value(key: String) -> int:
	return int(memory.get(key, 0))


func city() -> Gen5Keys.City:
	return Gen5Keys.city(_state, _data.id)


func progress(of: int = city()) -> int: ## Areas whose master was beaten.
	return _cell("progress", of)


func set_progress(areas: int) -> void:
	_set_cell("progress", city(), areas)


func area() -> int:
	return _area_of(value("floor"))


func floor_in_area() -> int:
	return value("floor") - first_floor(area())


func begin() -> void:
	memory.merge({"seed": _state.random.next() | _state.random.next() << 16, "beaten": [], "healed": 0, "done": 0, "floor": 0, "room": 0, "money": _state.money}, true)


func beaten(on: int, place: int) -> bool:
	return _cell("beaten", on) >> place & 1 == 1


func set_beaten(place: int, on: bool) -> void:
	var before: int = _cell("beaten", floor_in_area())
	_set_cell("beaten", floor_in_area(), before | 1 << place if on else before & ~(1 << place))


func beaten_everywhere() -> int:
	var out: int = 0
	for on: int in Gen5TowerFloors.MOST_FLOORS:
		for place: int in Gen5TowerFloors.MOST_PEOPLE:
			out += int(beaten(on, place))
	return out


func boss_beaten() -> bool:
	return beaten(plan().target.x, plan().target.z)


func healed(number: int) -> bool: ## Whether that doctor or nurse has done their work.
	return value("healed") >> maxi(plan().healers.find(number), 0) & 1 == 1


func set_healed(number: int, on: bool) -> void:
	Gen5FieldPuzzle.set_bit(memory, "healed", maxi(plan().healers.find(number), 0), on)


func earned() -> int: ## Since the visit began: leaving early costs it.
	return clampi(_state.money - value("money"), 0, MOST_MONEY)


# The floors.


func plan() -> Gen5TowerFloors:
	var first: int = maxi(progress(0), progress(1))
	var by_hand: int = progress() if first < 2 and first <= area() else -1
	var key: Array = [city(), area(), value("seed"), by_hand]
	if _plan == null or key != _plan_key:
		var tables: Dictionary[StringName, PackedByteArray] = {}
		for name: StringName in TABLES:
			tables[name] = Gen5Tables.of(_files, name)
		_plan = Gen5TowerFloors.new(tables, key[0], key[1], FLOORS[key[1]], key[2], by_hand)
		_plan_key = key
	return _plan


func here() -> Gen5TowerFloors.Room:
	return plan().room(floor_in_area(), value("room"))


func below_goal() -> bool:
	return plan().below_goal(floor_in_area(), value("room"))


func trainer_at(place: int) -> int:
	return plan().trainers[floor_in_area()][place]


func class_of(number: int) -> int:
	return _sheet(number).decode_u16(0)


func is_boss(place: int) -> bool:
	return plan().target.x == floor_in_area() and plan().target.z == place


func goal_floor() -> int: ## As the player counts.
	return first_floor(area()) + plan().goal.x + 1


func people() -> Array[Dictionary]: ## Who waits in this room, as [method Gen5Actors.add_row] takes them.
	var out: Array[Dictionary] = []
	var type: int = here().type
	for which: int in plan().people_in(type):
		var place: int = plan().place_of(floor_in_area(), value("room"), which)
		var number: int = trainer_at(place)
		if number < _files.count(trainers_from) - 1:
			out.append(_person(plan().stand(type, which), FIRST_BODY + place, looks_of(class_of(number))))
	return out


func _person(stand: Vector3i, body: int, look: int) -> Dictionary:
	var row: PackedByteArray = _manner(stand.x)
	return {"id": body, "gfx": look, "movement": row.decode_u16(0), "trainer": row.decode_u16(2), "flag": 0, "script": TRAINER_SCRIPT, "facing": row.decode_u16(4),
		"data": PackedInt32Array([row.decode_u16(6), row.decode_u16(8), 0]), "range_x": row.decode_s32(12), "range_z": row.decode_s32(16),
		"rail": false, "x": stand.y, "y": 0, "z": stand.z}


func _manner(number: int) -> PackedByteArray:
	return Gen5Tables.of(_files, &"tower_manners").slice(number * MANNER, (number + 1) * MANNER)


func master() -> Vector2i: ## Who waits at the end of the area: their trainer's number and their look.
	var row: int = area()
	if row == FLOORS.size() - 1 and city() != Gen5Keys.city_of(_data.id):
		row += 1
	var at: int = ((1 - city()) * (FLOORS.size() + 1) + row) * 8
	var rows: PackedByteArray = Gen5Tables.of(_files, &"tower_masters")
	return Vector2i(rows.decode_u16(at), rows.decode_u16(at + 4))


# What they tell.


func _speaker(look: int) -> PackedByteArray:
	var rows: PackedByteArray = Gen5Tables.of(_files, &"tower_talkers")
	for at: int in range(0, rows.size(), TALKER):
		if rows.decode_u32(at) == look:
			return rows.slice(at + 4, at + 6)
	return PackedByteArray([0, 0])


func boss_words(look: int, before: bool) -> int:
	return (BOSS_BEFORE if before else BOSS_AFTER) + _speaker(look)[1]


func hint(look: int, place: int) -> int: ## The row of what somebody beaten tells.
	var speaker: PackedByteArray = _speaker(look)
	var tells: int = Tells.GOAL if is_boss(place) else int(speaker[0])
	return speaker[1] + (NOTHING_TO_TELL if boss_beaten() and tells < Tells.HEALER else _hint(tells))


func _hint(tells: int) -> int:
	var on: int = floor_in_area()
	var target: Vector3i = plan().target
	var room: Gen5TowerFloors.Room = plan().room(target.x, target.y)
	match tells:
		Tells.WHERE:
			return NOTHING_TO_TELL if target.x != on or target.y == value("room") else WHERE + _way_to(target.y)
		Tells.FLOOR:
			return THIS_FLOOR if target.x == on else DEEPER[city() ^ int(on > target.x)]
		Tells.COMPANY:
			var company: int = plan().people_in(room.type)
			return COMPANY + company * 8 if company in range(1, 5) else NOTHING_TO_TELL
		Tells.SEX:
			return A_WOMAN if Gen5Pics.trainer_is_female(_data, class_of(plan().trainers[target.x][target.z])) else A_MAN
		Tells.HABITS:
			return _manner(plan().stand(room.type, target.z - plan().place_of(target.x, target.y)).x).decode_u16(20)
		Tells.HEALER:
			var with: int = plan().healer_rooms[on] if on < plan().healer_rooms.size() else 0
			return NOTHING_TO_TELL if with == value("room") else HEALER[city()] + _way_to(with)
		Tells.PLAIN:
			return PLAIN
	if FLOORS[area()] > 1:
		return GOAL_HERE if plan().goal.x == on else GOAL_ELSEWHERE
	return GOAL_WHERE + _way_to(plan().goal.y)


func _way_to(room: int) -> int: ## Up, down, left and right of here; then up and down on the right, and on the left. Eight rows each.
	var stride: int = Gen5TowerFloors.STRIDE
	var from := Vector2i(value("room") % stride, value("room") / stride)
	var to := Vector2i(room % stride, room / stride)
	if to.x == from.x:
		return 8 * int(to.y >= from.y)
	if to.y == from.y:
		return 0x18 if to.x < from.x else 0x10
	return (0x20 if to.x > from.x else 0x30) + 8 * int(to.y > from.y)


# The battle.


func who(number: int) -> Dictionary:
	return {"number": number, "class": class_of(number), "name": _texts(&"tower_trainers")[number], "ivs": 0}


func line(number: int, which: int = 0) -> String:
	return Gen5TrainerWords.of(_data.id, _files, Gen5TrainerWords.TOWER + number, Gen5TrainerWords.When.LOST) if which == 2 else ""


func challenge(place: int) -> Dictionary: ## The request for [method Gen5FieldBattles.fight]. The same trainer always brings the same Pokémon.
	_dice.value = plan().battle_seeds[floor_in_area()][place]
	var number: int = trainer_at(place)
	var met: Dictionary = who(number).merged(_draw_sets(_sheet(number), TEAM, []))
	met["trainer_id"] = _draw_trainer_id()
	met = again(met, LEVELS[area()] + _draw() % SPREAD)
	var prize: int = RICH_PRIZE if number >= RICH[0] and number <= RICH[1] else PRIZE
	return {"kind": Gen5FieldBattles.Kind.TRAINER, "foes": [], "enemy": met["party"], "trainer_a": _named(met, THINKS).merged({"money": prize}), "no_bag": true,
		"unregistered": true, "background": area(), "terrain": GROUNDS[city()], "music": SONG, "win_music": VICTORY_SONG}


func _draw() -> int: ## `BattleInst_Random16`
	return maxi(_dice.draw() - 1, 0) / 0xFFFF & 0xFFFF
