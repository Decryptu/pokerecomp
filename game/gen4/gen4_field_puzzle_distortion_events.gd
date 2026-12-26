class_name Gen4FieldPuzzleDistortionEvents
extends RefCounted
## What happens to whoever comes to certain squares of the Distortion World (`ov9_02249960.c`, `DistWorldEvent`): lists
## of commands, each of which is over before the next one begins.

const Way := Gen4Object.Way
const UNIT: int = Gen4Object.UNIT
const TILE: int = Gen4FieldGround.TILE

enum Command {
	MOVE_PERSON, MOVE_LIFT, ADD_PERSON, REMOVE_PERSON, FALL_UP, SCRIPT, PROGRESS, SHADOW, SEEN, SET_PUZZLE, FALL_DOWN, ARRIVAL, UXIE, AZELF, MESPRIT,
	SHOW_ROOM, HIDE_ROOM, CLEAR_PUZZLE,
}

const SHADOW_OF_SCRIPTS: int = 0x02252414 ## `sGiratinaShadowExternal`
const FLOOR: int = 579 ## Where the three spirits show how a boulder falls, and the next one, where they wait.
const NEXT_FLOOR: int = 580
## By spirit: its number above, below, its cry, how many tiles it climbs, and the bits: it was seen, it is below.
const SPIRITS: Dictionary[int, Array] = {
	Command.UXIE: [131, 132, 480, 17, 10, 13], Command.AZELF: [132, 133, 482, 13, 11, 14], Command.MESPRIT: [133, 131, 481, 9, 12, 15],
}
const FALL_GROWS: int = 0x200
const FALL_TOP: int = 2 * UNIT
const HOVER: Array[int] = [0, 2048, 4096, 8192, 16384, 24576, 28672, 32768]
const HOVERS: int = 3
const NEAR_BOULDER: int = -2 ## Tiles.
const AZELF_WALK: Array[int] = [66, 7, 7, 10, 6, 65]
## Mesprit goes round the player, who turns to look at it; the second lists are for a player on the lower square.
const MESPRIT_WALKS: Array[Array] = [
	[66, 15, 15, 16, 16, 19, 19, 17, 17, 18, 18, 16, 16, 19, 19, 17, 17, 18, 18, 18, 18, 14, 10, 66, 11, 11, 7, 65],
	[66, 15, 15, 16, 19, 19, 17, 17, 18, 18, 16, 16, 19, 19, 17, 17, 18, 18, 16, 18, 18, 14, 10, 66, 11, 11, 7, 65],
]
const MESPRIT_SQUARE: int = 67
const PLAYER_LOOKS: Array[int] = [
	66, 63, 63, 2, 60, 60, 60, 0, 60, 60, 60, 3, 60, 60, 60, 1, 60, 60, 60, 2, 60, 60, 60, 0, 60, 60, 60, 3, 60, 60, 60, 1, 60, 60, 60, 2,
]

const GIRATINA: int = 128
const ARRIVAL: StringName = &"SEQ_SE_PL_GIRA"
const ARRIVAL_HEIGHT: int = 160 * UNIT
const ARRIVAL_SLOW: int = 16 * UNIT
const ARRIVAL_BLACK: int = 16 * UNIT
const ARRIVAL_PALES: int = ARRIVAL_BLACK / 90 ## A frame, once it is down.
const ARRIVAL_WAIT: int = 30

const ROOM_LEAN := Vector3i(16, 0, 0)
const ROOM_LEAN_STEPS: int = 20
const ROOM_GROUPS: Array[int] = [1, 2, 3]
const ROOM_WAIT := Vector2i(36, 16) ## Before the first group comes, or goes.
const ROOM_EACH: int = 48
const ROOM_END: int = 8
const APPEAR: StringName = &"SEQ_SE_PL_SYUWA3"

var _world: Gen4FieldPuzzleDistortion
var _field: Gen4Field
var _rest: Array[Vector2i] = [] ## What follows a script that is running.


func _init(world: Gen4FieldPuzzleDistortion) -> void:
	_world = world
	_field = world.field


func leave() -> void:
	_world = null


func happens(at: Vector3i) -> bool: ## `HandleEventAt`
	for row: Dictionary in _world.data.events(_field.map):
		if row.at == at and _world.holds(row.when, row.value):
			begin(row.commands)
			return true
	return false


func begin(address: int) -> void: ## `RunEventCommands`
	_rest = _world.data.commands(address)
	_field.run_task(_go_through)


func goes_on() -> bool: ## The script that was among them is over.
	if _rest.is_empty():
		return false
	_field.run_task(_go_through)
	return true


func _go_through() -> void: ## `CallLoadedEventHandler`
	while not _rest.is_empty():
		var command: Vector2i = _rest.pop_front()
		if command.x == Command.SCRIPT:
			_field.run_script(_number(command.y))
			return
		await _do(command.x, command.y)


func _number(address: int) -> int:
	return _world.data.half(address) & 0xFFFF


func _do(kind: int, address: int) -> void:
	match kind:
		Command.MOVE_PERSON:
			await _world.people.walk(_field.crowd.find(_world.data.word(address)), [_world.data.word(address + 4)])
		Command.MOVE_LIFT:
			await _world.lifts.move(address)
		Command.FALL_UP, Command.FALL_DOWN:
			await _world.falls.ride(address, kind == Command.FALL_DOWN)
		Command.SHADOW:
			await _world.props.pass_by(address)
			_world.props.end_shadow()
		Command.ARRIVAL:
			await _arrive()
		Command.UXIE, Command.AZELF, Command.MESPRIT:
			await _show_boulder(kind)
		Command.SHOW_ROOM:
			await _show_room()
		Command.HIDE_ROOM:
			await _hide_room()
		_:
			_note(kind, address)


func _note(kind: int, address: int) -> void: ## Those that take no time.
	match kind:
		Command.ADD_PERSON:
			_world.people.add(_number(address), _number(address + 2))
		Command.REMOVE_PERSON:
			_world.people.remove(_number(address))
		Command.PROGRESS:
			_field.state.set_variable(Gen4FieldPuzzleDistortion.PROGRESS, _number(address))
		Command.SEEN:
			_field.state.set_flag(Gen4FieldPuzzleDistortion.GIRATINA_SEEN + _number(address))
		Command.SET_PUZZLE:
			_world.note(&"puzzle", _number(address), true)
		Command.CLEAR_PUZZLE:
			_world.note(&"puzzle", _number(address), false)


func shadow(which: int) -> void: ## `DistWorld_StartGiratinaShadowEvent`, beside the script.
	_world.props.pass_by(SHADOW_OF_SCRIPTS + which * Gen4FieldPuzzleDistortionProps.SHADOW_ROW)


## `EventCmdShowUxieBoulderTuto` and its like: a spirit comes up beside a boulder, shows where it goes, and falls into
## the pit itself, to wait on the floor below.
func _show_boulder(kind: int) -> void:
	var row: Array = SPIRITS[kind]
	var who: Gen4Object = _world.people.add(FLOOR, row[0])
	_field.put({"kind": "cry", "species": row[2]})
	await _field.ticked
	while who.nudge.y / TILE < row[3]:
		who.nudge.y += (4 if who.nudge.y / TILE < row[3] - 1 else 2) * UNIT
		await _field.ticked
	match kind:
		Command.UXIE:
			await _hover(who)
		Command.AZELF:
			await _world.people.walk(who, AZELF_WALK)
		Command.MESPRIT:
			await _circle(who)
	var speed: int = FALL_GROWS
	who.nudge.y -= speed
	while who.nudge.y >= TILE:
		await _field.ticked
		speed = mini(speed + FALL_GROWS, FALL_TOP)
		who.nudge.y -= speed
	_field.crowd.remove(who)
	_world.note(&"puzzle", row[4], true)
	_world.note(&"puzzle", row[5], true)
	_world.people.add(NEXT_FLOOR, row[1])


func _hover(who: Gen4Object) -> void: ## Three times over the boulder, and back.
	while who.nudge.z > NEAR_BOULDER * TILE:
		who.nudge.z -= UNIT
		await _field.ticked
	var high: int = who.nudge.y
	for time: int in HOVERS:
		for step: int in HOVER.size() * 4 - 2:
			var at: int = step if step < HOVER.size() * 2 else HOVER.size() * 4 - 2 - step
			who.nudge.y = high + HOVER[at >> 1]
			await _field.ticked
	who.nudge.y = high
	while who.nudge.z < TILE:
		who.nudge.z += UNIT
		await _field.ticked


func _circle(who: Gen4Object) -> void:
	var body: Gen4Object = _field.player.body
	var walk: Array = MESPRIT_WALKS[0 if body.tile.z == MESPRIT_SQUARE else 1]
	var over: Array[bool] = [false]
	_look_after(body, over)
	await _world.people.walk(who, walk)
	while not over[0]:
		await _field.ticked


func _look_after(body: Gen4Object, over: Array[bool]) -> void: ## Beside the spirit's own walk.
	await _world.people.walk(body, PLAYER_LOOKS)
	over[0] = true


func _show_room() -> void: ## `EventCmdShowGiratinaRoomPlatforms`
	_world.lean(ROOM_LEAN, ROOM_LEAN_STEPS)
	await _field.wait(ROOM_WAIT.x - 1)
	for group: int in ROOM_GROUPS:
		_field.put({"kind": "stop_sound", "id": APPEAR})
		_world.show_group(group, true)
		if group != ROOM_GROUPS[-1]:
			await _field.wait(ROOM_EACH)


func _hide_room() -> void: ## `EventCmdHideGiratinaRoomPlatforms`
	await _field.wait(ROOM_WAIT.y - 1)
	for group: int in range(ROOM_GROUPS[-1], ROOM_GROUPS[0] - 1, -1):
		_field.put({"kind": "stop_sound", "id": APPEAR})
		_world.show_group(group, false)
		await _field.wait(ROOM_EACH)
	await _field.wait(ROOM_END)


func _arrive() -> void: ## `EventCmdPlayGiratinaArrival`: Giratina comes down as it gets dark.
	var who: Gen4Object = _world.people.add(Gen4FieldPuzzleDistortion.ROOM, GIRATINA)
	who.nudge.y = ARRIVAL_HEIGHT
	await _field.ticked
	_field.sound(ARRIVAL)
	_field.put({"kind": "field_effect", "effect": "whiten", "object": who, "white": -ARRIVAL_BLACK / UNIT})
	_world.sky.storm()
	var dark: bool = false
	while who.nudge.y >= 0 or not dark:
		dark = _world.sky.darken()
		who.nudge.y -= UNIT if who.nudge.y >= ARRIVAL_SLOW else UNIT / 2
		await _field.ticked
	who.nudge.y = 0
	var black: int = ARRIVAL_BLACK
	while black > 0:
		black = maxi(black - ARRIVAL_PALES, 0)
		await _field.ticked
		_field.put({"kind": "field_effect", "effect": "whiten", "object": who, "white": -black / UNIT})
	await _field.wait(ARRIVAL_WAIT)
