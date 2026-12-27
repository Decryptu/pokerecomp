class_name Gen5FieldPuzzleUpdraft
extends Gen5FieldPuzzle
## The gorge of Black and White's Route 10: the wind that rises there bears whoever walks over it (`field_gimmick_bridge.c`).

const AIR: int = 0x33
const HEIGHTS: Array[int] = [8, 8, 12, 14]
const TURN: int = 8 ## Degrees a frame.

var _angle: int = 0
var _height: int = 0


func step() -> void:
	super()
	var who: Gen5Actor = body()
	if Gen5FieldTiles.kind(who.under) != AIR:
		_angle = 0
		who.nudge.y = 0
		return
	if _angle == 0:
		_height = HEIGHTS[field.below(HEIGHTS.size())]
	who.nudge.y = int(_height * sin(deg_to_rad(_angle)) * Gen4Object.UNIT)
	_angle = (_angle + TURN) % 360


func leave() -> void:
	body().nudge.y = 0
	super()
