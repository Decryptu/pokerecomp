class_name Gen5TransitionGrid
extends Gen5Transition

## The transitions that cut the screen's picture into squares which turn away (`encounter_effect_grid.c`): one after another, column by column, or
## flying off to the right in waves from three places.

const SEEN_FROM: float = 264.0
const HALF_VIEW: float = 20.0
const OWN_PART: String = "void vertex() {\n\tUV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;\n}"
const LARGE: int = 32
const SMALL: int = 16
const TURN_STEPS: float = 16.0
const HALF_TURN: float = 8.0
const SLOW_TURN: float = 0.125
const TURN_AND_A_HALF: int = 24
const SLOW_FRAMES: int = 64
const FIRST_WAVE: Array[int] = [51, 149, 91]
const FAR_RIGHT: float = 256.0

var _cells: Array[Cell] = []
var _across: int
var _wave: Array[int] = []


class Cell:
	extends RefCounted
	var at: Vector3
	var angle: float = 0.0
	var frames: int = 0
	var begun: bool = false
	var done: bool = false


func _show() -> void:
	keep()
	await wait(2)
	var pieces: MultiMesh = _cut(LARGE if kind == Kind.CELLS else SMALL)
	var frame: int = 0
	var left: int = _cells.size()
	while left > 0:
		_begin(frame)
		frame += 1
		left = 0
		for index: int in _cells.size():
			var cell: Cell = _cells[index]
			if cell.begun and not cell.done:
				_move(cell)
				pieces.set_instance_transform(index, Transform3D(Basis(Vector3.UP, cell.angle / TURN_STEPS * TAU), cell.at))
			left += int(not cell.done)
		await ticked
	await end(0)


func _cut(side: int) -> MultiMesh:
	var screen := Vector2(Gen4Surface.SIZE)
	_across = int(screen.x) / side
	var square := QuadMesh.new()
	square.size = Vector2.ONE * side
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.use_custom_data = true
	out.mesh = square
	out.instance_count = _across * int(screen.y) / side
	for index: int in out.instance_count:
		var corner := Vector2(index % _across, index / _across) * side
		var cell := Cell.new()
		cell.at = Vector3(corner.x + (side - screen.x) / 2.0, (screen.y - side) / 2.0 - corner.y, 0.0)
		_cells.append(cell)
		out.set_instance_transform(index, Transform3D(Basis.IDENTITY, cell.at))
		out.set_instance_custom_data(index, Color(corner.x / screen.x, corner.y / screen.y, side / screen.x, side / screen.y))
	var node := MultiMeshInstance3D.new()
	node.multimesh = out
	node.material_override = painted(&"cull_back", OWN_PART)
	over(HALF_VIEW, SEEN_FROM, Color.WHITE if white else Color.BLACK).place(node)
	return out


func _begin(frame: int) -> void:
	match kind:
		Kind.CELLS:
			if frame < _cells.size():
				_cells[frame].begun = true
		Kind.COLUMNS:
			if frame % 2 == 0 and frame / 2 < _across:
				for index: int in range(frame / 2, _cells.size(), _across):
					_cells[index].begun = true
		Kind.SPREAD:
			if frame % 2 == 0:
				_wave = _next_wave() if frame > 0 else FIRST_WAVE.duplicate()
				for index: int in _wave:
					_cells[index].begun = true


func _next_wave() -> Array[int]: ## The neighbours of the last one's that are still in their place.
	var out: Array[int] = []
	for index: int in _wave:
		var near: Array[int] = [index - _across, index + _across]
		if index % _across > 0:
			near.append(index - 1)
		if index % _across < _across - 1:
			near.append(index + 1)
		for other: int in near:
			if other >= 0 and other < _cells.size() and not _cells[other].begun and other not in out:
				out.append(other)
	return out


func _move(cell: Cell) -> void:
	cell.frames += 1
	match kind:
		Kind.CELLS:
			cell.angle = minf(cell.frames, TURN_AND_A_HALF)
			cell.done = cell.frames > TURN_AND_A_HALF
		Kind.COLUMNS:
			cell.angle = minf(cell.frames * SLOW_TURN, HALF_TURN)
			cell.done = cell.frames > SLOW_FRAMES
		Kind.SPREAD:
			cell.done = cell.at.x >= FAR_RIGHT
			cell.angle = minf(cell.frames * SLOW_TURN, HALF_TURN)
			cell.at += Vector3(cell.frames, 0.0, 1.0 - cell.at.z)
