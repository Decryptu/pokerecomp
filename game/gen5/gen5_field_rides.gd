class_name Gen5FieldRides
extends RefCounted
## What carries the player along besides their own feet: off the water, down a slippery slope (`player_slope_slip.c`)
## and with a current (`player_water_current.c`).

const TURN_EVERY: int = 2
const SOUND_SLIP: StringName = &"SEQ_SE_FLD_35"
const SOUND_CURRENT: StringName = &"SEQ_SE_FLD_129"
const SOUND_SPLASH: StringName = &"SEQ_SE_FLD_83"
const SOUND_LEAP: StringName = &"SEQ_SE_DANSA"
const FALLS: int = 0x75 ## The leap over the edge of a pool, by way.

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func come_ashore(way: int, far: bool) -> void: ## `CheckSurfExitEvent`'s, over the edge of a pool two squares far.
	var player: Gen5FieldPlayer = _field.player
	player.body.face(way)
	player.special(1 << Gen5FieldPlayer.Look.WALK)
	await _act((Gen4ObjectAction.JUMP_FAR if far else Gen4ObjectAction.JUMP) + way)
	player.dropped = true


func slip() -> void:
	var body: Gen5Actor = _field.player.body
	var frames: int = 0
	var way: int = Gen5FieldTiles.SLIPS.find(Gen5FieldTiles.kind(body.under))
	while way >= 0 and body.collision(_field.ground, _field.crowd.list, way) == 0:
		body.way_locked = true
		body.order(Gen4ObjectAction.WALK + way)
		if frames == 0:
			_field.sound(SOUND_SLIP)
		while not body.finished():
			frames += 1
			if frames % TURN_EVERY == 0:
				body.facing = (body.facing + 1) % 4
			await _field.ticked
		body.release()
		var next: int = Gen5FieldTiles.SLIPS.find(Gen5FieldTiles.kind(body.under))
		way = next if next >= 0 else way
	body.way_locked = false
	if way >= 0:
		body.face(way)
	_field.put({"kind": "stop_sound", "id": SOUND_SLIP})


func drift() -> void:
	var body: Gen5Actor = _field.player.body
	_field.sound(SOUND_CURRENT)
	while true:
		var kind: int = Gen5FieldTiles.kind(body.under)
		var fall: int = Gen5FieldTiles.LEDGES.find(kind)
		var way: int = Gen5FieldTiles.CURRENTS.find(kind)
		if fall < 0 and way < 0:
			break
		if fall >= 0:
			_field.sound(SOUND_LEAP)
			await _act(FALLS + fall)
			_field.put({"kind": "field_effect", "effect": "splash", "object": body})
			_field.sound(SOUND_SPLASH)
		else:
			await _act(Gen4ObjectAction.GEAR_FOUR + way)
	_field.put({"kind": "stop_sound", "id": SOUND_CURRENT})


func _act(action: int) -> void:
	var body: Gen5Actor = _field.player.body
	body.drop_action()
	body.order(action)
	while not body.finished():
		await _field.ticked
	body.release()
