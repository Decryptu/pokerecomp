class_name NdsParticleView
extends MultiMeshInstance3D

## Draws an [NdsParticles] as `spl_draw.c` does, all of it in one call: a square for each particle,
## in the order the library draws them, over one picture with every texture of the file.

const CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, depth_draw_never, blend_mix;

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform highp vec4 areas[32];
uniform int wraps[32];
#ifdef LENS
uniform highp mat4 lens;
#endif

varying flat highp vec4 area;
varying flat int wrap;

void vertex() {
	int number = int(INSTANCE_CUSTOM.x + 0.5);
	area = areas[number];
	wrap = wraps[number];
	UV = UV * INSTANCE_CUSTOM.yz * area.zw;
#ifdef LENS
	highp vec4 seen = lens * (MODEL_MATRIX * vec4(VERTEX, 1.0));
	POSITION = vec4(seen.x, seen.y * sign(PROJECTION_MATRIX[1][1]), -seen.z, seen.w);
#endif
}

highp vec3 linear(highp vec3 colour) {
	return mix(pow((colour + 0.055) / 1.055, vec3(2.4)), colour / 12.92, vec3(lessThan(colour, vec3(0.04045))));
}

void fragment() {
	highp ivec2 at = ivec2(floor(UV));
	highp ivec2 size = ivec2(area.zw + 0.5);
	highp ivec2 last = size - 1;
	highp ivec2 inside = at & last;
	if ((wrap & 4) != 0 && (at.x & size.x) != 0) {
		inside.x = last.x - inside.x;
	}
	if ((wrap & 8) != 0 && (at.y & size.y) != 0) {
		inside.y = last.y - inside.y;
	}
	if ((wrap & 1) == 0) {
		inside.x = clamp(at.x, 0, last.x);
	}
	if ((wrap & 2) == 0) {
		inside.y = clamp(at.y, 0, last.y);
	}
	highp vec4 colour = texelFetch(picture, ivec2(area.xy + 0.5) + inside, 0) * COLOR;
	if (colour.a < 0.002) {
		discard;
	}
	ALPHA = colour.a;
	ALBEDO = OUTPUT_IS_SRGB ? colour.rgb : linear(colour.rgb);
}
"""
const MOST_TEXTURES: int = 32
const FLOATS: int = 20 ## A place, a colour and what the shader needs, for one particle.
const DIM: float = 1.0 / (32.0 * 31.0)
const EVERYWHERE := AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)

const DISTANCE: float = 4.0 ## From which a particle system's own camera looks at the origin, 45 degrees either way.
const NEAR: float = 1.0
const FAR: float = 900.0
const WIDE: float = 4.0 / 3.0

static var _programs: Dictionary = {}

var particles: NdsParticles
var sight := Transform3D(Basis(), Vector3(0.0, 0.0, DISTANCE)) ## The camera of its own.
var lens: Projection ## Its projection, for a system on a [Gen4Stage]; in a scene the scene's camera counts.
var _numbers := PackedFloat32Array()
var _count: int = 0
var _sight: Transform3D ## The camera's.
var _view: Transform3D ## Its inverse, which is what the DS holds.


func _init(of: NdsParticles) -> void:
	particles = of
	var paint := ShaderMaterial.new()
	paint.shader = _program(false)
	paint.set_shader_parameter(&"picture", ImageTexture.create_from_image(of.file.picture))
	var areas: PackedVector4Array = of.file.areas.duplicate()
	areas.resize(MOST_TEXTURES)
	var wraps: PackedInt32Array = of.file.wraps.duplicate()
	wraps.resize(MOST_TEXTURES)
	paint.set_shader_parameter(&"areas", areas)
	paint.set_shader_parameter(&"wraps", wraps)
	material_override = paint
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 2.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = square
	multimesh.instance_count = NdsParticles.MOST_PARTICLES
	multimesh.visible_instance_count = 0
	_numbers.resize(NdsParticles.MOST_PARTICLES * FLOATS)
	top_level = true
	custom_aabb = EVERYWHERE


static func _program(own_lens: bool) -> Shader:
	if not _programs.has(own_lens):
		var out := Shader.new()
		out.code = CODE.replace("render_mode", "#define LENS\nrender_mode") if own_lens else CODE
		_programs[own_lens] = out
	return _programs[own_lens]


static func flat(half: float = DISTANCE) -> Projection: ## `CAMERA_PROJECTION_ORTHOGRAPHIC`.
	return Projection.create_orthogonal(-half * WIDE, half * WIDE, -half, half, NEAR, FAR)


static func deep(degrees: float = 45.0) -> Projection: ## `CAMERA_PROJECTION_PERSPECTIVE`, [param degrees] from the middle to the top.
	return Projection.create_perspective(degrees * 2.0, WIDE, NEAR, FAR)


func draw(from: Transform3D) -> void: ## As seen by a camera there, after each step.
	_sight = from
	_view = from.affine_inverse()
	if lens != Projection():
		material_override.shader = _program(true)
		material_override.set_shader_parameter(&"lens", lens * Projection(_view))
	_count = 0
	for index: int in range(particles.emitters.size() - 1, -1, -1):
		var emitter: NdsParticles.Emitter = particles.emitters[index]
		if emitter.hidden:
			continue
		if emitter.kind.children_first:
			_draw_children(emitter)
		if not emitter.kind.parent_hidden:
			_draw_all(emitter.particles, emitter, emitter.kind.look, emitter.kind.offset)
		if not emitter.kind.children_first:
			_draw_children(emitter)
	multimesh.visible_instance_count = _count
	if _count > 0:
		multimesh.buffer = _numbers


func _draw_children(emitter: NdsParticles.Emitter) -> void:
	if not emitter.children.is_empty():
		_draw_all(emitter.children, emitter, emitter.kind.child["look"], Vector2.ZERO)


func _draw_all(which: Array[NdsParticles.Particle], emitter: NdsParticles.Emitter, look: NdsParticleFile.Look, offset: Vector2) -> void:
	for index: int in range(which.size() - 1, -1, -1):
		var one: NdsParticles.Particle = which[index]
		var alpha: int = one.alpha * (one.fade + 1) >> 5
		if alpha <= 0 or _count >= NdsParticles.MOST_PARTICLES:
			continue
		var size: Vector2 = _size(one, emitter.kind)
		var stand: Basis = _along_sight(one, size, emitter.kind.stretch) if look.drawn == NdsParticleFile.Drawn.ALONG_BILLBOARD else _stand(one, look, size)
		if stand.y == Vector3.ZERO:
			continue
		_write(stand, _middle(one, emitter.kind), offset, one.colour * emitter.colour * DIM, alpha / 31.0, one.texture, look)


static func _size(one: NdsParticles.Particle, kind: NdsParticleFile.Kind) -> Vector2:
	var out := Vector2(one.scale * kind.aspect, one.scale)
	if kind.scale_way != 2:
		out.x *= one.swell
	if kind.scale_way != 1:
		out.y *= one.swell
	return out


func _middle(one: NdsParticles.Particle, kind: NdsParticleFile.Kind) -> Vector3:
	var at: Vector3 = one.at + one.origin
	return _sight * (_view * (at - kind.base) + kind.base) if kind.in_view else at


func _stand(one: NdsParticles.Particle, look: NdsParticleFile.Look, size: Vector2) -> Basis:
	var angle: float = one.turn * TAU / NdsParticles.TURN
	if look.drawn == NdsParticleFile.Drawn.BILLBOARD:
		return _sight.basis * Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(size.x, size.y, 1.0))
	var turn := Basis(-Vector3.ONE.normalized() if look.diagonal else Vector3.UP, angle)
	if look.drawn == NdsParticleFile.Drawn.ALONG_POLYGON:
		var way: Vector3 = -one.at.normalized() if look.to_emitter else one.speed.normalized()
		var side: Vector3 = way.cross(Vector3.RIGHT if absf(way.y) > 0.8 else Vector3.UP)
		turn = Basis(side, way, way.cross(side)) * turn
	turn *= Basis.from_scale(Vector3(size.x, size.y, size.y))
	return Basis(turn.x, turn.z, turn.y) if look.lying else turn


func _along_sight(one: NdsParticles.Particle, size: Vector2, stretch: float) -> Basis: ## Its height lies along its way across the screen.
	var toward: Vector3 = _sight.basis.z
	var side: Vector3 = one.speed.cross(toward)
	if side.is_zero_approx():
		return Basis.from_scale(Vector3.ZERO)
	var across: Vector3 = _view.basis * side.normalized()
	var height: float = size.y * ((1.0 - absf(one.speed.normalized().dot(toward))) * stretch + 1.0)
	return _sight.basis * Basis(Vector3(across.x, across.y, 0.0) * size.x, Vector3(-across.y, across.x, 0.0) * height, Vector3.BACK)


func _write(stand: Basis, middle: Vector3, offset: Vector2, colour: Vector3, alpha: float, texture: int, look: NdsParticleFile.Look) -> void:
	var at: int = _count * FLOATS
	middle += stand.x * offset.x + stand.y * offset.y
	for row: int in 3:
		_numbers[at + row * 4] = stand.x[row]
		_numbers[at + row * 4 + 1] = stand.y[row]
		_numbers[at + row * 4 + 2] = stand.z[row]
		_numbers[at + row * 4 + 3] = middle[row]
	_numbers[at + 12] = colour.x
	_numbers[at + 13] = colour.y
	_numbers[at + 14] = colour.z
	_numbers[at + 15] = alpha
	_numbers[at + 16] = texture
	_numbers[at + 17] = look.tiles.x
	_numbers[at + 18] = look.tiles.y
	_count += 1
