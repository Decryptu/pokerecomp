class_name Gen4Objects
extends RefCounted
## Everybody on the map (`MapObjectManager`): who is there, and their thirtieth of a second.

const GFX_VARS: int = 0x4020
const VAR_GFX_COUNT: int = 16
const UNSEEN: int = 0x2000 ## `OBJ_EVENT_GFX_INVISIBLE`
const FOLLOWS: Array[int] = [Gen4ObjectMind.FOLLOW_PLAYER, Gen4ObjectMind.FOLLOW_SCRIPTED, Gen4ObjectMind.COPY_SCRIPTED, Gen4ObjectMind.FOLLOW_PARTNER] ## Moved after everybody else.
const SINKS: Dictionary[int, int] = { ## `MapObject_SinkIntoTerrain`, in units.
	0xA5: -14, 0xA7: -14, 0xA4: -12, 0xA6: -12, 0xA3: -16, 0xA2: -14, 0xA1: -12,
}

var list: Array[Gen4Object] = []
var player: Gen4Object = null
var watched: Gen4Object = null ## Whom the camera follows instead of the player.
var aside: Vector3i ## How far from that one, or from the player, the camera's target stays.
var player_runs: bool = false
var player_action: int = Gen4ObjectAction.NONE ## The last one the pad gave the player; those of scripts do not count.
var paused: bool = false ## Everybody stands still, the player too.
var shadowless: bool = false: ## Nobody casts a shadow there, as in the Underground.
	set(value):
		shadowless = value
		list.map(_shade)
var ground: Gen4FieldGround
var actions: Gen4ObjectAction
var notes: Array[Dictionary]
var taken: Dictionary = {} ## Squares that mods' solid actors stand on.
var _state: Gen4State
var _mind: Gen4ObjectMind


func _init(state: Gen4State, terrain: Gen4FieldGround, shared_notes: Array[Dictionary], family: StringName) -> void:
	_state = state
	notes = shared_notes
	move_to_ground(terrain, family)


func move_to_ground(terrain: Gen4FieldGround, family: StringName) -> void: ## Another matrix, for whoever is left.
	ground = terrain
	actions = _actions_of(family)
	_mind = _mind_of()


func _mind_of() -> Gen4ObjectMind:
	return Gen4ObjectMind.new(_state.random, actions, ground)


func _actions_of(family: StringName) -> Gen4ObjectAction:
	return Gen4ObjectAction.new(ground, notes, family)


func find(id: int) -> Gen4Object: ## `MapObjMan_LocalMapObjByIndex`; stand-ins for a neighbour's people do not count.
	for who: Gen4Object in list:
		if who.id == id and who.script_id != Gen4Object.ELSEWHERE:
			return who
	return null


func at(square: Vector3i, but: Gen4Object = null) -> Gen4Object: ## `sub_0206326C`: whoever has that square, at any height.
	for who: Gen4Object in list:
		if who != but and who.tile.x == square.x and who.tile.z == square.z:
			return who
	return null


func partner_of(who: Gen4Object) -> Gen4Object: ## The other half of a pair of trainers.
	if who.trainer == 0 or who.trainer > 8:
		return null
	var number: int = Gen4FieldSight.trainer_of(who.script_id)
	for other: Gen4Object in list:
		if other != who and other.map == who.map and Gen4FieldSight.trainer_of(other.script_id) == number:
			return other
	return null


func graphics(gfx: int) -> int: ## `MapObject_GetFieldSystemGraphicsID`
	var number: int = gfx - _first_var_gfx()
	return _state.variable(GFX_VARS + number) if number >= 0 and number < VAR_GFX_COUNT else gfx


func _first_var_gfx() -> int: ## `OBJ_EVENT_GFX_VAR_0`: sixteen sprites that variables choose.
	return 101


## Brings in a header's people and lets go of another's (`sub_0206184C`, `sub_020620C4`).
func enter(header: int, events: Gen4Events) -> void:
	for who: Gen4Object in list.duplicate():
		if who.map != header and not who.persistent and who != player and not _wanted(who, header, events):
			list.erase(who)
	for row: Dictionary in events.objects:
		if int(row.script) == Gen4Object.ELSEWHERE or not _state.flag(row.flag):
			add(row, header)


static func _wanted(who: Gen4Object, header: int, events: Gen4Events) -> bool:
	for row: Dictionary in events.objects:
		if int(row.id) != who.id:
			continue
		if int(row.script) == Gen4Object.ELSEWHERE:
			if _home(who) == int(row.flag):
				return true
		elif who.script_id == Gen4Object.ELSEWHERE and _home(who) == header:
			return true
	return false


static func _home(who: Gen4Object) -> int: ## The header a person belongs to, also when a neighbour holds its stand-in.
	return who.flag if who.script_id == Gen4Object.ELSEWHERE else who.map


func add(row: Dictionary, header: int) -> Gen4Object: ## `MapObjectMan_AddMapObjectFromHeader`
	var home: int = int(row.flag) if int(row.script) == Gen4Object.ELSEWHERE else header
	for who: Gen4Object in list:
		if who.id == int(row.id) and who != player and _home(who) == home and (who.map != header or who.script_id == Gen4Object.ELSEWHERE):
			who.map = header
			who.script_id = row.script
			who.flag = row.flag
			return who
	var out: Gen4Object = Gen4Object.from_event(row, header)
	out.gfx = graphics(out.gfx)
	adopt(out)
	return out


func add_marker(x: int, z: int, header: int) -> Gen4Object: ## An unseen body the camera follows while it is there.
	var body: Gen4Object = add_unseen(Gen4Object.CAMERA, x, z, header)
	_watch(body)
	body.hidden = true
	body.solid = false
	return body


func watched_place() -> Vector3i:
	return (watched if watched != null else player).position + aside


func rest_camera() -> void: ## `Camera_ReleaseTarget`: it stays where it is, whoever goes on, until another map.
	var spot := Gen4Object.new()
	spot.position = watched_place()
	aside = Vector3i.ZERO
	watched = spot


func _watch(who: Gen4Object) -> void: ## `Camera_TrackTarget`: from now on another one's steps count, and nothing jumps to where it stands.
	var was: Vector3i = watched_place()
	watched = who
	aside += was - watched_place()


func add_unseen(id: int, x: int, z: int, header: int) -> Gen4Object: ## `MapObjectMan_AddMapObject` with `OBJ_EVENT_GFX_INVISIBLE`: in the way for whatever is drawn there.
	var body := Gen4Object.new()
	body.id = id
	body.gfx = UNSEEN
	body.map = header
	body.put(Vector3i(x, player.tile.y, z), Gen4Object.Way.NORTH)
	body.position.y = player.position.y
	body.no_shadow = true
	adopt(body)
	body.find_ground(ground)
	return body


func drop_marker() -> void:
	_watch(null)
	var body: Gen4Object = find(Gen4Object.CAMERA)
	if body != null:
		remove(body)


func adopt(who: Gen4Object) -> void:
	list.append(who)
	_mind.begin(who)


func take_back(row: Dictionary) -> void: ## `MapObject_LoadSave`: who comes out of a save goes on with its movement type and does not begin it again.
	var who: Gen4Object = Gen4Object.from_dict(row)
	if not row.has("mind"):
		adopt(who)
		return
	take_in(who)


func take_in(who: Gen4Object) -> void:
	list.append(who)
	if who.disguise >= 0:
		Gen4ObjectMind.cover(who)


func set_movement(who: Gen4Object, type: int) -> void: ## `MapObject_SetMovementType`, which starts it afresh.
	who.movement = type
	who.drop_action()
	_mind.begin(who)
	if Gen4ObjectMind.is_scripted(type) and player != null:
		Gen4ObjectMind.watch_player(who, player)


func remove(who: Gen4Object, for_good: bool = false) -> void: ## `MapObject_SetFlagAndDeleteObject` when it is.
	if for_good:
		_state.set_flag(who.flag)
	list.erase(who)


func set_paused(on: bool) -> void: ## `MapObjectMan_PauseAllMovement`
	for who: Gen4Object in list:
		who.paused = on


func step() -> void:
	if paused:
		return
	if player != null:
		_step(player)
	var followers: Array[Gen4Object] = []
	for who: Gen4Object in list:
		if who.movement in FOLLOWS:
			followers.append(who)
		elif who != player:
			_step(who)
	for who: Gen4Object in followers:
		_step(who)


func _step(who: Gen4Object) -> void: ## `MapObject_Move`
	who.frame += 0 if who.frozen else 1
	if who.no_ground:
		who.find_ground(ground)
	if who.lost and who.feel(ground):
		who.starts = true
	if who.starts:
		_arrive_on_map(who)
	if who.held:
		actions.run(who)
	elif not who.paused and _can_move(who):
		_mind.think(who, self)
	if who.starts:
		_set_off(who)
	if who.lands or who.ends:
		_come_down(who)
	who.starts = false
	who.leaps = false
	who.ends = false
	who.lands = false


static func _can_move(who: Gen4Object) -> bool: ## `sub_02063478`, HeartGold's `sub_0205FD98`, which knows its own follower too.
	if who.walking or not who.lost and not who.no_ground:
		return true
	return who.movement == Gen4ObjectMind.FOLLOW_PARTNER or who.id == Gen4Object.MATE and who.movement == Gen4ObjectMind.FOLLOW_PLAYER


func _arrive_on_map(who: Gen4Object) -> void: ## `sub_020635AC`
	who.starts = false
	who.leaps = false
	if not who.feel(ground):
		return
	_watch_bridge(who)
	_sink(who)
	_shade(who)
	if Gen4FieldTiles.grass(who.under):
		_effect(who, "grass", {"tall": who.under == Gen4FieldTiles.VERY_TALL_GRASS, "still": true})


func _set_off(who: Gen4Object) -> void: ## `sub_0206363C`, and `sub_020636F0` for a jump.
	if not who.feel(ground):
		return
	_watch_bridge(who)
	if who.leaps:
		return
	if Gen4FieldTiles.grass(who.under) or Gen4FieldTiles.grassy_mud(who.under):
		_effect(who, "grass", {"tall": who.under == Gen4FieldTiles.VERY_TALL_GRASS, "still": false})
	_leave_tracks(who)
	if who.under == Gen4FieldTiles.SHALLOW_WATER:
		_effect(who, "wade", {})
	_ripple(who, who.under_before, who.before)


func _ripple(who: Gen4Object, tile: int, at: Vector3i) -> void: ## `sub_02063C60` and `sub_02063CC8` for a square left, `sub_02063C94` and `sub_02063CFC` for one reached.
	if Gen4FieldTiles.puddle(tile) or Gen4FieldTiles.mud(tile):
		_effect(who, "splash", {"mud": Gen4FieldTiles.mud(tile), "at": at})


func _leave_tracks(who: Gen4Object) -> void: ## `sub_02063994`: in the square just left.
	var left: int = who.under_before
	if left == Gen4FieldTiles.SNOW_SHADED:
		_effect(who, "tracks", {"ground": "shaded_snow"})
	elif who.on_sand(left):
		_effect(who, "tracks", {"ground": "sand"})
	elif left >= Gen4FieldTiles.SNOW_DEEP and left <= Gen4FieldTiles.SNOW_DEEPEST:
		_effect(who, "tracks", {"ground": "deep_snow"})
	elif who.on_snow(left):
		_effect(who, "tracks", {"ground": "snow"})


func _come_down(who: Gen4Object) -> void: ## `sub_0206375C`, and `sub_020637D4` for a jump.
	if not who.feel(ground):
		return
	_sink(who)
	_shade(who)
	_ripple(who, who.under, who.tile)
	if not who.lands:
		return
	if Gen4FieldTiles.grass(who.under):
		_effect(who, "grass", {"tall": who.under == Gen4FieldTiles.VERY_TALL_GRASS, "still": false})
	var soft: bool = who.on_water(ground, who.under) or who.on_snow(who.under) or Gen4FieldTiles.mud(who.under) or Gen4FieldTiles.grassy_mud(who.under)
	if not soft and who.under != Gen4FieldTiles.SHALLOW_WATER and who.under != Gen4FieldTiles.ICE:
		_effect(who, "dust", {})


static func _watch_bridge(who: Gen4Object) -> void: ## `MapObject_DetermineElevatedBridgeStatus`
	if who.under == Gen4FieldTiles.BRIDGE_START:
		who.on_bridge = true
	elif not Gen4FieldTiles.bridge(who.under):
		who.on_bridge = false


static func _sink(who: Gen4Object) -> void:
	who.sink = 0 if who.dry_feet else int(SINKS.get(who.under, 0)) * Gen4Object.UNIT


func _shade(who: Gen4Object) -> void: ## `sub_02063B20`
	if who.disguise >= 0:
		return
	var tile: int = who.under
	who.no_shadow = (shadowless or Gen4FieldTiles.grass(tile) or who.on_water(ground, tile) or Gen4FieldTiles.puddle(tile) or tile == Gen4FieldTiles.SHALLOW_WATER
		or who.on_snow(tile) or Gen4FieldTiles.mud(tile) or Gen4FieldTiles.grassy_mud(tile) or ground.tiles.reflective(tile))


## Whether the picture is mirrored below its feet, and in what: "puddle", "water", "mirror" or nothing.
func reflection(who: Gen4Object) -> StringName: ## `sub_02063D30`
	var tile: int = who.under
	if not ground.tiles.mirrors(tile):
		tile = ground.behaviour(who.tile.x, who.tile.z + 1)
	if not ground.tiles.mirrors(tile):
		return &""
	if ground.tiles.reflective(tile):
		return &"mirror"
	return &"puddle" if Gen4FieldTiles.puddle(tile) else &"water"


func _effect(who: Gen4Object, effect: String, more: Dictionary) -> void:
	var row: Dictionary = {"kind": "field_effect", "effect": effect, "object": who, "x": who.tile.x, "z": who.tile.z, "from_x": who.before.x, "from_z": who.before.z}
	row.merge(more)
	notes.append(row)
