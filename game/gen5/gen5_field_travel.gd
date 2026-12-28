class_name Gen5FieldTravel
extends RefCounted
## Leaving and arriving without walking (`effect_fade.c`): whirls, falls, quicksand, ropes, holes, teleports and flights.

const TURNS: Array[int] = [Gen4Object.Way.SOUTH, Gen4Object.Way.EAST, Gen4Object.Way.NORTH, Gen4Object.Way.WEST]
const RISE: int = 150
const RISE_FRAMES: int = 24
const RISE_TURNS: int = 3
const START: int = 10 ## Units above the ground where one begins to come down.
const FALL: int = 250
const FALL_FRAMES: int = 40
const SINK: int = -30
const SINK_FRAMES: int = 34
const SINK_TURNS: int = 5
const PULLS: Array[int] = [0, 60, 120] ## Frames to the middle from there, from beside it and from further off.
const DUST_EVERY: int = 10
const SPIN_UP: Vector2i = Vector2i(20, 3) ## Frames and turns while one gathers speed.
const SPIN: Vector2i = Vector2i(20, 5)
const SPIN_DOWN: Vector2i = Vector2i(60, 8)
const DIG_TURNS: int = 4
const EARTH := Vector2i(7, 6) ## How often it flies up from who digs, and every how many frames.
const NEARER: float = 100.0 ## Units that the camera comes.
const LEAVE_AFTER: int = 36
const VANISH_AFTER: int = 30
const SOUND_WHIRL: StringName = &"SEQ_SE_FLD_05"
const SOUND_LAND: StringName = &"SEQ_SE_FLD_10"
const SOUND_FALL: StringName = &"SEQ_SE_FLD_16"
const SOUND_THUD: StringName = &"SEQ_SE_FLD_17"
const SOUND_SAND: StringName = &"SEQ_SE_FLD_15"
const SOUND_SINK: StringName = &"SEQ_SE_FLD_147"
const SOUND_DIG: StringName = &"SEQ_SE_FLD_80"
const SOUND_TELEPORT: StringName = &"SEQ_SE_FLD_86"
const FLIGHT_FRAMES: int = 10 ## The camera's, to somebody who flies.

var _field: Gen5Field
var _whirls: bool = false


func _init(field: Gen5Field) -> void:
	_field = field


func spin(who: Gen5Actor, frames: int, turns: int, gathers: int = 0) -> void: ## `FieldActorSpinTask`: [param gathers] is 1 to go faster and faster, -1 slower.
	var after: int = who.facing
	for frame: int in frames + 1:
		var part: float = float(frame) / frames
		part = part * part if gathers > 0 else sqrt(part) if gathers < 0 else part
		who.facing = TURNS[int(part * turns * TURNS.size()) % TURNS.size()] if frame < frames else after
		await _field.passed


func _raise_dust(who: Gen5Actor, effect: String = "dust") -> void:
	_field.put({"kind": "field_effect", "effect": effect, "object": who})


func fall(who: Gen5Actor, frames: int, height: float) -> void: ## `FieldActorFallTask_Create`: from there down to its square.
	_field.sound(SOUND_FALL)
	who.glide = Gen5ActorGlide.lift(who, int(height) * Gen4Object.UNIT, -frames)
	while who.glide != null:
		await _field.passed
	_field.sound(SOUND_THUD)
	_raise_dust(who)


func spin_away(who: Gen5Actor, frames: int, height: float) -> void:
	who.glide = Gen5ActorGlide.lift(who, int(height) * Gen4Object.UNIT, frames)
	await spin(who, frames, RISE_TURNS)


func rise() -> void: ## `EventDig_RunRisingSpin`
	_field.camera.unbind()
	_field.sound(SOUND_WHIRL)
	await spin_away(_field.player.body, RISE_FRAMES, RISE)
	await _field.changes.cover(Gen5FieldChanges.Look.BLACK)
	_field.camera.rebind()


func come_down() -> void: ## `EventPlayerSpinDown_Callback`
	var body: Gen5Actor = _field.player.body
	_field.camera.unbind()
	body.glide = Gen5ActorGlide.lift(body, START * Gen4Object.UNIT, 1)
	await _field.changes.uncover(Gen5FieldChanges.Look.BLACK)
	body.stand_at(body.position - Vector3i(0, START, 0) * Gen4Object.UNIT, true)
	body.glide = Gen5ActorGlide.lift(body, RISE * Gen4Object.UNIT, -RISE_FRAMES)
	await spin(body, RISE_FRAMES, RISE_TURNS)
	_raise_dust(body)
	_field.sound(SOUND_LAND)
	_field.camera.rebind()


func sink(to: Dictionary) -> void: ## Into the quicksand and out of the ceiling below: `EventQuicksandDrawIn_Callback`.
	var body: Gen5Actor = _field.player.body
	_field.camera.unbind()
	_field.sound(SOUND_SAND)
	var middle: Vector3i = Gen5FieldChanges.spot(to.get("middle", body.grid()))
	var away: int = maxi(absi(body.tile.x - middle.x), absi(body.tile.z - middle.z))
	if away > 0:
		_field.slide(body, Vector3(middle), PULLS[mini(away, 2)])
		await _struggle(body)
	_field.sound(SOUND_SINK)
	body.no_shadow = true
	body.glide = Gen5ActorGlide.lift(body, SINK * Gen4Object.UNIT, SINK_FRAMES)
	await spin(body, SINK_FRAMES, SINK_TURNS)
	await _field.changes.cover(Gen5FieldChanges.Look.BLACK)
	_field.put({"kind": "stop_sound", "id": SOUND_SAND})
	body.no_shadow = false
	_field.changes.arrive(to)
	body.face(Gen4Object.Way.SOUTH)
	body.hidden = true
	await _field.changes.uncover(Gen5FieldChanges.Look.BLACK)
	body.hidden = false
	await fall(body, FALL_FRAMES, FALL)
	_field.camera.rebind()


func _struggle(body: Gen5Actor) -> void:
	var frames: int = 0
	while body.glide != null:
		var held: Vector2i = Gen4FieldPlayer.way_held(_field.pad)
		if maxi(held.x, held.y) >= 0:
			body.facing = maxi(held.x, held.y)
		if frames % DUST_EVERY == 0:
			_raise_dust(body)
		frames += 1
		await _field.ticked


func escape(by: StringName) -> void:
	var to: Dictionary = _refuge() if by == &"teleport" else _field.memory.get("way_out", _refuge())
	var body: Gen5Actor = _field.player.body
	var turned: int = _field.changes.new_season(to) if by != &"teleport" else -1
	var look: Gen5FieldChanges.Look = Gen5FieldChanges.Look.BLACK if by == &"teleport" or turned >= 0 else Gen5FieldChanges.Look.WHITE
	_field.crowd.set_paused(true)
	match by:
		&"dig":
			_field.sound(SOUND_DIG)
		&"teleport":
			_field.sound(SOUND_TELEPORT)
	_field.camera.unbind()
	_field.camera.zoom(-NEARER, SPIN_DOWN.x)
	_whirl(body, DIG_TURNS if by == &"dig" else SPIN_UP.y)
	if by == &"dig":
		_dig(body)
	await _field.wait(VANISH_AFTER if by == &"teleport" else LEAVE_AFTER)
	await _field.changes.cover(look)
	while _whirls:
		await _field.ticked
	if by != &"teleport":
		_field.sound(Gen5FieldChanges.SOUND_STAIRS)
	_field.crowd.forget_boulders(_field.family)
	_field.pair.part()
	_field.changes.arrive(to)
	if turned >= 0:
		await _field.changes.uncover(Gen5FieldChanges.Look.SEASON, turned)
	_slow_down(body)
	if turned < 0:
		await _field.changes.uncover(look)
	while _whirls:
		await _field.ticked
	_field.show_name()
	_field.crowd.set_paused(false)


func _refuge() -> Dictionary:
	return Gen5Refuges.way_to(_field.files, _field.story.refuge())


func fly(zone: int) -> void: ## `EventFly_Callback`
	_field.crowd.set_paused(true)
	await _glide(_field.camera.fly_over.bind(FLIGHT_FRAMES))
	await _field.scenes.start(&"fly_off", {})
	await _field.changes.cover(Gen5FieldChanges.Look.BLACK)
	_field.player.change(Gen5FieldPlayer.Form.WALK)
	_field.crowd.forget_boulders(_field.family)
	_field.pair.part()
	_field.changes.arrive(_field.fly_place(zone))
	_field.crowd.set_paused(true)
	_field.player.body.hidden = true
	await _glide(_field.camera.fly_over.bind(1))
	await _field.scenes.start(&"fly_down", {})
	_field.player.body.hidden = false
	_field.show_name(true)
	await _glide(_field.camera.go_back.bind(FLIGHT_FRAMES))
	_field.camera.fly_on()
	_field.crowd.set_paused(false)


func _glide(way: Callable) -> void:
	way.call()
	while _field.camera.moving():
		await _field.passed


func _whirl(body: Gen5Actor, turns: int) -> void:
	_whirls = true
	await spin(body, SPIN_UP.x, turns, 1)
	await spin(body, SPIN.x, SPIN.y)
	_whirls = false


func _dig(body: Gen5Actor) -> void:
	for time: int in EARTH.x:
		_raise_dust(body, "earth")
		await _field.wait(EARTH.y)


func _slow_down(body: Gen5Actor) -> void:
	_field.camera.unbind()
	_field.camera.distance -= NEARER
	_field.camera.zoom(NEARER, SPIN_DOWN.x)
	_whirls = true
	await spin(body, SPIN_DOWN.x, SPIN_DOWN.y, -1)
	_field.camera.rebind()
	_whirls = false
