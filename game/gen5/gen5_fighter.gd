class_name Gen5Fighter
extends MeshInstance3D

## A Pokémon or a trainer on the stage of a battle (`view_multi_cell_sprite.c`): a [Gen5Puppet] at a
## place, with its shadow, what the effects do to it and the little it does by itself. Places and
## sizes are in 4096ths, times in sixtieths of a second.

enum Task { PLACE, SIZE_OFFSET, SIZE, SHADOW, TURN, ALPHA, MOSAIC, BLINK }
enum Way { GO_HOME = 5, BE_HOME = 6 } ## Beside those of [Gen5Drift].
const ONE: int = NdsFixed.ONE
const FULL: int = 31
const PIXEL: float = 16.0 ## To a unit of the stage.
const MIDDLE := Vector2(128, 96)
const NEVER: float = 1e-4
const SHADOW_TILT: float = 0xC400 * Gen5Puppet.TURN
const BLINK_ODDS: int = 100
const BLINK_TICKS: int = 4
const RESTS: Array[int] = [0x30, 0x38, 0x40]
const TINT_TICKS: int = 24
const TINT_MOST: int = 12
const TINTS: Dictionary[StringName, Vector3i] = {&"paralysis": Vector3i(15, 15, 0), &"burn": Vector3i(15, 0, 0), &"poison": Vector3i(15, 0, 15), &"freeze": Vector3i(15, 15, 31)}
const FROZEN_TINT: int = 8
const EVERYWHERE := AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
const CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled%s

uniform highp sampler2D sheet : filter_nearest, repeat_disable;
uniform highp mat4 lens;
uniform highp vec3 colours[16];
uniform highp float solid = 1.0;
uniform int coarse = 0;
varying flat highp ivec4 area;

%s
int shown(highp ivec2 at) {
	return int(texelFetch(sheet, area.xy + at, 0).r * 255.0 + 0.5);
}

int coarsely(highp ivec2 at) {
	highp ivec2 first = at / (coarse + 1) * (coarse + 1);
	highp ivec2 last = min(first + coarse + 1, area.zw);
	for (int y = first.y; y < last.y; y++) {
		for (int x = first.x; x < last.x; x++) {
			int index = shown(ivec2(x, y));
			if (index != 0) {
				return index;
			}
		}
	}
	return 0;
}

void vertex() {
	highp vec4 seen = lens * vec4(VERTEX, 1.0);
	POSITION = vec4(seen.x, seen.y * sign(PROJECTION_MATRIX[1][1]), -seen.z, seen.w);
	area = ivec4(CUSTOM0 + 0.5);
}

void fragment() {
	highp ivec2 at = clamp(ivec2(floor(UV)) - area.xy, ivec2(0), area.zw - 1);
	int index = coarse > 0 ? coarsely(at) : shown(at);
	if (index == 0) {
		discard;
	}
	ALBEDO = OUTPUT_IS_SRGB ? exact(colours[index]) : linear(colours[index]);
#ifdef CLEAR
	ALPHA = solid;
#endif
}
"""
const SOLID: String = ";"
const CLEAR: String = ", depth_draw_always, blend_mix;"
const SHADE: String = ", depth_draw_never, blend_mix;\nstencil_mode read, write, compare_not_equal, 2;"

static var _programs: Dictionary[String, Shader] = {}

var stand: int ## Its position in the battle, even on the player's side.
var puppet: Gen5Puppet
var home: Vector3i
var at: Vector3i
var offset := Vector3i.ZERO
var size := Vector3i.ONE * ONE
var size_offset := Vector3i.ONE * ONE
var turn: int = 0
var alpha: int = FULL
var coarse: int = 0
var flat: bool = true ## Drawn pixel for pixel where it stands, not as large as it is far.
var casts: bool = true ## `shadow`, of its own,
var shaded: bool = true ## and whether an effect leaves it one.
var shadow_at := Vector3i(-0x400, 0, -0x600)
var shadow_turn: int = 0xF800
var shadow_size: int = ONE
var shadow_size_offset := Vector3i.ONE * ONE
var colours := PackedByteArray()
var random := RandomNumberGenerator.new()
var _tasks: Dictionary[int, Callable] = {} ## By [enum Task], each true once it is done.
var _tint := Vector4i.ZERO ## Its status', the last being how much of 16.
var _tint_step: int = 0
var _tint_level: int = 0
var _tint_ticks: int = 0
var _fade := Vector3i.ZERO ## What it goes to; how far it is, how far it goes, by how much and how often:
var _fade_level: int = 0
var _fade_goal: int = 0
var _fade_step: int = 0
var _fade_wait: int = 0
var _fade_pause: int = 0
var _fading: bool = false
var _asleep: bool = false
var _rounds: int = 3 ## To its next rest at most.
var _rest: int = -1
var _shade := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _shadow_paint := ShaderMaterial.new()


func _init(position_in_battle: int, rig: Gen5Rig) -> void:
	stand = position_in_battle
	custom_aabb = EVERYWHERE
	_shade.custom_aabb = EVERYWHERE
	mesh = ArrayMesh.new()
	_shade.mesh = mesh
	_shade.material_override = _shadow_paint
	material_override = _paint
	_shadow_paint.shader = program(SHADE, true)
	add_child(_shade)
	show_rig(rig)


static func program(modes: String, clear: bool) -> Shader:
	if not _programs.has(modes):
		var out := Shader.new()
		out.code = CODE % [modes, NdsModelShader.EXACT]
		if clear:
			out.code = out.code.replace("render_mode", "#define CLEAR\nrender_mode")
		_programs[modes] = out
	return _programs[modes]


func show_rig(rig: Gen5Rig, act: int = 0) -> void:
	puppet = Gen5Puppet.new(rig, act)
	puppet.ended = _on_round
	_rest = -1
	for paint: ShaderMaterial in [_paint, _shadow_paint]:
		paint.set_shader_parameter(&"sheet", rig.texture())
	_colour()


func settle(at_home: Vector3i, seen: int, deep: int) -> void: ## [param seen] is its size now, [param deep] that of its shadow, which is always on the stage.
	home = at_home
	at = at_home
	size = Vector3i(seen, seen, ONE)
	shadow_size = deep


func near() -> bool: ## On the player's side.
	return stand & 1 == 0


# --- What the effects do ------------------------------------------------------------------------------------------

func busy() -> bool:
	return _fading or not _tasks.is_empty()


func stop() -> void: ## Whatever an effect had begun.
	_tasks.clear()


func resting() -> bool:
	return _rest >= 0


func move(way: int, to: Vector3i, frames: int, wait: int, count: int) -> void:
	if way == Gen5Drift.Way.STEP:
		to = at + (to if near() else to * Vector3i(-1, 1, 1))
	elif way == Way.GO_HOME or way == Way.BE_HOME:
		to = home
		way = Gen5Drift.Way.STEP if way == Way.GO_HOME else Gen5Drift.Way.JUMP
	if way == Gen5Drift.Way.JUMP:
		at = to
		return
	_drift(Task.PLACE, Gen5Drift.new(way, at, to, frames, wait, count, not near()), func(value: Vector3i) -> void: at = value, func() -> Vector3i: return at)


func resize(way: int, to: Vector3i, frames: int, wait: int, count: int) -> void:
	_drift(Task.SIZE, Gen5Drift.new(way, size, to, frames, wait, count), func(value: Vector3i) -> void: size = value, func() -> Vector3i: return size)


func stretch(way: int, to: Vector3i, frames: int, wait: int, count: int) -> void: ## On top of its size.
	_drift(Task.SIZE_OFFSET, Gen5Drift.new(way, size_offset, to, frames, wait, count), func(value: Vector3i) -> void: size_offset = value, func() -> Vector3i: return size_offset)


func stretch_shadow(way: int, to: Vector3i, frames: int, wait: int, count: int) -> void: ## From the size of the sprite, as the games do.
	_drift(Task.SHADOW, Gen5Drift.new(way, size_offset, to, frames, wait, count), func(value: Vector3i) -> void: shadow_size_offset = value, func() -> Vector3i: return shadow_size_offset)


func rotate_by(way: int, to: int, frames: int, wait: int, count: int) -> void:
	_drift(Task.TURN, Gen5Drift.new(way, Vector3i(0, 0, turn), Vector3i(0, 0, to), frames, wait, count, not near()), func(value: Vector3i) -> void: turn = value.z,
		func() -> Vector3i: return Vector3i(0, 0, turn))


func clear_to(way: int, to: int, frames: int, wait: int, count: int) -> void:
	_drift_level(Task.ALPHA, Gen5Drift.new(way, Vector3i(alpha * ONE, 0, 0), Vector3i(to * ONE, 0, 0), frames, wait, count), alpha, func(value: int) -> void: alpha = value)


func coarsen(way: int, to: int, frames: int, wait: int, count: int) -> void:
	_drift_level(Task.MOSAIC, Gen5Drift.new(way, Vector3i(coarse * ONE, 0, 0), Vector3i(to * ONE, 0, 0), frames, wait, count), coarse, func(value: int) -> void: coarse = value)


func _drift(task: Task, drift: Gen5Drift, put: Callable, now: Callable) -> void:
	_tasks[task] = func() -> bool:
		put.call(drift.tick(now.call()))
		return drift.done


func _drift_level(task: Task, drift: Gen5Drift, from: int, put: Callable) -> void:
	var held: Array[Vector3i] = [Vector3i(from * ONE, 0, 0)]
	_tasks[task] = func() -> bool:
		held[0] = drift.tick(held[0])
		put.call(held[0].x >> NdsFixed.SHIFT)
		return drift.done


## `MoveCircle`: [param mode] is the plane and which way round, [param start] on which side of the middle it begins.
func circle(mode: int, start: int, across: int, along: int, frames: int, wait: int, count: int, turn_wait: int) -> void:
	var plane: int = (mode & 7) >> 1
	if not near() and not (plane != 1 and start >= 2):
		start ^= 1
	var state: Dictionary[StringName, int] = {&"angle": 0x10000 if mode & 1 else 0, &"waited": 0, &"rest": 0, &"count": count}
	var speed: int = 0x10000 / maxi(frames, 1) * (-1 if mode & 1 else 1)
	_tasks[Task.PLACE] = func() -> bool:
		if state[&"rest"] > 0:
			state[&"rest"] -= 1
		elif state[&"waited"] < wait:
			state[&"waited"] += 1
		else:
			state[&"waited"] = 0
			state[&"angle"] += speed
			if state[&"angle"] & ~0xFFFF != 0:
				state[&"angle"] &= 0xFFFF
				state[&"count"] -= 1
				state[&"rest"] = turn_wait
			offset = _around(plane, start, state[&"angle"], across, along) if state[&"count"] != 0 else Vector3i.ZERO
		return state[&"count"] == 0


static func _around(plane: int, start: int, angle: int, across: int, along: int) -> Vector3i:
	if start < 2:
		angle = angle + 0x4000 & 0xFFFF
	var way: int = -1 if start & 1 == 0 else 1
	var first: int = way * NdsFixed.times(NdsFixed.sine(angle), across)
	var second: int = way * NdsFixed.times(NdsFixed.cosine(angle), along)
	if start < 2:
		first -= way * across
	else:
		second -= way * along
	match plane:
		1:
			return Vector3i(first, 0, second)
		2:
			return Vector3i(first, second, 0)
	return Vector3i(0, second, first)


func shake(upright: bool, first: int, last: int, far: int, frames: int) -> void:
	var state: Array[int] = [first, frames]
	var speed: int = NdsFixed.over(last - first, maxi(frames, 1) * ONE)
	_tasks[Task.PLACE] = func() -> bool:
		state[0] += speed
		state[1] -= 1
		var by: int = NdsFixed.times(NdsFixed.sine(state[0] >> NdsFixed.SHIFT & 0xFFFF), far) if state[1] > 0 else 0
		offset = Vector3i(0, by, 0) if upright else Vector3i(by, 0, 0)
		return state[1] <= 0


func blink(wait: int, count: int) -> void:
	var state: Array[int] = [0, count * 2]
	_tasks[Task.BLINK] = func() -> bool:
		state[0] -= 1
		if state[0] >= 0:
			return false
		state[0] = wait
		state[1] -= 1
		shut_eyes(not puppet.eyes_shut and state[1] > 0)
		return state[1] <= 0


func shut_eyes(on: bool) -> void: ## They stay shut in its sleep.
	if not _asleep:
		puppet.eyes_shut = on


func fade(from: int, to: int, wait: int, towards: Vector3i) -> void: ## Of 16. With [param wait] below 0 by more than one a tick.
	_fade = towards
	_fade_level = from
	_fade_goal = to
	_fade_wait = maxi(wait, 0)
	_fade_step = maxi(1 - wait, 1) * (-1 if from > to else 1)
	_fade_pause = 0
	_fading = true


func _step_fade() -> void:
	if not _fading:
		return
	if _fade_pause > 0:
		_fade_pause -= 1
		return
	_fade_pause = _fade_wait
	_colour()
	if _fade_level == _fade_goal:
		_fading = false
		return
	_fade_level += _fade_step
	if (_fade_level - _fade_goal) * signi(_fade_step) >= 0:
		_fade_level = _fade_goal


func _colour() -> void:
	colours = blended(puppet.rig.colours, Vector3i(_tint.x, _tint.y, _tint.z), _tint.w)
	if _fading:
		colours = blended(colours, _fade, _fade_level)
	var shown := PackedVector3Array()
	for index: int in 16:
		shown.append(Vector3(colours[index * 4], colours[index * 4 + 1], colours[index * 4 + 2]) / 255.0 if index * 4 + 2 < colours.size() else Vector3.ZERO)
	_paint.set_shader_parameter(&"colours", shown)


static func blended(from: PackedByteArray, towards: Vector3i, level: int) -> PackedByteArray: ## `BlendColors`: [param level] of 16 towards a colour of five bits a part.
	if level == 0:
		return from
	var out: PackedByteArray = from.duplicate()
	for index: int in out.size():
		if index & 3 != 3:
			var five: int = out[index] >> 3
			five += (towards[index & 3] - five) * level >> 4
			out[index] = five << 3 | five >> 2
	return out


func shade_with(shades: PackedByteArray) -> void: ## The colours of every shadow.
	var out := PackedVector3Array()
	for index: int in 16:
		out.append(Vector3(shades[index * 4], shades[index * 4 + 1], shades[index * 4 + 2]) / 255.0)
	_shadow_paint.set_shader_parameter(&"colours", out)


# --- What it does by itself ----------------------------------------------------------------------------------------

func tick() -> void: ## One sixtieth of a second.
	for task: int in _tasks.keys():
		var running: Callable = _tasks[task]
		if running.call() and _tasks.get(task) == running:
			_tasks.erase(task)
	_step_rest()
	_step_fade()
	puppet.tick()


## [param status] as [constant TINTS] or `sleep`, [param weak]: with little left. [param acting]: an effect runs, which it does not disturb.
func live(status: StringName, weak: bool, acting: bool) -> void:
	if random.randi_range(1, BLINK_ODDS) == 1 and not _tasks.has(Task.BLINK) and not puppet.held and not puppet.frozen:
		blink(BLINK_TICKS, 1)
	if acting and _tint_step != 0:
		return
	if status == &"sleep":
		puppet.eyes_shut = true
	elif _asleep:
		puppet.eyes_shut = false
	_asleep = status == &"sleep"
	puppet.frozen = status == &"freeze"
	puppet.speed = Gen5Puppet.SLOW if status == &"sleep" or status == &"" and weak else ONE
	_step_tint(status)


func _step_tint(status: StringName) -> void:
	if not TINTS.has(status):
		if _tint_step != 0:
			_tint_step = 0
			_tint_level = 0
			_tint_ticks = 0
			_tint_with(Vector4i.ZERO)
		return
	if _tint_step == 0:
		_tint_step = 1
	_tint_ticks += 1
	if _tint_ticks > TINT_TICKS:
		_tint_ticks = 0
		_tint_level += _tint_step
		if _tint_level == 0 or _tint_level == TINT_MOST:
			_tint_step = -_tint_step
		var towards: Vector3i = TINTS[status]
		_tint_with(Vector4i(towards.x, towards.y, towards.z, FROZEN_TINT if status == &"freeze" else _tint_level))


func _tint_with(tint: Vector4i) -> void:
	_tint = tint
	_colour()


func _on_round() -> void:
	if not puppet.rig.rests:
		puppet.restart()
		return
	var count: int = _rounds
	_rounds -= 1
	if random.randi_range(0, count - 1) == 0:
		_rounds = 3
		_rest = RESTS[random.randi_range(0, RESTS.size() - 1)]


func _step_rest() -> void:
	if _rest < 0:
		return
	if _rest == 0:
		wake()
		return
	if not puppet.rested:
		if puppet.acts() > 1:
			puppet.play(1)
		puppet.rest(true)
	_rest -= 1


func wake() -> void: ## An effect begins, for one.
	if puppet.rested:
		puppet.rest(false)
	_rest = -1


# --- How it is seen --------------------------------------------------------------------------------------------------

func draw(sight: Projection, view: Transform3D) -> void:
	if not visible:
		return
	if puppet.changed:
		_build()
	var solid: bool = alpha >= FULL
	_paint.shader = program(SOLID, false) if solid else program(CLEAR, true)
	_paint.set_shader_parameter(&"solid", alpha / float(FULL))
	_paint.set_shader_parameter(&"coarse", coarse)
	_paint.set_shader_parameter(&"lens", _flat_lens(sight, view) if flat else _deep_lens(sight, view))
	_shade.visible = casts and shaded and alpha > 1
	if _shade.visible:
		_shadow_paint.set_shader_parameter(&"solid", (alpha >> 1) / float(FULL))
		_shadow_paint.set_shader_parameter(&"coarse", coarse)
		_shadow_paint.set_shader_parameter(&"lens", sight * Projection(view * _lie()))


func _build() -> void:
	puppet.pose()
	var shape := mesh as ArrayMesh
	shape.clear_surfaces()
	var count: int = puppet.points.size()
	if count == 0:
		return
	var points := PackedVector3Array()
	points.resize(count)
	var areas := PackedFloat32Array()
	areas.resize(count * 4)
	var order := PackedInt32Array()
	for index: int in count:
		points[index] = Vector3(puppet.points[index].x, puppet.points[index].y, 0.0)
		var first: int = index & ~3
		areas[index * 4] = puppet.texels[first].x
		areas[index * 4 + 1] = puppet.texels[first].y
		areas[index * 4 + 2] = puppet.texels[first + 2].x - puppet.texels[first].x
		areas[index * 4 + 3] = puppet.texels[first + 2].y - puppet.texels[first].y
		if index & 3 == 0:
			order.append_array([index, index + 1, index + 2, index, index + 2, index + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = puppet.texels
	arrays[Mesh.ARRAY_CUSTOM0] = areas
	arrays[Mesh.ARRAY_INDEX] = order
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


func place() -> Vector3:
	return Vector3(at + offset) / ONE


func _pose(by: Vector2, extra: float) -> Transform2D: ## Of its pixels, about where they turn.
	var sway: Vector2 = puppet.sway()
	return Transform2D(extra, by, 0.0, sway * by) * Transform2D(0.0, -sway)


func _drawn_size() -> Vector2:
	return Vector2(size.x, size.y) * Vector2(size_offset.x, size_offset.y) / float(ONE * ONE)


func _deep_lens(sight: Projection, view: Transform3D) -> Projection:
	var pose: Transform2D = _pose(_drawn_size() / PIXEL, (turn >> NdsFixed.SHIFT) * Gen5Puppet.TURN)
	return sight * Projection(Transform3D(_upright(pose), view * place() + Vector3(pose.origin.x, -pose.origin.y, 0.0)))


static func _upright(pose: Transform2D) -> Basis: ## Pixels go down.
	return Basis(Vector3(pose.x.x, -pose.x.y, 0.0), Vector3(pose.y.x, -pose.y.y, 0.0), Vector3.BACK)


static func on_screen(sight: Projection, view: Transform3D, where: Vector3) -> Vector3: ## In pixels from the corner, and how deep a flat thing is there.
	var there: Vector3 = view * where
	var seen: Vector4 = sight * Vector4(there.x, there.y, there.z, 1.0)
	var over: float = maxf(seen.w, NEVER)
	return Vector3(MIDDLE.x * (1.0 + seen.x / over), MIDDLE.y * (1.0 - seen.y / over), (2.0 * seen.z - Gen5ArenaCamera.FAR - 1.0) / (Gen5ArenaCamera.FAR - 1.0))


func _flat_lens(sight: Projection, view: Transform3D) -> Projection:
	var spot: Vector3 = on_screen(sight, view, place())
	var pose: Transform2D = _pose(_drawn_size() / PIXEL, (turn >> NdsFixed.SHIFT) * Gen5Puppet.TURN)
	pose.origin += Vector2(spot.x, spot.y).floor()
	return flat_lens(pose, spot.z)


static func flat_lens(pose: Transform2D, depth: float) -> Projection: ## From a picture's pixels to the screen's.
	return Projection(Vector4(pose.x.x / MIDDLE.x, -pose.x.y / MIDDLE.y, 0.0, 0.0), Vector4(pose.y.x / MIDDLE.x, -pose.y.y / MIDDLE.y, 0.0, 0.0), Vector4.ZERO,
		Vector4(pose.origin.x / MIDDLE.x - 1.0, 1.0 - pose.origin.y / MIDDLE.y, depth, 1.0))


func _lie() -> Transform3D: ## Its shadow's.
	var by: float = shadow_size / float(ONE) / PIXEL
	var sway: Vector2 = puppet.sway()
	var wide: Vector2 = Vector2(shadow_size_offset.x, shadow_size_offset.y) * Vector2(size_offset.x, size_offset.y) / float(ONE * ONE) * by
	var pose := Transform2D((shadow_turn + (turn >> NdsFixed.SHIFT)) * Gen5Puppet.TURN, wide, 0.0, sway * by) * Transform2D(0.0, -sway)
	var lying := Transform3D(_upright(pose), Vector3(pose.origin.x, -pose.origin.y, 0.0))
	return Transform3D(Basis(Vector3.RIGHT, SHADOW_TILT), Vector3(at + Vector3i(offset.x, 0, offset.z) + shadow_at) / ONE) * lying
