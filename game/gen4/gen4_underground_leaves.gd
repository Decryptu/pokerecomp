class_name Gen4UndergroundLeaves
extends RefCounted
## Leaves or petals all over the screen (`Traps_ProcessLeaves`). A breath drives them outwards from the middle, those
## further away later.

const ARCHIVE: StringName = &"ug_trap"
const FILES: Dictionary[int, Array] = {Gen4UndergroundTraps.Trap.LEAF: [28, 27, 26, 29], Gen4UndergroundTraps.Trap.FLOWER: [2, 1, 0, 3]} ## Tiles, cells, sequences, colours.
const COUNTS: Dictionary[int, int] = {Gen4UndergroundTraps.Trap.LEAF: 16, Gen4UndergroundTraps.Trap.FLOWER: 32}
const HEAVY: Dictionary[int, int] = {Gen4UndergroundTraps.Trap.LEAF: 25, Gen4UndergroundTraps.Trap.FLOWER: 33} ## How much breath moves one by a pixel.
const MIDDLE: Vector2i = Gen4Surface.SIZE / 2
const REMEMBERED: int = 40 ## Frames of breath.
const LATEST: int = 38 ## Frames until one is reached that is as far as this:
const FURTHEST: float = 160.0
const TURN: int = 0x10000
const SWAYS: int = 0x400
const SWAYS_BY := Vector2(4.5, 2.5)

var _leaves: Array[Gen4Sprite] = [] ## Null once it is gone.
var _at: Array[Vector2i] = []
var _angles := PackedInt32Array()
var _late := PackedInt32Array()
var _breaths := PackedInt32Array()
var _now: int = 0
var _heavy: int


func _init(page: Gen4FieldPage, trap: int) -> void:
	var from: Array = FILES[trap]
	page.top.sprite_colours.load(page.files, ARCHIVE, from[3])
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, from[0], from[1], from[2])
	_heavy = HEAVY[trap]
	_breaths.resize(REMEMBERED)
	_late.resize(COUNTS[trap])
	for index: int in COUNTS[trap]:
		_at.append(Vector2i(page.field.below(Gen4Surface.SIZE.x), page.field.below(Gen4Surface.SIZE.y)))
		_angles.append(page.field.below(TURN))
		_leaves.append(page.top.sprite(cells, 0, _at[index], 1, index))


## Where a breath of so many pixels takes one.
static func blown(at: Vector2i, by: int) -> Vector2i:
	var away: Vector2i = at - MIDDLE
	if away.x == 0 or away.y == 0:
		return at + Vector2i(0 if away.x == 0 and away.y != 0 else -by if away.x < 0 else by, 0 if away.y == 0 else -by if away.y < 0 else by)
	return MIDDLE + Vector2i((Vector2(away).normalized() * (Vector2(away).length() + by)).floor())


func step(pad: Gen4Pad) -> bool:
	_breaths[_now] = Gen4UndergroundTrapShow.breath(pad) / _heavy
	if _leaves.all(func(leaf: Gen4Sprite) -> bool: return leaf == null):
		return true
	for index: int in _leaves.size():
		if _leaves[index] == null:
			continue
		var at: Vector2i = _at[index]
		if at.x <= 0 or at.y <= 0 or at.x >= Gen4Surface.SIZE.x or at.y >= Gen4Surface.SIZE.y:
			_leaves[index].free()
			_leaves[index] = null
			continue
		var by: int = _breaths[posmod(_now - _late[index], REMEMBERED)]
		if by == 0:
			_late[index] = int(Vector2(at - MIDDLE).length() / FURTHEST * LATEST)
			_angles[index] = (_angles[index] + SWAYS) % TURN
		else:
			_at[index] = blown(at, by)
		var angle: float = _angles[index] * TAU / TURN
		_leaves[index].position = Vector2(_at[index]) + Vector2(sin(angle) * SWAYS_BY.x, absf(cos(angle)) * SWAYS_BY.y)
	_now = (_now + 1) % REMEMBERED
	return false


func clear() -> void:
	for leaf: Gen4Sprite in _leaves:
		if leaf != null:
			leaf.free()
	_leaves.clear()
