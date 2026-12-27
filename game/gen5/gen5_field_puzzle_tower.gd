class_name Gen5FieldPuzzleTower
extends Gen5FieldPuzzle
## The Black Tower and the White Treehollow (`gimmick_infinity_dungeon_gimmick.c`): in the lobby the doors of the lifts
## and the machine that opens the second one, in each room its walls, who waits there and, once the boss is beaten, the
## lift. [Gen5Tower] tells what room it is.

enum Part { DOOR, FAR_DOOR, MACHINE, LIFT }

const MODELS: StringName = &"infinity_dungeon"
const LOBBIES: Array[int] = [479, 478] ## By city.
const FIRST_ROOMS: Array[int] = [481, 480]
const LOBBY_DOOR := Vector3(120, 0, 32)
const FAR_DOORS: Array[Vector3] = [Vector3(182, 0, 32), Vector3(184, 0, 32)]
const ROOM_DOOR := Vector3(104, 0, 0)
const AREAS_AT_FIRST: int = 4 ## With no more of them done, the machine stands before the second door.
const WALLS: Array[Array] = [[0x96, 0x9A, 0x99, 0x9B], [0x97, 0x9D, 0x9E, 0x9C]] ## Props by city and side.
const BARRIERS: Array[Vector2i] = [Vector2i(6, 2), Vector2i(6, 13), Vector2i(11, 7), Vector2i(1, 7)] ## The middle square by side.
const BARRIER: Dictionary = {"look": 0xD1, "id": 0xB9, "script": 2000} ## Someone nobody sees.
const SOUNDS: Array[String] = ["SEQ_SE_SW_MDUN_BL_0%d", "SEQ_SE_SW_MDUN_WH_0%d"]
const MACHINE_SOUND: StringName = &"SEQ_SE_SW_MDUN_BL_06"
const LIFT_SOUND: int = 7
const OPENS: Vector2i = Vector2i(0, 14) ## Pictures of a door's animation.
const CLOSES: Vector2i = Vector2i(15, 29)
const SCREENS: int = Gen5FieldFade.MAIN_BLACK | Gen5FieldFade.SUB_BLACK
const FADE: int = 4
const LIFT_VIEW: Array[int] = [0x1758, 0, 181] ## Pitch, yaw and distance.
const LIFT_TARGET := Vector3(106, 17, 28)

var tower: Gen5Tower
var _walls: Array[int] = []


func enter() -> void:
	tower = Gen5Tower.new(field.data, field.state)
	lay(MODELS, 1 - tower.city())
	for thing: Gen5Thing in things:
		thing.shown = false
		thing.rest()
	if things.is_empty():
		return
	if field.zone in LOBBIES:
		place(Part.DOOR, LOBBY_DOOR)
		place(Part.FAR_DOOR, FAR_DOORS[tower.city()], tower.progress() > AREAS_AT_FIRST)
		place(Part.MACHINE, FAR_DOORS[tower.city()], tower.progress() <= AREAS_AT_FIRST)
		return
	if field.zone in FIRST_ROOMS:
		place(Part.DOOR, ROOM_DOOR)
	if tower.below_goal():
		things[Part.LIFT].shown = true
		things[Part.LIFT].rest(tower.boss_beaten())
	if tower.here().kind != Gen5TowerFloors.Kind.GOAL:
		tower_create_walls([])
		_bar_ways()
		for row: Dictionary in tower.people():
			field.crowd.add_row(row)


func tower_create_walls(_values: PackedInt32Array) -> void:
	_take_walls_away()
	var room: Gen5TowerFloors.Room = tower.here()
	if field.zone in LOBBIES or room.kind == Gen5TowerFloors.Kind.GOAL:
		return
	for side: Gen5TowerFloors.Wall in Gen5TowerFloors.Wall.values():
		var way_on: bool = side == Gen5TowerFloors.Wall.NORTH and (room.kind == Gen5TowerFloors.Kind.START or tower.below_goal())
		if not room.open[side] and not way_on:
			_walls.append(field.props.create(WALLS[tower.city()][side], Vector3.ZERO))


func _take_walls_away() -> void:
	for wall: int in _walls:
		field.props.release(wall)
	_walls.clear()


func _bar_ways() -> void: ## Where the walls are; and before the lift, but for its middle once the boss is beaten.
	var room: Gen5TowerFloors.Room = tower.here()
	for side: Gen5TowerFloors.Wall in Gen5TowerFloors.Wall.values():
		var guarded: bool = side == Gen5TowerFloors.Wall.NORTH and tower.below_goal()
		if room.open[side] and not guarded or side == Gen5TowerFloors.Wall.NORTH and room.kind == Gen5TowerFloors.Kind.START:
			continue
		var along: Vector2i = Vector2i.DOWN if side >= Gen5TowerFloors.Wall.EAST else Vector2i.RIGHT
		for step: int in [0] if side == Gen5TowerFloors.Wall.SOUTH else [-1, 0, 1]:
			if step != 0 or not (guarded and room.open[side] and tower.boss_beaten()):
				_bar(BARRIERS[side] + along * step)


func _bar(at: Vector2i) -> void:
	field.crowd.spawn(at.x, at.y, Gen4Object.Way.NORTH, BARRIER.id, BARRIER.look, 0).script_id = BARRIER.script


func _noise(number: int) -> void:
	field.sound(StringName(SOUNDS[tower.city()] % number))


func tower_call_door_event(values: PackedInt32Array) -> void: ## Which door, and whether it opens.
	var door: Gen5Thing = things[values[0]]
	var opens: bool = values[1] == 1
	var pictures: Vector2i = OPENS if opens else CLOSES
	for motion: Gen5Thing.Motion in door.motions:
		motion.start()
		motion.at = pictures.x
	_noise(1 if opens else 2)
	while door.motions[0].at < pictures.y and door.motions[0].going():
		await field.passed
	for motion: Gen5Thing.Motion in door.motions:
		motion.paused = true


func tower_call_machine_event(_values: PackedInt32Array) -> void: ## It gives way to the second door.
	things[Part.MACHINE].play_all()
	field.sound(MACHINE_SOUND)
	await played(things[Part.MACHINE])
	things[Part.MACHINE].shown = false
	things[Part.FAR_DOOR].shown = true
	while field.sounds(&"effect"):
		await field.passed


func tower_call_lift_event(_values: PackedInt32Array) -> void:
	field.camera.take()
	await _shut_eyes(true)
	_hide_everyone(true)
	_take_walls_away()
	things[Part.LIFT].shown = true
	things[Part.LIFT].rest()
	field.camera.unbind()
	field.camera.move_to(LIFT_VIEW[0], LIFT_VIEW[1], LIFT_VIEW[2] * Gen4Object.UNIT, LIFT_TARGET * Gen4Object.UNIT, 1)
	await _shut_eyes(false)
	things[Part.LIFT].play_all()
	_noise(LIFT_SOUND)
	while range(things[Part.LIFT].motions.size()).any(things[Part.LIFT].going) or field.sounds(&"effect"):
		await field.passed
	await _shut_eyes(true)
	_hide_everyone(false)
	things[Part.LIFT].shown = false
	tower_create_walls([])
	field.camera.to_default(1)
	field.camera.rebind()
	await _shut_eyes(false)
	field.camera.give_back()


func _shut_eyes(shut: bool) -> void:
	field.fade_screens(SCREENS, 0 if shut else Gen5FieldFade.FULL, Gen5FieldFade.FULL if shut else 0, FADE)
	while field.fading() or field.camera.moving():
		await field.passed


func _hide_everyone(hidden: bool) -> void:
	for who: Gen4Object in field.crowd.list:
		who.hidden = hidden
