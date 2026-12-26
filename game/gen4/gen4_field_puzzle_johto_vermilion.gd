class_name Gen4FieldPuzzleJohtoVermilion
extends Gen4FieldPuzzleJohto
## Vermilion Gym's bins (`vermilion.c`): `switches` holds the two that hide one, `open` whether each gate is.

enum Found { NOTHING, FIRST, SECOND, WRONG, ALL_OPEN }

const BINS := Vector2i(5, 3)
const BADGE: int = 10 ## `BADGE_THUNDER`
const GATES: Array[int] = [199, 200]
const POSTS: Array[Array] = [[3, 4, 5], [0, 1, 2]] ## The people nobody sees who stand in each gate.
const OPENS: Array[int] = [Gen4Object.Way.WEST, Gen4Object.Way.WEST, Gen4Object.Way.EAST]
const SQUARES: int = 2


func begin(_how: int) -> void: ## `InitVermilionGym`
	var beaten: bool = field.state.badges >> BADGE & 1 != 0
	kept["switches"] = [0, 0]
	kept["open"] = [beaten, beaten]
	if not beaten:
		hide_switches()


func enter() -> void:
	for gate: int in GATES.size():
		field.props.hold(field.ground, [GATES[gate]], PROP + gate)
		if kept.open[gate]:
			field.props.still(PROP + gate)


func hide_switches() -> void: ## `PlaceVermilionGymSwitches`: the second lies beside the first.
	var first: int = field.below(BINS.x * BINS.y)
	var beside: Array[int] = []
	for step: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]: ## In the order of `sTrashCans`.
		var bin: Vector2i = Vector2i(first % BINS.x, first / BINS.x) + step
		if Rect2i(Vector2i.ZERO, BINS).has_point(bin):
			beside.append(bin.y * BINS.x + bin.x)
	kept["switches"] = [first, beside[field.below(beside.size())]]


func search(bin: int) -> int: ## `VermilionGymmick_SwitchCheck`
	if kept.open[0] and kept.open[1]:
		return Found.ALL_OPEN
	if kept.open[0]:
		return Found.SECOND if bin == int(kept.switches[1]) else Found.WRONG
	return Found.FIRST if bin == int(kept.switches[0]) else Found.NOTHING


func set_gate(gate: int, open: bool) -> void: ## `VermilionGymmick_GateAction`
	kept.open[gate] = open
	await field.ticked
	var posts: Array = POSTS[gate].map(field.crowd.find)
	for square: int in SQUARES:
		for index: int in posts.size():
			(posts[index] as Gen4Object).order(Gen4ObjectAction.WALK_FASTER + (OPENS[index] if open else Gen4Object.opposite(OPENS[index])))
		await field.ticked
		while posts.any(func(post: Gen4Object) -> bool: return not post.finished()):
			await field.ticked
	if open:
		field.props.still(PROP + gate)
	else:
		field.props.rest(PROP + gate)
	field.sound(&"SEQ_SE_DP_UG_020")
