class_name Gen4FieldPuzzlePastoria
extends Gen4FieldPuzzle
## The Pastoria Gym (`gym_features.c`): a button sets the water to the height of its colour, and the water carries whoever
## walks on it.

const BUTTONS: Array[int] = [241, 240, 239] ## Orange, green and blue, as they are saved.
const HEIGHTS: Array[int] = [0, 32, 64] ## Units.
const MIDDLE: int = 1
const WATER_MODEL: int = 242
const WATER: int = 0 ## Tags: of each colour there are several buttons.
const FIRST_BUTTON: int = 10
const PLATE: int = 0
const POOL := Rect2i(1, 2, 25, 38)
const GROUNDS: Dictionary[int, int] = {0x56: 0, 0x57: 32, 0x58: 64} ## `TILE_BEHAVIOR_PASTORIA_GYM_*`: the height that leads onto each.
const FLOW: StringName = &"SEQ_SE_DP_FW056"

var _counts: Array[int] = [0, 0, 0]


func begin(_how: int) -> void:
	kept["pressed"] = MIDDLE


func enter() -> void:
	var pressed: int = int(kept["pressed"])
	field.props.add(WATER, WATER_MODEL, Vector3(256, HEIGHTS[pressed], 256))
	field.ground.set_plate(PLATE, POOL, HEIGHTS[pressed] * Gen4Object.UNIT)
	for colour: int in BUTTONS.size():
		_counts[colour] = field.props.hold_all(field.ground, BUTTONS[colour], FIRST_BUTTON * (colour + 1))
		for tag: int in _tags(colour):
			field.props.leave_at_end(tag, 0, colour != pressed)


func stops(x: int, z: int, height: int) -> int:
	var ground: int = field.ground.behaviour(x, z)
	return SHUT if GROUNDS.has(ground) and height != GROUNDS[ground] * Gen4Object.UNIT else UNSAID


func _tags(colour: int) -> Array:
	return range(FIRST_BUTTON * (colour + 1), FIRST_BUTTON * (colour + 1) + _counts[colour])


func work(_which: int = 0) -> void: ## `PastoriaGym_PressButton`: the one the player stands on.
	var tile: Vector3i = field.player.body.tile
	var button: Dictionary = field.ground.prop(PackedInt32Array(BUTTONS), Rect2i(tile.x, tile.z, 1, 1))
	if button.is_empty():
		return
	var pressed: int = BUTTONS.find(int(button.model))
	kept["pressed"] = pressed
	for colour: int in BUTTONS.size():
		for tag: int in _tags(colour):
			field.props.play(tag, 0, &"", 1, colour != pressed)
	field.sound(FLOW)
	await field.ticked
	while not _are_still():
		await field.ticked
	var at: Vector3 = field.props.place_of(WATER)
	if pressed == MIDDLE and at.y == HEIGHTS[MIDDLE]: # Then the sound is left to its end.
		return
	await field.ticked
	at.y = move_toward(at.y, HEIGHTS[pressed], 1.0)
	field.props.move(WATER, at)
	while at.y != HEIGHTS[pressed]:
		await field.ticked
		at.y = move_toward(at.y, HEIGHTS[pressed], 1.0)
		field.props.move(WATER, at)
	await field.ticked
	field.ground.set_plate(PLATE, POOL, HEIGHTS[pressed] * Gen4Object.UNIT)
	field.put({"kind": "stop_sound", "id": FLOW})
	await field.ticked


func _are_still() -> bool:
	for colour: int in BUTTONS.size():
		for tag: int in _tags(colour):
			if not field.props.finished(tag):
				return false
	return true
