class_name Gen3Itemfinder
extends RefCounted # itemfinder.c, or item_use.c's in Hoenn: the nearest hidden item, its rings, then FireRed's arrows or the player's turn to it.

const RINGS: int = 4
const FAR_RINGS: int = 2 # FireRed's past [constant NEAR] cells.
const UNDERFOOT_RINGS: int = 3
const NEAR: int = 3
const PACE: Dictionary = {true: 25, false: 32} # The frames from one ring to the next, by whether it is FireRed.
const REACH := Vector2i(7, 5)
const GAME_STAT_ITEMFINDER: int = 39
const TURNS: Array[int] = [2, 4, 1, 3] # `sClockwiseDirections`.
const START := Vector2i(120, 76)
const FLIGHT := Rect2i(105, 61, 28, 28) # Where an arrow lives on.
const FRAME_BYTES: int = 0x80
const STAR: int = 4 # The picture past the four arrows, which grow with each ring.
const HEADINGS: Dictionary = {2: [Vector2i(0, -100), 3], 1: [Vector2i(0, 100), 1], 3: [Vector2i(-100, 0), 0], 4: [Vector2i(100, 0), 2]} # An arrow's 256ths of a pixel a frame and its turn, by direction.
const TURN_ANIMS: Array = [[[0, 0, 0, 1], [Gen3AffineAnim.END, 0]], [[0, 0, 0x40, 1], [Gen3AffineAnim.END, 0]],
	[[0, 0, 0x80, 1], [Gen3AffineAnim.END, 0]], [[0, 0, 0xC0, 1], [Gen3AffineAnim.END, 0]]]

var _actions: Gen3FieldActions
var _field: Gen3FieldScreen
var _host: Gen3ScriptHost
var _events: Gen3EventData
var _delta := Vector2i.ZERO
var _under_foot: Dictionary = {} # FireRed's buried item the player stands on.
var _rings: int = RINGS
var _rung: int = 0
var _clock: int = 0


func _init(actions: Gen3FieldActions) -> void:
	_actions = actions
	_field = actions.field
	_host = actions.host
	_events = actions.events


func start() -> void:
	_events.increment_stat(GAME_STAT_ITEMFINDER)
	var found: Array = nearest()
	if found.is_empty():
		_actions.say("finder_nothing")
		return
	_host.freeze_for_menu()
	_events.controls_locked = true
	_delta = found[0]
	if bool(found[1].get("underfoot", false)):
		_under_foot = found[1]
		_rings = UNDERFOOT_RINGS
	elif _actions.frlg and maxi(absi(_delta.x), absi(_delta.y)) > NEAR:
		_rings = FAR_RINGS
	_field.scene = func(requests: Array) -> bool: return _ring(requests)


func _ring(requests: Array) -> bool:
	if _clock % int(PACE[_actions.frlg]) == 0:
		if _rung == _rings:
			_respond()
			return false
		requests.append({"kind": "sound", "name": "itemfinder"})
		if _actions.frlg:
			_send_arrow()
		_rung += 1
	_clock += 1
	return false


func _respond() -> void:
	if not _actions.frlg:
		_point_at()
		return
	_field.scene = func(_requests: Array) -> bool:
		if _under_foot.is_empty():
			_actions.say("finder_nearby")
		else:
			_actions.say("finder_underfoot", func() -> void: _dig_up())
		return false


func _send_arrow() -> void: # `CreateArrowSprite` and `CreateStarSprite`, in the player's own colours.
	var sprites: Gen3ObjectSprites = _host.objects.sprites
	var slot: int = sprites.effect_slot(false)
	if slot < 0:
		return
	var star: bool = not _under_foot.is_empty()
	var picture: int = STAR if star else _rung
	var heading: Array = HEADINGS[Gen3ObjectEvents.Direction.NORTH if star else _direction(_host.avatar.object().facing)]
	var turn := Gen3AffineAnim.new()
	turn.anims = TURN_ANIMS
	turn.start(0 if star else int(heading[1]))
	sprites.pics.append({"sprite_slot": slot, "position": START, "size": Vector2i(16, 16), "priority": 0, "subpriority": 0, "palette": 0,
		"tiles": _field.data.gen3_assets(&"field").bytes("finder_arrows").slice(picture * FRAME_BYTES, (picture + 1) * FRAME_BYTES),
		"turn": turn, "speed": heading[0], "travel": Vector2i.ZERO, "step": _fly})


static func _fly(arrow: Dictionary) -> bool: # `SpriteCallback_Arrow`: true a frame after it has flown out of its square.
	if not FLIGHT.has_point(arrow["position"]):
		return true
	arrow["travel"] += arrow["speed"]
	arrow["position"] = START + Vector2i(int(arrow["travel"].x) >> 8, int(arrow["travel"].y) >> 8)
	var turn: Gen3AffineAnim = arrow["turn"]
	turn.animate()
	arrow["matrix"] = turn.matrix()
	return false


func _direction(on_top: int) -> int: # The way to the item, or [param on_top] with the player over it.
	if _delta == Vector2i.ZERO:
		return on_top
	if absi(_delta.x) > absi(_delta.y):
		return Gen3ObjectEvents.Direction.WEST if _delta.x < 0 else Gen3ObjectEvents.Direction.EAST
	return Gen3ObjectEvents.Direction.NORTH if _delta.y < 0 else Gen3ObjectEvents.Direction.SOUTH


func _point_at() -> void: # Hoenn's player turns to it, or all the way round on top of it.
	if _delta == Vector2i.ZERO:
		var turn: Array[int] = [maxi(TURNS.find(_host.avatar.object().facing), 0), 0]
		_field.scene = func(_requests: Array) -> bool:
			if not _turned():
				return false
			turn[1] += 1
			if turn[1] > TURNS.size():
				_actions.say("finder_underfoot")
			else:
				_face(TURNS[(turn[0] + turn[1]) % TURNS.size()])
			return false
		return
	_face(_direction(0))
	_field.scene = func(_requests: Array) -> bool:
		if _turned():
			_actions.say("finder_nearby")
		return false


func _dig_up() -> void: # `SetUnderfootHiddenItem`, then its script.
	_events.var_set(Gen3ScriptHost.VAR_0X8004, _host.input.hidden_item_flag(_under_foot))
	_events.var_set(Gen3ScriptHost.VAR_0X8005, int(_under_foot["item"]))
	_events.var_set(Gen3ScriptHost.VAR_0X8006, 1)
	_host.use_script("dig_up_item")


func _face(direction: int) -> void:
	var player: Gen3ObjectEvents.ObjectEvent = _host.avatar.object()
	Gen3ObjectEvents.clear_held_movement(player)
	Gen3ObjectEvents.unfreeze(player)
	_host.objects.set_held_movement(player, _host.avatar.action(&"in_place_fast", direction))


func _turned() -> bool:
	var player: Gen3ObjectEvents.ObjectEvent = _host.avatar.object()
	return not Gen3ObjectEvents.movement_overridden(player) or Gen3ObjectEvents.held_movement_status(player) == 1


func nearest() -> Array: # The cells from the player to it, then its event; empty for none in reach.
	var at: Vector2i = _host.avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	var camera: Gen3FieldCamera = _host.objects.camera
	var best: Array = _nearest_of(camera.group, camera.number, at, [])
	for row: Dictionary in camera.header.get("connections", []):
		var other: Dictionary = _field.data.world_map_header(int(row["group"]), int(row["number"]))
		var offset: int = int(row["offset"])
		var corner: Vector2i
		match int(row["direction"]):
			Gen3MapGrid.Connection.SOUTH: corner = Vector2i(offset, int(camera.header["height"]))
			Gen3MapGrid.Connection.NORTH: corner = Vector2i(offset, -int(other["height"]))
			Gen3MapGrid.Connection.WEST: corner = Vector2i(-int(other["width"]), offset)
			Gen3MapGrid.Connection.EAST: corner = Vector2i(int(camera.header["width"]), offset)
			_: continue
		best = _nearest_of(int(row["group"]), int(row["number"]), at - corner, best)
	return best


func _nearest_of(group: int, number: int, at: Vector2i, best: Array) -> Array: # `SetDistanceOfClosestHiddenItem`.
	for row: Dictionary in _field.data.world_map_events(group, number).get("backgrounds", []):
		if int(row["kind"]) not in Gen3FieldInput.HIDDEN_ITEM_KINDS or _events.flag_get(_host.input.hidden_item_flag(row)):
			continue
		var delta: Vector2i = Vector2i(int(row["x"]), int(row["y"])) - at
		if bool(row.get("underfoot", false)):
			if delta == Vector2i.ZERO:
				return [delta, row]
			continue
		if absi(delta.x) <= REACH.x and absi(delta.y) <= REACH.y and (best.is_empty() or _nearer(delta, best[0])):
			best = [delta, row]
	return best


static func _nearer(delta: Vector2i, than: Vector2i) -> bool:
	var length: int = absi(delta.x) + absi(delta.y)
	var known: int = absi(than.x) + absi(than.y)
	if length != known:
		return length < known
	return absi(delta.y) < absi(than.y) or absi(delta.y) == absi(than.y) and than.y < delta.y
