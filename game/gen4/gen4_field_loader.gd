class_name Gen4FieldLoader
extends RefCounted
## Puts the player on a map (`field_map_change.c`, `fieldmap.c`): by a warp, across a border, or from a save.

const FOG: Dictionary[StringName, int] = {&"diamond": 0xE, &"platinum": 0xE, &"heartgold": 9} ## `OVERWORLD_WEATHER_*`
const DARK: Dictionary[StringName, int] = {&"diamond": 0x10, &"platinum": 0x10, &"heartgold": 11}
const LIT: Dictionary[StringName, int] = {&"diamond": 0, &"platinum": 0, &"heartgold": 12} ## A dark cave's, once Flash is used.
const BORDER_FADE: int = 60
const NO_WAY: int = -1 ## Came by a warp, facing nowhere.
const HISTORY: int = 6 ## Squares of the great map that a marking map draws.
const SPRING_LAND: int = 176 ## The land of blocks that a gift or the story uncovers.
const SEABREAK_LANDS: Dictionary[Vector2i, int] = {Vector2i(28, 15): 119, Vector2i(27, 16): 120, Vector2i(28, 16): 121, Vector2i(27, 17): 122}

var passing: bool = false ## `FieldSystem_SetTemporaryMapChange`: a look at another map, which changes nothing.
var _field: Gen4Field
var _square := Vector2i.ZERO ## The player's, when last looked at.


func _init(field: Gen4Field) -> void:
	_field = field


func ground_of(matrix: int) -> Gen4FieldGround:
	var layout: Gen4Matrix = Gen4Matrix.parse(_field.files.member(&"map_matrix", matrix))
	if matrix == 0 and not _field.is_heartgold():
		_uncover(layout)
	if matrix == Gen4FieldSafari.MATRIX and _field.is_heartgold():
		Gen4FieldSafari.lay(_field, layout)
	return Gen4FieldGround.new(_field.files, layout, Gen4FieldTiles.new(_field.family, _field.files.member(&"table/tile_flags")))


func _uncover(layout: Gen4Matrix) -> void:
	if Gen4FieldFlags.place_revealed(_field.state, Gen4FieldFlags.SEABREAK_PATH):
		for block: Vector2i in SEABREAK_LANDS:
			layout.lands[layout.cell(block.x, block.y)] = SEABREAK_LANDS[block]
	if not Gen4FieldFlags.place_revealed(_field.state, Gen4FieldFlags.SPRING_PATH):
		for block: Vector2i in [Vector2i(23, 21), Vector2i(24, 21), Vector2i(23, 22), Vector2i(24, 22)]:
			layout.lands[layout.cell(block.x, block.y)] = SPRING_LAND
			layout.altitudes[layout.cell(block.x, block.y)] = 2


func enter(to: Dictionary) -> void: ## `FieldMapChange_SetNewLocation`, and all that follows.
	if not _field.crowd.list.is_empty():
		_field.places.remember("previous", _field.here())
	_take_header(to.map)
	var square := Vector3i(to.x, 0, to.z)
	if to.warp >= 0 and to.warp < _field.events.warps.size():
		var gate: Dictionary = _field.events.warps[to.warp]
		square = Vector3i(gate.x, 0, gate.z)
		if gate.warp == Gen4FieldPlaces.DYNAMIC:
			_field.places.remember("special", _field.places.recall("entrance"))
	_field.features.entrance = Vector2i(square.x, square.z)
	_update(true)
	_lay_ground(square)
	_people(square, to.way)
	_field.follower.refresh()
	_open()


func wake() -> void: ## `FieldTask_LoadSavedGameMap`: everybody where they were.
	var place: Dictionary = _field.state.place
	_take_header(int(place.map))
	var square := Vector3i(int(place.x), int(place.get("y", 0)), int(place.z))
	_field.weather = int(_field.memory.get("weather", _weather()))
	_field.camera = int(_field.memory.get("camera", _field.header.camera))
	_field.player.restore(_field.memory.get("player", {}))
	_field.clock.catch_up()
	if not _field.memory.has("people"): # A cartridge's save or an edited one, whose map is entered afresh.
		var moved: Dictionary = _field.features.record.duplicate(true)
		Gen4FieldFlags.clear_local(_field.state)
		_run_init(Gen4Events.Init.TRANSITION)
		_field.features.put_back(moved)
	_lay_ground(square)
	_field.features.wake()
	_place_player(square, int(place.get("facing", Gen4Object.Way.SOUTH)))
	if _field.features.puzzle != null: # The lift that the player may stand on comes with [method _open]: the land is below it.
		_field.player.body.put(square, _field.player.body.facing)
	if _field.memory.has("people"):
		for row: Dictionary in _field.memory.people:
			_field.crowd.take_back(row)
	else:
		_field.crowd.enter(_field.map, _field.events)
	_field.follower.refresh()
	_open()
	_field.ambience.listen()


func come_back() -> void: ## From a battle or a full screen, which take the map down.
	_run_init(Gen4Events.Init.LOAD)
	_field.features.come_back()
	_field.play_music(true)
	if _field.ambience.heard == &"":
		_field.ambience.listen()
	_run_init(Gen4Events.Init.RESUME)
	_field.follower.refresh()
	_field.put({"kind": "map", "map": _field.map, "matrix": _field.header.matrix, "again": true})


func follow_player() -> void: ## `FieldMap_UpdateLocation`: the player's square changed.
	var tile: Vector3i = _field.player.body.tile
	var square := Vector2i(tile.x, tile.z)
	if square == _square:
		return
	_square = square
	_field.ground.track(square.x, square.y)
	var block := Vector2i(square.x >> 5, square.y >> 5)
	if int(_field.header.matrix) == 0:
		_note(block)
	var there: int = _field.ground.matrix.header(block.x, block.y, _field.map)
	if there != _field.map and not _field.header_of(there).is_empty():
		_cross(there)



func _cross(to: int) -> void: ## `FieldMap_ChangeZone`: another map of the same land.
	var label: int = _field.header.label
	_field.places.remember("previous", _field.here())
	_take_header(to)
	_update(false)
	_field.crowd.enter(to, _field.events)
	_field.follower.refresh()
	_field.encounters.break_chain()
	_field.turn_music(BORDER_FADE)
	_field.put({"kind": "zone", "map": to, "weather": _field.weather})
	if int(_field.header.label) != label:
		_field.show_name()


func change_floor(to: int) -> void: ## `FieldMap_ChangeZoneDistortionWorld`: another land under everybody, who stay as they are.
	_take_header(to)
	_field.music.special = Gen4FieldMusic.NONE
	Gen4FieldFlags.clear_local(_field.state)
	_set_flags(false)
	_field.state.set_flag(Gen4FieldFlags.VS_SEEKER_USED, false)
	_field.state.set_variable(Gen4FieldFlags.VAR_VS_SEEKER_STEPS, 0)
	_field.encounters.attempts = 0
	_field.ground = Gen4FieldPuzzleDistortionGround.under(_field)
	_field.ground.puzzle = _field.features.puzzle
	_field.crowd.move_to_ground(_field.ground, _field.family)
	_field.turn_music(1)
	_field.put({"kind": "zone", "map": to, "weather": _field.weather})


func _take_header(map: int) -> void:
	_field.map = map
	_field.header = _field.header_of(map)
	_field.events = events_of(_field.header)


func events_of(header: Dictionary) -> Gen4Events:
	return Gen4Events.parse(_field.files.member(&"zone_event", header.events), _field.files.member(&"scr_seq", header.init_scripts))


func _update(warped: bool) -> void: ## `FieldMapChange_UpdateGameData`
	var state: Gen4State = _field.state
	_field.music.special = Gen4FieldMusic.NONE
	Gen4FieldFlags.clear_local(state)
	_set_flags(warped)
	state.set_flag(Gen4FieldFlags.VS_SEEKER_USED, false)
	if not _field.is_heartgold():
		state.set_variable(Gen4FieldFlags.VAR_VS_SEEKER_STEPS, 0)
	if warped:
		_field.clock.catch_up()
		_field.features.enter()
	_field.weather = _weather()
	if warped:
		_field.camera = _field.header.camera
		var home: int = _field.places.home_spawn(_field.map)
		if home != 0:
			_field.places.memory["blackout"] = home
	_run_init(Gen4Events.Init.TRANSITION)
	_field.encounters.attempts = 0
	_field.memory["follower_kept_in"] = false


func _weather() -> int:
	return cleared(_field.state, _field.family, _field.clock.weather_of(_field.header.weather))


static func cleared(state: Gen4State, family: StringName, weather: int) -> int: ## What Defog and Flash leave of it.
	if weather == FOG[family] and state.flag(Gen4FieldFlags.DEFOG[family]):
		return 0
	return LIT[family] if weather == DARK[family] and state.flag(Gen4FieldFlags.FLASH[family]) else weather


func _set_flags(warped: bool) -> void: ## `FieldSystem_InitFlagsWarp`, `FieldSystem_InitFlagsOnMapChange`
	var state: Gen4State = _field.state
	if passing and warped:
		return
	state.set_flag(Gen4FieldFlags.STRENGTH, false)
	if not _field.is_heartgold():
		state.set_flag(Gen4FieldFlags.GATE_BIKE, false)
	_field.journal.arrive(warped)
	_field.places.arrive(_field.map)
	_field.memory["flute"] = 0
	if not warped:
		if not state.flag(Gen4FieldFlags.SAFARI):
			_field.roamers.move_on()
		return
	if not _field.is_heartgold():
		state.set_flag(Gen4FieldFlags.CYCLING_ROAD, false)
	_field.roamers.note_map(_field.map)
	if _field.header.matrix == 0 and not _field.is_heartgold():
		_field.places.pass_by(_field.player.body.tile, NO_WAY, true)
	if not Gen4FieldWarps.is_cave(_field.header):
		state.set_flag(Gen4FieldFlags.FLASH[_field.family], false)
		state.set_flag(Gen4FieldFlags.DEFOG[_field.family], false)
	var ride: int = _field.player.ride
	if ride == Gen4FieldPlayer.Ride.SURF or ride == Gen4FieldPlayer.Ride.BIKE and not _field.header.bike:
		_field.player.change(Gen4FieldPlayer.Ride.WALK)


func _lay_ground(square: Vector3i) -> void:
	_field.ground = Gen4FieldPuzzleDistortionGround.under(_field) if _field.features.distorted() else ground_of(_field.header.matrix)
	_field.ground.indoors = Gen4FieldWarps.is_building(_field.header)
	_field.ground.track(square.x, square.z)
	_field.props.forget()
	_field.crowd.list.clear()
	_field.crowd.move_to_ground(_field.ground, _field.family)


func _people(square: Vector3i, way: int) -> void:
	_place_player(square, way)
	_field.crowd.enter(_field.map, _field.events)


func _place_player(square: Vector3i, way: int) -> void:
	var player: Gen4FieldPlayer = _field.player
	player.body.way_locked = false
	player.body.map = _field.map
	player.body.hidden = false
	player.body.put(square, way)
	player.dress()
	player.forget_move()
	player.forget_keys()
	player.skips_tile = true
	player.forced = false
	_field.crowd.list.push_front(player.body)
	_field.settle(player.body)
	_square = Vector2i(square.x, square.z)


func _open() -> void: ## `FieldMap_Init`
	_field.put({"kind": "map", "map": _field.map, "matrix": _field.header.matrix, "weather": _field.weather, "camera": _field.camera})
	_field.features.populate()
	_run_init(Gen4Events.Init.LOAD)
	_field.play_music()
	_run_init(Gen4Events.Init.RESUME)


func _run_init(which: int) -> void: ## `FieldSystem_RunInitScript`
	var script: int = _field.events.init_scripts.get(which, 0)
	if script != 0:
		_field.scripts.run_at_once(script)


func _note(block: Vector2i) -> void:
	var trail: Array = _field.memory.get_or_add("trail", [])
	if trail.is_empty() or int(trail[-1][0]) != block.x or int(trail[-1][1]) != block.y:
		trail.append([block.x, block.y, _field.player.body.facing])
	if trail.size() > HISTORY:
		trail.pop_front()
