class_name Gen4FieldPuzzleJohtoViolet
extends Gen4FieldPuzzleJohto
## Violet Gym's lift to Falkner (`violet.c`). It keeps `up`.

const LIFT: int = 111
const PLACE := Vector2(248.0, 328.0)
const AREA := Rect2i(14, 19, 3, 3)
const DOWN: int = 32 ## Units, as is the speed a frame.
const UP: int = 496
const SPEED: int = 16
const EDGES: Array[Vector3i] = [Vector3i.ZERO, Vector3i(9, 9, 9), Vector3i(16, 11, 4), Vector3i(20, 28, 31), NdsEdgeLines.DARK] ## `sEdgeColorTable`


func enter() -> void:
	var height: int = UP if kept.get("up", false) else DOWN
	field.props.add(PROP, LIFT, Vector3(PLACE.x, height, PLACE.y))
	field.ground.set_plate(0, AREA, units(height))
	field.put({"kind": "edges", "colours": EDGES})
	for who: Gen4Object in riders(): ## A saved game put them on the ground, for want of the lift.
		if AREA.has_point(Vector2i(who.tile.x, who.tile.z)):
			who.position.y = units(height)
			field.settle(who)


func work(_which: int = 0) -> void: ## `VioletGymmick_ElevatorAction`
	var up: bool = field.player.body.position.y == units(DOWN)
	kept["up"] = up
	await companion_settles()
	field.sound(&"SEQ_SE_DP_ELEBETA")
	for who: Gen4Object in riders():
		who.flies = true
	var from: int = DOWN if up else UP
	var to: int = UP if up else DOWN
	for travelled: int in range(SPEED, UP - DOWN + SPEED, SPEED):
		await field.ticked
		var height: int = from + (travelled if up else -travelled)
		field.props.move(PROP, Vector3(PLACE.x, height, PLACE.y))
		for who: Gen4Object in riders():
			who.position.y = units(height)
	field.put({"kind": "stop_sound", "id": &"SEQ_SE_DP_ELEBETA"})
	await field.ticked
	field.ground.set_plate(0, AREA, units(to))
	for who: Gen4Object in riders():
		who.flies = false
		field.settle(who)
	field.sound(&"SEQ_SE_DP_KI_GASYAN")
