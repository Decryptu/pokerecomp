class_name Gen5ScriptTower
extends Gen5ScriptHall
## The commands of the Black Tower and the White Treehollow (`script_facility_script_command_black_tower.c`) and of the
## Key System. [Gen5Tower] has the rules; doors, walls and the lift are the zone's machinery's.

enum Info { FIRST_FLOOR, FLOORS, ROOM, TRAINERS, BEATEN, BELOW_GOAL, FLOOR_IN_AREA, PRIZE = 9, PRIZE_COUNT, NEWCOMER }

const ARRIVAL: int = 4 ## Instead of a way: back in the lobby.
const FADED: int = 8
const ROOM_ZONES: Array[Array] = [[481, 483, 486, 484, 493], [480, 482, 485, 487, 492]] ## By city and kind of room.
const DOORS: Array[Vector3i] = [Vector3i(6, 0, 14), Vector3i(6, 0, 1), Vector3i(12, 0, 7), Vector3i(0, 0, 7)] ## Where one comes in, by the way one went.
const GOAL_DOOR := Vector3i(6, 0, 13)
const LIFT := Vector3i(6, 0, 0)
const LOBBY_LIFTS: Array[Vector3i] = [Vector3i(7, 0, 2), Vector3i(11, 0, 2)]
const LAST_AREA_OF_FIRST_LIFT: int = 4
const STEPS: Array[int] = [-Gen5TowerFloors.STRIDE, Gen5TowerFloors.STRIDE, -1, 1]
const DOCTOR: int = 0x32
const NURSE: int = 0x33

var tower: Gen5Tower


func _init(on: Gen5ScriptHost) -> void:
	super(on)
	tower = Gen5Tower.new(on.field.data, on.field.state)


# From room to room.


func do_tower_start_run(_values: PackedInt32Array) -> void:
	tower.begin()


func cmd_tower_change_room(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_change_room.bind(values[0], values[1] == FADED, values[2] == FADED))
	return true


func _change_room(way: int, fades_out: bool, fades_in: bool) -> void:
	field.crowd.set_paused(true)
	if fades_out:
		await _fade(true, way)
	if way == ARRIVAL:
		await _arrive(Gen5FieldPuzzleTower.LOBBIES[tower.city()], LOBBY_LIFTS[int(tower.area() > LAST_AREA_OF_FIRST_LIFT)], Gen4Object.Way.SOUTH)
	else:
		var room: int = tower.value("room") + STEPS[way]
		tower.memory["room"] = room if room in range(Gen5TowerFloors.ROOMS) else tower.value("room")
		var goal: bool = tower.here().kind == Gen5TowerFloors.Kind.GOAL and way != Gen4Object.Way.NORTH
		await _arrive(_zone_here(), GOAL_DOOR if goal else DOORS[way], way)
	if fades_in:
		await _fade(false, way)
	field.crowd.set_paused(false)


func _fade(out: bool, way: int) -> void:
	if way != ARRIVAL and out:
		await field.changes.cover(Gen5FieldChanges.Look.BLACK)
		return
	if way != ARRIVAL:
		await field.changes.uncover(Gen5FieldChanges.Look.BLACK)
		return
	field.fade_screens(Gen5FieldPuzzleTower.SCREENS, 0 if out else Gen5FieldFade.FULL, Gen5FieldFade.FULL if out else 0, Gen5FieldPuzzleTower.FADE)
	while field.fading():
		await field.ticked


func _zone_here() -> int:
	return ROOM_ZONES[tower.city()][tower.here().kind]


func _arrive(zone: int, at: Vector3i, facing: int) -> void:
	await field.change_zone(&"plain", {"zone": zone, "at": at, "facing": facing})


func cmd_tower_change_floor(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Counted from the lowest of all.
	field.run_task(_change_floor.bind(values[0]))
	return true


func _change_floor(to: int) -> void:
	await _fade(true, ARRIVAL)
	tower.memory.merge({"floor": to, "room": 0}, true)
	await _arrive(_zone_here(), LIFT, Gen4Object.Way.SOUTH)


# Who waits there.


func _place_of(body: int) -> int:
	return clampi(body - Gen5Tower.FIRST_BODY, 0, Gen5TowerFloors.MOST_PEOPLE - 1)


func _look() -> int:
	return host.target.gfx if host.target != null else 0


func cmd_tower_call_battle_event(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	if host.target == null or tower.trainer_at(_place_of(host.target.id)) == Gen5TowerFloors.NOBODY:
		return false
	return fight(tower.challenge(_place_of(host.target.id)).merged({"level_difference": Gen5Keys.level_difference(state, field.header)}))


func do_field_open_restore_lcd(_values: PackedInt32Array) -> void: ## After a defeat: the screens stay dark until the script has led away.
	field.crowd.set_paused(false)


func get_tower_get_trainer_id(values: PackedInt32Array) -> int:
	return tower.trainer_at(_place_of(values[0]))


func get_tower_get_trainer_class(values: PackedInt32Array) -> int:
	return tower.class_of(values[0])


func do_tower_set_trainer_defeated(values: PackedInt32Array) -> void:
	tower.set_beaten(_place_of(values[0]), values[1] != 0)


func get_tower_is_trainer_defeated(values: PackedInt32Array) -> bool:
	return tower.beaten(tower.floor_in_area(), _place_of(values[0]))


func get_tower_is_target_slot(values: PackedInt32Array) -> bool:
	return tower.is_boss(_place_of(values[0]))


func get_tower_get_npc_script(_values: PackedInt32Array) -> int:
	return tower.hint(_look(), _place_of(host.target.id if host.target != null else 0))


func get_tower_get_npc_script_by_result(values: PackedInt32Array) -> int:
	return tower.boss_words(_look(), values[0] == 1)


func get_tower_get_npc_kind(_values: PackedInt32Array) -> int:
	return {DOCTOR: 2, NURSE: 1}.get(_look(), 0)


func get_tower_get_special_trainer_flag(values: PackedInt32Array) -> bool:
	return tower.healed(values[0])


func do_tower_set_special_trainer_flag(values: PackedInt32Array) -> void:
	tower.set_healed(values[0], values[1] != 0)


func get_tower_get_room_npc_count(_values: PackedInt32Array) -> int:
	var plan: Gen5TowerFloors = tower.plan()
	return plan.people_in(plan.room(plan.target.x, plan.target.y).type)


func get_tower_get_area_trainer_code(_values: PackedInt32Array) -> int:
	return tower.master().x


func get_tower_get_area_value(_values: PackedInt32Array) -> int:
	return tower.master().y


# How the visit goes.


func get_tower_get_version(_values: PackedInt32Array) -> int:
	return Gen5TowerFloors.VERSIONS[tower.city()]


func get_tower_get_area(_values: PackedInt32Array) -> int:
	return tower.area()


func get_tower_get_floor_in_area(_values: PackedInt32Array) -> int:
	return tower.floor_in_area()


func get_tower_get_goal_floor(_values: PackedInt32Array) -> int:
	return tower.goal_floor()


func do_tower_set_progress(values: PackedInt32Array) -> void:
	tower.set_progress(values[0])


func get_tower_is_in_challenge(_values: PackedInt32Array) -> int: ## Whether the master was beaten on this visit.
	return tower.value("done")


func do_tower_set_in_challenge(values: PackedInt32Array) -> void:
	tower.memory["done"] = values[0]


func get_tower_has_earned_money(_values: PackedInt32Array) -> bool:
	return tower.earned() > 0


func do_tower_take_earned_money(values: PackedInt32Array) -> void: ## And says how much that was.
	var sum: int = tower.earned()
	if sum > 0:
		host.names[values[0]] = str(sum)
		state.money -= sum


func get_tower_get_info(values: PackedInt32Array) -> Variant:
	var area: int = clampi(values[1], 0, Gen5Tower.FLOORS.size() - 1)
	match values[0]:
		Info.FIRST_FLOOR:
			return Gen5Tower.first_floor(area)
		Info.FLOORS:
			return Gen5Tower.FLOORS[area]
		Info.ROOM:
			return tower.value("room")
		Info.TRAINERS:
			return tower.plan().everyone()
		Info.BEATEN:
			return tower.beaten_everywhere()
		Info.BELOW_GOAL:
			return int(tower.below_goal())
		Info.FLOOR_IN_AREA:
			return tower.floor_in_area()
		Info.PRIZE:
			return tower.plan().prize
		Info.PRIZE_COUNT:
			return tower.plan().prize_count
		Info.NEWCOMER:
			return int(tower.progress(Gen5Keys.City.BLACK) + tower.progress(Gen5Keys.City.WHITE) == 0)
	return null


# The Key System.


func get_key_info_get_my_city_progress(_values: PackedInt32Array) -> int:
	return tower.progress()


func get_key_info_get_chamber_key(_values: PackedInt32Array) -> int:
	return Gen5Keys.chosen(state, Gen5Keys.Setting.CHAMBER)


func get_game_get_my_city(_values: PackedInt32Array) -> int:
	return tower.city()


func cmd_call_unova_link_key_unlock(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	Gen5Keys.win(state, values[0] as Gen5Keys.Kind)
	return ask({"kind": "screen", "screen": "unova_link", "mode": "key", "key": values[0]})
