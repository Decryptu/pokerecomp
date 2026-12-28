class_name Gen5Actors
extends Gen4Objects
## Everybody in the zone, and what scripts make them do.

const FOLLOWER: int = 0xF2 ## Whoever walks behind the player, for a script.
const COMPANION: int = 0xFE ## Who goes along with them.
const BARRIER: int = 185 ## Nobody at all, as wide and deep as the zone's own row says.
const RESTLESS: int = 485 ## The sequels' zone whose boulders whoever leaves it otherwise than on foot finds back in place.
const DEEP_SAND_SINKS: int = -7 * Gen4Object.UNIT
enum Track { STEPS, WHEELS, SNOW, SNOW_WHEELS, DEEP_SAND }
enum Grass { LIGHT, DARK, TALL, TALL_DARK, SNOWY, SNOWY_DARK, OTHER, OTHER_DARK }

var events := Gen5Events.new()
var zone: int = -1
var season: int = 0
var looks: Gen5ActorLooks = null
var fallen: Dictionary = {} ## Boulders lying in holes: `"zone:id"` to a position, saved with the field.
var _moves: Array[Gen4ScriptMovement] = []


func _actions_of(family: StringName) -> Gen4ObjectAction:
	return Gen5ActorAction.new(ground, notes, family)


func _mind_of() -> Gen4ObjectMind:
	return Gen5ActorMind.new(_state.random, actions, ground)


func _first_var_gfx() -> int:
	return 162


func heed(pad: Gen4Pad, sees: Callable) -> void: ## Some people act on the player's buttons, or on seeing the player.
	(_mind as Gen5ActorMind).pad = pad
	(_mind as Gen5ActorMind).sees = sees


func step() -> void: ## Followers copy whatever moves the player, a script too.
	if player != null:
		var uphill: bool = player.action >= Gen5ActorAction.RUN_UPHILL and player.action < Gen5ActorAction.RUN_UPHILL + 4
		player_action = player.action - Gen5ActorAction.RUN_UPHILL + Gen5ActorAction.WALK_UPHILL if uphill else player.action
		player_runs = uphill or player.action >= Gen4ObjectAction.RUN and player.action < Gen4ObjectAction.RUN + 4
	super()


func enter_zone(number: int, there: Gen5Events, walked: bool = false) -> void: ## Lets go of the last zone's people, or of most when [param walked] over its border, and brings in those whose flag is off.
	zone = number
	events = there
	_moves.clear()
	for who: Gen4Object in list.duplicate():
		if who != player and not (walked and who.persistent):
			list.erase(who)
	for row: Dictionary in events.people:
		if find(row.id) == null and not _state.flag(row.flag):
			var who: Gen5Actor = add_row(row)
			if fallen.has(_name_of(who)):
				_lay_down(who, Gen5FieldChanges.spot(fallen[_name_of(who)]))


func to_rows() -> Array:
	var out: Array = []
	for who: Gen5Actor in list:
		if who != player and not who.fleeting:
			out.append(who.to_dict().merged({"height": who.position.y}))
	return out


func come_back(number: int, there: Gen5Events, rows: Array) -> void: ## `ActorSave_Load`: a saved game's people, wherever they were.
	zone = number
	events = there
	for row: Dictionary in rows:
		var who: Gen5Actor = Gen5Actor.from_saved(row)
		who.position.y = int(row.get("height", who.position.y))
		_spread(who)
		who.lie_on((ground as Gen5FieldGround).rails)
		take_in(who)


func _name_of(who: Gen5Actor) -> String:
	return "%d:%d" % [zone, who.id]


func _lay_down(who: Gen5Actor, at: Vector3i) -> void:
	who.stand_at(at, false)
	who.flies = true
	who.solid = false


func at(square: Vector3i, but: Gen4Object = null) -> Gen4Object: ## `CheckActorVolumeOverGPosition`: big ones have more than one.
	for who: Gen5Actor in list:
		if who != but and who.covers(Vector3i(who.tile.x, square.y, who.tile.z), square):
			return who
	return null


func fill_hole(boulder: Gen5Actor) -> void: ## `SaveActorStrengthRockPosition`: where it is now, for good.
	var at: Vector3i = boulder.position
	fallen[_name_of(boulder)] = [at.x, at.y, at.z]
	_lay_down(boulder, at)


func forget_boulders(family: StringName) -> void: ## `ZoneChange_ResetStrengthRocks`
	for key: String in fallen.keys():
		if family == Gen5Layout.SECOND and key.begins_with("%d:" % RESTLESS):
			fallen.erase(key)


static func row_of(id: int, look: int, script: int, at: Vector2i) -> Dictionary: ## Of somebody no zone's file has.
	return {"id": id, "gfx": look, "movement": 0, "trainer": 0, "flag": 0, "script": script, "facing": 0, "data": PackedInt32Array([0, 0, 0]),
		"range_x": 0, "range_z": 0, "rail": false, "x": at.x, "y": 0, "z": at.y}


func add_row(row: Dictionary) -> Gen5Actor: ## Someone as [Gen5Events] describes them.
	var out: Gen5Actor = Gen5Actor.from_row(row, zone)
	out.gfx = graphics(out.gfx)
	adopt(out)
	return out


func adopt(who: Gen4Object) -> void:
	_spread(who)
	(who as Gen5Actor).lie_on((ground as Gen5FieldGround).rails)
	super(who)


func _spread(who: Gen5Actor) -> void: ## `LoadActorParamsByZoneNPC`
	if who.gfx == BARRIER:
		who.size = Vector2i(maxi(1, who.data[0]), maxi(1, who.data[1]))
	elif looks != null:
		who.size = looks.size_of(who.gfx)


func add_from_zone(uid: int) -> Gen5Actor: ## `SpawnZoneNPCByUID`: null when its flag keeps it away.
	var row: Dictionary = events.person(uid)
	if row.is_empty() or _state.flag(row.flag):
		return null
	return add_row(row)


func spawn(x: int, z: int, way: int, uid: int, model: int, move_code: int) -> Gen5Actor: ## `CreateNewActorByParam`
	var out := Gen5Actor.new()
	out.id = uid
	out.map = zone
	out.gfx = graphics(model)
	out.movement = move_code
	out.first_way = way
	out.first = Vector3i(x, 0, z)
	out.put_on_grid(out.first, way)
	out.lost = true
	adopt(out)
	return out


func remove(who: Gen4Object, for_good: bool = false) -> void:
	super(who, for_good)
	for index: int in range(_moves.size() - 1, -1, -1):
		if _moves[index].who == who:
			_moves.remove_at(index)


func leads_out(who: Gen4Object, way: int) -> bool: ## Bumping there finds a way out, no wall.
	return events.leads_out(who.position, way)


func filled(tile: Vector3i) -> bool: ## `IsSavedStrengthRockAtPosition`: a boulder lies in the hole there.
	var boulder: Gen5Actor = at(tile, player)
	return boulder != null and fallen.has(_name_of(boulder))


func follower() -> Gen4Object: ## Whoever walks behind the player.
	for who: Gen4Object in list:
		if who.movement == Gen4ObjectMind.FOLLOW_PLAYER:
			return who
	return null


func run_moves(who: Gen4Object, bytes: PackedByteArray, from: int) -> void: ## A script's list of actions and how often.
	_moves.append(Gen4ScriptMovement.new(who, bytes, from))


func moves_done() -> bool:
	return _moves.is_empty()


func step_moves() -> void: ## Before [method step], as the lists tell their people what to do next.
	for index: int in range(_moves.size() - 1, -1, -1):
		if _moves[index].ended:
			_moves[index].who.release()
			_moves.remove_at(index)
	for one: Gen4ScriptMovement in _moves:
		one.step()


func _step(who: Gen4Object) -> void:
	var glide: Gen5ActorGlide = (who as Gen5Actor).glide
	if glide == null:
		super(who)
		return
	glide.step()
	if glide.raises_dust():
		_effect(who, "dust", {})
	if glide.landed:
		notes.append({"kind": "sound", "id": Gen5ActorGlide.SOUND_LAND})
	if glide.over:
		(who as Gen5Actor).glide = null


func _arrive_on_map(who: Gen4Object) -> void: ## `ActorTerrainEffect_ApplyOnSet`
	who.starts = false
	who.leaps = false
	if who.feel(ground):
		_light(who)
		_sink_in(who)
		_shade(who)
		_rustle(who, true)
		_wade(who)


func _set_off(who: Gen4Object) -> void: ## `ActorTerrainEffect_ApplyJumpStart` for a leap, and `ActorTerrainEffect_ApplyAll`.
	if not who.feel(ground):
		return
	_light(who)
	if who.leaps:
		return
	if who.moving != Gen4Object.Way.NORTH:
		_rustle(who, false)
	_leave_tracks(who)
	if Gen5FieldTiles.kind(who.under_before) == Gen5FieldTiles.LEAVES:
		_effect(who, "leaves", {})
	_wade(who)
	if Gen5FieldTiles.RIPPLES.has(Gen5FieldTiles.kind(who.under_before)):
		_effect(who, "ripple", {"at": who.before})


func _come_down(who: Gen4Object) -> void: ## `ActorTerrainEffect_ApplyMoveEnd` and `ActorTerrainEffect_ApplyJumpEnd`
	if not who.feel(ground):
		return
	_light(who)
	_sink_in(who)
	if who.lands or who.moving == Gen4Object.Way.NORTH:
		_rustle(who, false)
	if Gen5FieldTiles.RIPPLES.has(Gen5FieldTiles.kind(who.under)):
		_effect(who, "ripple", {"at": who.tile})
	_wade(who)
	_shade(who)
	if who.lands and not (who as Gen5Actor).dustless and not Gen5FieldTiles.has(who.under, Gen5FieldTiles.Flag.WATER):
		_effect(who, "dust", {})
	if Gen5FieldTiles.kind(who.under) == Gen5FieldTiles.SPARKS:
		_effect(who, "sparks", {})


static func _sink_in(who: Gen4Object) -> void:
	who.sink = DEEP_SAND_SINKS if not who.dry_feet and Gen5FieldTiles.kind(who.under) == Gen5FieldTiles.DEEP_SAND else 0


static func _light(who: Gen4Object) -> void: ## `ActorTerrainEffect_Shadow`
	(who as Gen5Actor).shaded = Gen5FieldTiles.has(who.under, Gen5FieldTiles.Flag.SHADED)


func _shade(who: Gen4Object) -> void:
	var melted: bool = season != Gen5FieldClock.Season.WINTER or Gen5FieldTiles.kind(who.under) != Gen5FieldTiles.PUDDLE
	who.no_shadow = shadowless or (who as Gen5Actor).shadeless or not melted or not Gen5FieldTiles.has(who.under, Gen5FieldTiles.Flag.SHADOWS)


func _rustle(who: Gen4Object, still: bool) -> void:
	if Gen5FieldTiles.has(who.under, Gen5FieldTiles.Flag.RUSTLES):
		_effect(who, "grass", {"grass": grass_of(who.under), "still": still})


func grass_of(square: int) -> Grass: ## `ActorTerrainEffect_GetGrassKind`
	var snow: int = Grass.SNOWY if season == Gen5FieldClock.Season.WINTER else Grass.LIGHT
	match Gen5FieldTiles.kind(square):
		0x21:
			return Grass.OTHER
		0x22:
			return Grass.OTHER_DARK
		0x05:
			return snow as Grass
		0x07:
			return (snow + 1) as Grass
		0x06:
			return Grass.DARK
		0x08:
			return Grass.TALL
		0x09:
			return Grass.TALL_DARK
	return Grass.LIGHT


func _wade(who: Gen4Object) -> void:
	match Gen5FieldTiles.kind(who.under):
		Gen5FieldTiles.SPLASHES:
			_effect(who, "splash", {})
		Gen5FieldTiles.SWAMP:
			_effect(who, "ripple", {"at": who.tile, "swamp": true})


func _leave_tracks(who: Gen4Object) -> void: ## `ActorTerrainEffect_Footmark`
	if not Gen5FieldTiles.has(who.under_before, Gen5FieldTiles.Flag.TRACKS):
		return
	var wheels: int = int(looks != null and looks.of(who.gfx).feet == 2)
	match Gen5FieldTiles.kind(who.under_before):
		Gen5FieldTiles.PUDDLE when season == Gen5FieldClock.Season.WINTER:
			_effect(who, "tracks", {"track": Track.SNOW + wheels})
		Gen5FieldTiles.MUD when season == Gen5FieldClock.Season.WINTER or season == Gen5FieldClock.Season.SPRING:
			_effect(who, "tracks", {"track": Track.SNOW + wheels})
		Gen5FieldTiles.PUDDLE, Gen5FieldTiles.MUD:
			pass
		Gen5FieldTiles.SNOW, Gen5FieldTiles.DEEP_SNOW:
			_effect(who, "tracks", {"track": Track.SNOW + wheels})
		Gen5FieldTiles.DEEP_SAND:
			_effect(who, "tracks", {"track": Track.DEEP_SAND})
		_:
			_effect(who, "tracks", {"track": Track.STEPS + wheels})


func reflection(who: Gen4Object) -> StringName: ## `ActorTerrainEffect_Reflection`: `&"water"`, `&"mirror"` or nothing.
	if looks == null or not looks.of(who.gfx).mirrored:
		return &""
	var square: int = who.under
	if not Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.MIRRORS):
		square = (who as Gen5Actor).square_ahead(ground, Gen4Object.Way.SOUTH)
	if square == Gen5FieldTiles.NOWHERE or not Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.MIRRORS):
		return &""
	return &"mirror" if Gen5FieldTiles.kind(square) in [Gen5FieldTiles.MIRROR_FLOOR, Gen5FieldTiles.MIRROR_ICE] else &"water"
