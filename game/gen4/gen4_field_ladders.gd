class_name Gen4FieldLadders
extends RefCounted
## The ladders of Johto and Kanto (`sub_020562B0` and the ones after it): the player climbs out of one map and into the
## next, which [Gen4FieldWarps] changes in between.

const CLIMB: int = 16 ## Frames.
const PACE: int = 2 * Gen4Object.UNIT ## A frame.
const OVER := Vector3i(0, Gen4Object.UNIT / 2, -3 * Gen4Object.UNIT / 2) ## The same for a ladder climbed from behind.

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func leave(up: bool) -> void:
	var body: Gen4Object = _field.player.body
	if not up:
		await _act(Gen4ObjectAction.FACE + Gen4Object.Way.NORTH)
	_hold()
	await _field.ticked
	var by := Vector3i(0, PACE if up else -PACE, 0)
	await _climb(OVER if up and body.facing == Gen4Object.Way.SOUTH else by)


func hang(up: bool) -> void: ## `sub_02056BC8`, `sub_02056C64`: on the new map, as far from its ladder's end as the player will climb.
	var body: Gen4Object = _field.player.body
	_field.put({"kind": "camera_late", "on": false})
	body.flies = false
	_field.settle(body)
	body.position.y += (-PACE if up else PACE) * CLIMB
	_hold()


func arrive(up: bool) -> void:
	await _climb(Vector3i(0, PACE if up else -PACE, 0))
	_let_go()
	await _field.ticked
	await _act(Gen4ObjectAction.WALK + (Gen4Object.Way.NORTH if up else Gen4Object.Way.SOUTH))
	await _field.wait_fade()
	_end()


func come_down() -> void: ## `sub_0206A694`: while the picture of the place still goes, and no step is taken.
	await _climb(Vector3i(0, -PACE, 0))
	_let_go()
	await _field.ticked
	await _act(Gen4ObjectAction.FACE + Gen4Object.Way.SOUTH)
	_end()


func _hold() -> void:
	var body: Gen4Object = _field.player.body
	body.release()
	body.flies = true
	_field.player.put_on(Gen4FieldPlayer.Dress.LADDER)


func _climb(by: Vector3i) -> void:
	for frame: int in CLIMB:
		_field.player.body.position += by
		await _field.ticked


func _let_go() -> void:
	_field.player.body.flies = false
	_field.settle(_field.player.body)
	_field.player.change(Gen4FieldPlayer.Ride.WALK)


func _end() -> void:
	_field.follower.call_back(true)
	_field.put({"kind": "camera_late", "on": true})


func _act(action: int) -> void:
	var body: Gen4Object = _field.player.body
	body.order(action)
	await _field.ticked
	while not body.finished():
		await _field.ticked
	body.release()
