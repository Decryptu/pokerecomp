class_name Gen5TransitionRipple
extends Gen5Transition

## The transitions in which drops fall on the middle of the screen, whose picture moves like water (`encounter_effect_ripple.c`).

const SEEN_FROM: float = 33.0
const HALF_VIEW: float = 20.0
const GREY := Color(16.0 / 31.0, 16.0 / 31.0, 16.0 / 31.0)
const SIZE := Vector2i(33, 25)
const TALL: float = 64.0
const DROPS: int = 7
const LAST_FRAMES: int = 6
const EVERY: Dictionary[Kind, int] = {Kind.RIPPLE: 8, Kind.DARK_RIPPLE: 2}
const HEIGHTS: Dictionary[Kind, int] = {Kind.RIPPLE: 1024, Kind.DARK_RIPPLE: 1365}
const CALM: Dictionary[Kind, int] = {Kind.RIPPLE: 0, Kind.DARK_RIPPLE: 45} ## Frames after the last drop.
const FADES_AFTER: Dictionary[Kind, int] = {Kind.RIPPLE: 50, Kind.DARK_RIPPLE: 55}
const RISE: String = """
uniform highp sampler2D water : filter_nearest, repeat_disable;

void vertex() {
	VERTEX.z = texelFetch(water, ivec2(UV * vec2(32.0, 24.0) + 0.5), 0).r;
}
"""

var _heights := PackedInt32Array() ## In 4096ths, as the speeds.
var _speeds := PackedInt32Array()
var _drops: int = DROPS
var _wait: int = 0


func _show() -> void:
	keep()
	await wait(2)
	_heights.resize(SIZE.x * SIZE.y)
	_speeds.resize(SIZE.x * SIZE.y)
	var water := ImageTexture.create_from_image(_picture())
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2(SIZE - Vector2i.ONE)
	sheet.subdivide_width = SIZE.x - 2
	sheet.subdivide_depth = SIZE.y - 2
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.custom_aabb = AABB(Vector3.ONE * -TALL, Vector3.ONE * TALL * 2.0)
	node.material_override = painted(&"cull_disabled", RISE)
	node.material_override.set_shader_parameter(&"water", water)
	over(HALF_VIEW, SEEN_FROM, GREY).place(node)
	var frame: int = 0
	while not _step_drops():
		if frame == FADES_AFTER[kind]:
			end(0)
		frame += 1
		_spread()
		water.update(_picture())
		await ticked
	await wait(LAST_FRAMES)
	await shaded()


func _picture() -> Image:
	var out := PackedFloat32Array()
	out.resize(_heights.size())
	for index: int in _heights.size():
		out[index] = _heights[index] * TALL / NdsFixed.ONE
	return Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RF, out.to_byte_array())


func _step_drops() -> bool: ## Whether they are over, and the time after them.
	if _drops == 0:
		_wait -= 1
		return _wait <= 0
	if _wait > 0:
		_wait -= 1
		return false
	_heights[_heights.size() / 2] = HEIGHTS[kind]
	_wait = EVERY[kind]
	_drops -= 1
	if _drops == 0:
		_wait = CALM[kind]
	return _drops == 0 and _wait == 0


func _spread() -> void: ## Every place goes towards what is around it, and past that.
	var before: PackedInt32Array = _heights.duplicate()
	for row: int in range(1, SIZE.y - 1):
		for index: int in range(row * SIZE.x + 1, (row + 1) * SIZE.x - 1):
			_speeds[index] += (before[index - 1] + before[index + 1] + before[index - SIZE.x] + before[index + SIZE.x]) / 4 - _heights[index]
			_heights[index] = clampi(_heights[index] + _speeds[index], -NdsFixed.ONE, NdsFixed.ONE)
