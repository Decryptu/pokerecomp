class_name Gen4Stage
extends Node2D

## The 3D layer of a flat screen (`GX_BG0_AS_3D`): [Gen4Actor]s and particles between its
## backgrounds. Both bring their own projection, so there is no camera to place; only the way up
## of a viewport is the renderer's to say.

const ACTOR: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, depth_draw_always, blend_mix;

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform sampler2D colours : filter_nearest, repeat_disable;
uniform highp vec4 across; // x of the four numbers that place the picture, then its left.
uniform highp vec4 down;
uniform highp float depth;
uniform highp float solid = 1.0;
uniform highp float grain = 1.0;

highp vec3 linear(highp vec3 colour) {
	return mix(pow((colour + 0.055) / 1.055, vec3(2.4)), colour / 12.92, vec3(lessThan(colour, vec3(0.04045))));
}

void vertex() {
	highp vec3 at = vec3(UV, 1.0);
	POSITION = vec4(dot(across.xyz, at) / 128.0 - 1.0, (1.0 - dot(down.xyz, at) / 96.0) * sign(PROJECTION_MATRIX[1][1]), -depth, 1.0);
}

void fragment() {
	highp ivec2 size = textureSize(picture, 0);
	highp ivec2 at = clamp(ivec2(floor(floor(UV * vec2(size) / grain) * grain)), ivec2(0), size - 1);
	int index = int(texelFetch(picture, at, 0).r * 255.0 + 0.5);
	if (index == 0) {
		discard;
	}
	highp vec3 colour = texelFetch(colours, ivec2(index, 0), 0).rgb;
	ALPHA = solid;
	ALBEDO = OUTPUT_IS_SRGB ? colour : linear(colour);
}
"""
const DEEPEST: float = 1024.0 ## The software sprite camera sees this far either way.
const FIRST_LAYER: int = 10 ## Particles are drawn over what stands on the stage, a system after another.

static var _program: Shader

var _room := SubViewport.new()
var _actors: Array[Gen4Actor] = []
var _views: Array[NdsParticleView] = []


func _init() -> void:
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_room.size = Gen4Surface.SIZE
	_room.handle_input_locally = false
	_room.add_child(Camera3D.new())
	add_child(_room)
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = paint


static func on(surface: Gen4Surface, priority: int = 0) -> Gen4Stage: ## Made as background 0 of [param surface], at a priority of its own.
	var out := Gen4Stage.new()
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1) # In front of the others of that priority.
	surface.add_child(out)
	return out


func add(actor: Gen4Actor) -> Gen4Actor:
	if _program == null:
		_program = Shader.new()
		_program.code = ACTOR
	_actors.append(actor)
	actor.visible = false
	add_child(actor)
	actor.body = MeshInstance3D.new()
	actor.body.mesh = QuadMesh.new()
	actor.body.custom_aabb = NdsParticleView.EVERYWHERE
	actor.body.material_override = ShaderMaterial.new()
	actor.body.material_override.shader = _program
	_room.add_child(actor.body)
	return actor


func remove(actor: Gen4Actor) -> void:
	if actor in _actors:
		_actors.erase(actor)
		actor.body.queue_free()
		actor.queue_free()


func add_particles(particles: NdsParticles, lens: Projection = NdsParticleView.flat()) -> NdsParticleView:
	var out := NdsParticleView.new(particles)
	out.lens = lens
	out.material_override.render_priority = mini(FIRST_LAYER + _views.size(), Material.RENDER_PRIORITY_MAX)
	_views.append(out)
	_room.add_child(out)
	return out


func remove_particles(view: NdsParticleView) -> void:
	if view in _views:
		_views.erase(view)
		view.queue_free()


func step() -> void:
	for view: NdsParticleView in _views:
		view.particles.step()


func flush() -> void:
	var detail: int = maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1
	_room.size = Gen4Surface.SIZE * detail
	for actor: Gen4Actor in _actors:
		actor.show_body()
	for view: NdsParticleView in _views:
		view.draw(view.sight)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_room.get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)


func paint(canvas: PackedByteArray, extent: Vector2i, offset: Vector2i) -> void: ## The actors alone, the farthest first.
	var order: Array[Gen4Actor] = _actors.filter(func(actor: Gen4Actor) -> bool: return actor.shown and actor.solid > 0)
	order.sort_custom(func(a: Gen4Actor, b: Gen4Actor) -> bool: return a.depth < b.depth)
	for actor: Gen4Actor in order:
		actor.paint(canvas, extent, offset)
