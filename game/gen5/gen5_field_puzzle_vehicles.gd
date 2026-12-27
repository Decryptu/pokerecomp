class_name Gen5FieldPuzzleVehicles
extends Gen5FieldPuzzle
## Route 4's road: every so often a lorry goes by, to the east on one lane and to the west on the other.

const ARCHIVE: StringName = &"gimmick_passing_vehicles"
const KINDS: int = 3
const PARTS: int = 2
const ROAD := Vector2(6000, 7264)
const HEIGHT: float = 80.0
const LANES: Array[float] = [8448.0, 8368.0]
const LENGTH: float = 96.0
const SPEED: float = 16.0
const RESTS: Array[int] = [30, 0] ## Frames by lane, and up to so many more.
const REST: int = 30
const NEAR := Vector2(8224, 8512) ## Where one hears them,
const REACH: float = 64.0 ## as they pass.
const PASSES: Array[StringName] = [&"SEQ_SE_FLD_140", &"SEQ_SE_FLD_141"]

var _ways: Array[Dictionary] = []


func enter() -> void:
	for lane: int in LANES.size():
		_ways.append({"kind": 0, "gone": 0, "rest": 0, "heard": false})
		for part: int in KINDS * PARTS:
			var thing: Gen5Thing = build(ARCHIVE, part)
			thing.turn = Basis(Vector3.UP, PI / 2 if lane == 0 else -PI / 2)
			thing.at = Vector3(_along(lane, part % PARTS, 0), HEIGHT, LANES[lane])


func step() -> void:
	super()
	for lane: int in _ways.size():
		var way: Dictionary = _ways[lane]
		if way.rest > 0:
			way.rest -= 1
		else:
			_drive(lane, way)


func _along(lane: int, part: int, gone: int) -> float:
	var out: float = gone * SPEED - part * LENGTH
	return ROAD.x + out if lane == 0 else ROAD.y - out


func _drive(lane: int, way: Dictionary) -> void:
	way.gone += 1
	var first: int = lane * KINDS * PARTS + int(way.kind) * PARTS
	var front: float = _along(lane, 0, way.gone)
	things[first].at.x = front
	if way.gone * SPEED >= ROAD.y - ROAD.x:
		way.merge({"kind": field.below(KINDS), "gone": 0, "rest": RESTS[lane] + field.below(REST), "heard": false}, true)
	else:
		_hear(lane, way, front)
	things[first + 1].at.x = _along(lane, 1, way.gone)


func _hear(lane: int, way: Dictionary, front: float) -> void:
	var here: Vector3 = where(body())
	var past: float = here.x - front if lane == 0 or field.family == Gen5Layout.SECOND else front - here.x
	if not way.heard and here.z >= NEAR.x and here.z <= NEAR.y and past >= 0.0 and past <= REACH:
		way.heard = true
		hum(PASSES[lane])
