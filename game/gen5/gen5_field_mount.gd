class_name Gen5FieldMount
extends RefCounted
## The Pokémon that carries the player over water: how they get on its back and off it, and how it climbs a waterfall or
## goes down one (`player_grid_event.c`). The map view draws it from what is told here.

enum Rides { NOBODY, WAITS, CARRIES, CLIMBS } ## It waits at [member at] before the leap onto it, and after the one off it.
enum Splash { NONE = -1, LANDS, FOOT, FALL, FOOT_ACROSS }

const WAIT: int = 16
const NEAR: int = 16 ## Frames to the foot of a fall, and from its top.
const CLIMB: int = 6 * Gen4Object.UNIT
const SLOWS: int = 0x8000 / 11
const EDGE: int = 4 * Gen4Object.UNIT
const LANDING: int = 16
const FURTHER: float = 32.0 ## The camera's distance meanwhile.
const SOUND_UP: StringName = &"SEQ_SE_FLD_81"
const SOUND_DOWN: StringName = &"SEQ_SE_FLD_82"
const SOUND_SPLASH: StringName = &"SEQ_SE_FLD_83"

var at := Vector3i.ZERO ## In 20.12.
var way: int = 0
var calm: bool = false ## It leaves no wake.
var splash: Splash = Splash.NONE
var shake: int = 0 ## Units up or down.
var _rides: Rides = Rides.NOBODY
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func rides() -> Rides:
	return _rides if _rides != Rides.NOBODY else Rides.CARRIES if _field.player.in_water() else Rides.NOBODY


func is_calm() -> bool: ## No wake is drawn behind it.
	return calm or _field.player.form() == Gen5FieldPlayer.Form.DIVE


func get_on() -> void:
	var body: Gen5Actor = _field.player.body
	var far: bool = Gen5FieldTiles.SURF_EDGES.has(Gen5FieldTiles.kind(_field.player.square_ahead(body.facing)))
	at = _beyond(2 if far else 1)
	way = body.facing
	_rides = Rides.WAITS
	await _field.go_on(WAIT)
	await act((Gen4ObjectAction.JUMP_FAR if far else Gen4ObjectAction.JUMP) + body.facing)
	_field.player.change(Gen5FieldPlayer.Form.SURF)
	_field.player.dropped = true
	_rides = Rides.NOBODY


func come_ashore(to: int, far: bool) -> void: ## `CheckSurfExitEvent`'s, over the edge of a pool two squares far.
	var player: Gen5FieldPlayer = _field.player
	player.body.face(to)
	at = player.body.position
	way = to
	_rides = Rides.WAITS
	player.special(1 << Gen5FieldPlayer.Look.WALK)
	await act((Gen4ObjectAction.JUMP_FAR if far else Gen4ObjectAction.JUMP) + to)
	player.dropped = true
	_rides = Rides.NOBODY


func take_fall() -> void: ## Two squares on, up or down.
	var body: Gen5Actor = _field.player.body
	var to: Vector3i = _beyond(2)
	var up: bool = to.y > body.position.y
	var ahead := Vector3i(Gen4Object.STEPS[body.facing].x, 0, Gen4Object.STEPS[body.facing].y)
	_rides = Rides.CLIMBS
	calm = not up
	splash = Splash.FOOT_ACROSS if ahead.x != 0 else Splash.FOOT
	body.flies = true
	_field.camera.zoom(FURTHER, NEAR)
	_field.sound(SOUND_UP if up else SOUND_DOWN)
	await _shift(ahead * (Gen4FieldGround.TILE / 2 if up else Gen4FieldGround.TILE + EDGE), 0)
	splash = Splash.FALL
	while body.position.y != to.y:
		body.position.y = mini(body.position.y + CLIMB, to.y) if up else maxi(body.position.y - CLIMB, to.y)
		await _field.ticked
	_field.camera.zoom(-FURTHER, NEAR)
	if up:
		splash = Splash.NONE
		await _shift(Vector3i(to.x - body.position.x, 0, to.z - body.position.z), CLIMB)
	else:
		_land()
		await _shift(Vector3i(to.x - body.position.x, 0, to.z - body.position.z), 0)
	body.flies = false
	body.stand_at(to, true)
	_field.sound(SOUND_SPLASH)
	if up:
		_land()
		await _field.go_on(LANDING)
	splash = Splash.NONE
	calm = false
	_field.player.dropped = true


func act(action: int) -> void:
	var body: Gen5Actor = _field.player.body
	body.drop_action()
	body.order(action)
	while not body.finished():
		await _field.ticked
	body.release()


func _land() -> void:
	_rides = Rides.NOBODY
	splash = Splash.LANDS


func _shift(by: Vector3i, rise: int) -> void:
	var body: Gen5Actor = _field.player.body
	var from: Vector3i = body.position
	for frame: int in NEAR:
		from.y += rise - SLOWS * frame if rise > 0 else 0
		body.position = Vector3i(from.x + by.x * (frame + 1) / NEAR, from.y, from.z + by.z * (frame + 1) / NEAR)
		shake = (-1 if frame % 2 == 0 else 1) if splash in [Splash.FOOT, Splash.FOOT_ACROSS] else 0
		await _field.ticked
	shake = 0


func _beyond(squares: int) -> Vector3i:
	var body: Gen5Actor = _field.player.body
	var step: Vector2i = Gen4Object.STEPS[body.facing] * Gen4FieldGround.TILE * squares
	var out: Vector3i = body.position + Vector3i(step.x, 0, step.y)
	var height: int = _field.ground.height(out.y, out.x, out.z)
	out.y = out.y if height == Gen4FieldGround.NO_HEIGHT else height
	return out
