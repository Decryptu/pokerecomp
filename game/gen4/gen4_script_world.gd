class_name Gen4ScriptWorld
extends Gen4ScriptCommands
## The script commands about the map itself: fades, warps, doors, machines and what lies on the ground.

const TAG_BALLS: int = 0x10
const TAG_SCREEN: int = 0x20
const TAG_LIFT: int = 1
const BALL_FRAMES: Dictionary[StringName, int] = {&"diamond": 15, &"platinum": 15, &"heartgold": 12} ## `HEALING_MACHINE_ANIMATION_POKEBALL_MAX_TICKS`
const HEALERS: Dictionary[StringName, Array] = { ## The machine, its screen, a ball in it, and the Hall of Fame's.
	&"diamond": [123, 124, 517, 507], &"platinum": [123, 124, 517, 507], &"heartgold": [0x24, 0x25, 0x6B, 0x24],
}
const COMPUTERS: Dictionary[StringName, Array] = {&"diamond": [119, 112, 115, 248], &"platinum": [119, 112, 115, 248], &"heartgold": [0x21, 0x8A]}
const LIFT: Dictionary[StringName, int] = {&"diamond": 498, &"platinum": 498, &"heartgold": 0xD0}
const BALL_AT := Vector3(4.5, 12.0, 4.5)
const OBSTACLE_FRAMES: int = 45
const OBSTACLE_SOUNDS: Array[StringName] = [
	&"SEQ_SE_DP_FW015", &"SEQ_SE_DP_FW088", &"SEQ_SE_DP_FW088", &"SEQ_SE_DP_FW015", &"SEQ_SE_GS_ZUTUKI", &"SEQ_SE_GS_ZUTUKI",
]
const BY_FOLLOWER: Array[int] = [2, 3, 5] ## Of HeartGold's obstacles.
const HEADBUTT: int = 4 ## And 5.
const DIM: int = 26 ## The weather of a room at night.
const KNOCK: int = 8 * Gen4Object.UNIT ## Half a square.
const BOAT_WAY_EAST: int = 2
const BOAT_WAY_SOUTH: int = 3 ## `BOAT_TRAVEL_DIR_NORTH_TO_SOUTH`


func cmd_fade_screen(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.start_fade(values[2] % 2 == 0, values[0], values[1], values[2], values[3] != 0)
	return false


func cmd_wait_fade_screen(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return not field.fading())


func cmd_warp(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.warps.jump.bind(Gen4FieldPlaces.place(values[0], Gen4FieldPlaces.NO_WARP, values[2], values[3], values[4])))
	return true


func cmd_return_to_field(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Whoever answered for a full screen has already come back.
	return true


func cmd_wait_for_transition(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return true


func cmd_use_rock_climb(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.moves.climb_rock.bind(field.player.body.facing, values[0]))
	return true


func cmd_use_surf(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.encounters.break_chain()
	field.run_task(field.moves.surf.bind(field.player.heading(), values[0]))
	return true


func cmd_use_waterfall(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.moves.climb_waterfall.bind(field.player.body.facing, values[0]))
	return true


func cmd_use_whirlpool(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.moves.whirl.bind(field.player.body.facing, values[0]))
	return true


func cmd_play_hm_cut_in(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.moves.cut_in.bind(values[0]))
	return true


func cmd_do_flash_transition(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _set_weather(Gen4FieldLoader.LIT[field.family])


func cmd_do_defog_transition(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _set_weather(0)


func _set_weather(id: int) -> bool:
	field.weather = id
	put({"kind": "weather", "weather": id})
	return true


func cmd_dim_eterna_building(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ScrCmd_2CD`: seen only, the map keeps its own weather.
	put({"kind": "weather", "weather": DIM, "at_once": true})
	return true


func cmd_get_overworld_weather(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.weather)
	return false


func cmd_start_destroy_obstacle_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Tells the variable once it is over.
	var who: Gen4Object = field.player.body
	if field.is_heartgold() and values[0] in BY_FOLLOWER and field.follower.body() != null:
		who = field.follower.body()
	var tile: Vector3i = who.ahead(who.facing)
	put({"kind": "field_effect", "effect": "obstacle", "what": values[0], "object": who, "x": tile.x, "z": tile.z})
	field.sound(OBSTACLE_SOUNDS[values[0]])
	if values[0] >= HEADBUTT:
		_knock()
	host.set_variable(values[1], 0)
	host.later(OBSTACLE_FRAMES, host.set_variable.bind(values[1], 1))
	return true


func _knock() -> void: ## `ov02_0224DB9C`: the camera goes half a square at the tree, twice.
	var step: Vector2i = Gen4Object.STEPS[field.player.body.facing]
	for turn: int in 4:
		host.later(turn * 2, put.bind({"kind": "camera_shift", "by": Vector3i(step.x, 0, step.y) * KNOCK if turn % 2 == 0 else Vector3i.ZERO}))


func cmd_load_door_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.hold_door(field.ground, values[0] * Gen4Matrix.BLOCK + values[2], values[1] * Gen4Matrix.BLOCK + values[3], values[4])
	return false


func cmd_play_door_open_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.turn_door(field.ground, values[0], true)
	return false


func cmd_play_door_close_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.turn_door(field.ground, values[0], false)
	return false


func cmd_wait_for_animation(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return context.wait(field.props.finished.bind(values[0]))


func cmd_unload_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.let_go(values[0])
	return false


func cmd_load_pc_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.hold(field.ground, COMPUTERS[field.family], values[0])
	return false


func cmd_play_pc_boot_up_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.play(values[0], 0)
	return false


func cmd_play_pc_shut_down_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.props.play(values[0], 1)
	return false


func cmd_play_elevator_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if field.props.hold(field.ground, [LIFT[field.family]], TAG_LIFT):
		field.run_task(_ride_lift.bind(values[0], values[1]))
	return true


func _ride_lift(way: int, turns: int) -> void: ## `FieldTask_PlayElevatorAnimation`
	field.sound(&"SEQ_SE_DP_ELEBETA2")
	for turn: int in maxi(turns, 1):
		field.props.play(TAG_LIFT, way)
		while not field.props.finished(TAG_LIFT):
			await field.ticked
	put({"kind": "stop_sound", "id": &"SEQ_SE_DP_ELEBETA2"})
	field.sound(&"SEQ_SE_DP_PINPON")
	field.props.let_go(TAG_LIFT)
	await field.ticked
	while field.sounds(&"effect"):
		await field.ticked


func cmd_play_pokecenter_healing_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _start_healing(values[0], 0, true)


func cmd_play_hall_of_fame_healing_animation(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _start_healing(values[0], 3, false)


func _start_healing(balls: int, machine: int, in_center: bool) -> bool:
	if field.props.hold(field.ground, [HEALERS[field.family][machine]], TAG_BALLS):
		field.run_task(_heal.bind(balls, field.props.place_of(TAG_BALLS), in_center))
	return true


## `FieldTask_PlayHealingAnimation_Pokecenter` and `_HallOfFame`: a ball at a time, then the machine's tune.
func _heal(balls: int, at: Vector3, in_center: bool) -> void:
	var models: Array = HEALERS[field.family]
	if in_center:
		field.props.hold(field.ground, [models[1]], TAG_SCREEN)
	for ball: int in balls:
		if in_center:
			field.sound(&"SEQ_SE_DP_BOWA")
		field.props.add(TAG_BALLS, models[2], at + BALL_AT * Vector3(ball % 2 * 2 - 1, 1, ball / 2 - 1))
		await field.wait(BALL_FRAMES[field.family] + 1)
	field.props.play(TAG_BALLS, 0)
	field.props.play(TAG_SCREEN, 0)
	put({"kind": "fanfare", "id": &"SEQ_ME_ASA" if field.is_heartgold() else &"SEQ_ASA"})
	await field.ticked
	while not field.props.finished(TAG_BALLS) or not field.props.finished(TAG_SCREEN) or (field.is_heartgold() and field.sounds(&"fanfare")):
		await field.ticked
	field.props.let_go(TAG_SCREEN)
	field.props.take_away(TAG_BALLS)


func cmd_play_boat_cutscene(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_sail.bind(values[0], Gen4FieldPlaces.place(values[2], Gen4FieldPlaces.NO_WARP, values[3], values[4], values[1])))
	return true


func _sail(way: int, to: Dictionary) -> void: ## `boat_cutscene.c`: the ship leaves, the crossing, and it moors.
	put({"kind": "scene", "scene": 64, "id": Gen4FieldMusic.NONE})
	if way == BOAT_WAY_SOUTH or way == BOAT_WAY_EAST and field.family == &"diamond":
		field.sound(&"SEQ_SE_DP_SHIP02")
	await field.ask({"kind": "boat", "way": way})
	field.player.body.hidden = false
	await field.change_map(to)
	field.play_music()
	await field.warps.fade(false)


func cmd_get_previous_map_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.places.recall("previous").get("map", 0))
	return false


func cmd_get_current_map_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], field.map)
	return false


func cmd_set_special_location(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.places.remember("special", Gen4FieldPlaces.place(values[0], values[1] if values[1] < 0x8000 else Gen4FieldPlaces.NO_WARP, values[2], values[3], values[4]))
	return false


func cmd_set_exit_location(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.places.remember("exit", Gen4FieldPlaces.place(values[0], Gen4FieldPlaces.NO_WARP, values[1], values[2]))
	return false


func cmd_set_black_out_warp_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.places.set_blackout(values[0])
	return false


func cmd_screen_shake(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_shake_view.bind(values))
	return true


func _shake_view(values: PackedInt32Array) -> void: ## `ov02_02246714`: across, down, how many sways and how long each takes.
	put({"kind": "camera_shake", "across": values[0], "down": values[1], "frames": values[3], "times": values[2]})
	await field.wait(values[2] * values[3])
