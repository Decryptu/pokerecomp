class_name Gen4Stage
extends Node2D

## The 3D layer of a flat screen (`GX_BG0_AS_3D`): [Gen4Actor]s and particles between its
## backgrounds. Both bring their own projection, so there is no camera to place; only the way up
## of a viewport is the renderer's to say.
##
## The DS puts the first see-through polygon of a dot down as if it were solid, mixes the next ones into
## its colour, and keeps the strongest of their alphas to mix the dot with the backgrounds. So particles
## are drawn three times: backwards and solid, then in order, and their alphas alone into a second picture
## whose depth is the alpha.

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
	bool mask = CAMERA_VISIBLE_LAYERS == 2u;
	colour = mask ? vec3(solid) : colour;
	DEPTH = mask ? solid : FRAGCOORD.z;
	ALPHA = mask ? 1.0 : solid;
	ALBEDO = OUTPUT_IS_SRGB ? exact(colour) : linear(colour);
}
"""
const MIXED: String = """
shader_type canvas_item;

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform bool opaque = false;
uniform bool solid = false; // Nothing is see-through, and the mask is not drawn.
uniform vec4 edge = vec4(0.0);
const vec2 AROUND[4] = {vec2(-1.0, 0.0), vec2(1.0, 0.0), vec2(0.0, -1.0), vec2(0.0, 1.0)};

void fragment() {
	highp vec4 dot = texture(TEXTURE, UV);
	highp float alpha = solid ? dot.a : texture(mask, UV).r;
	if (dot.a > 0.0) {
		COLOR = vec4(dot.rgb / dot.a, opaque ? step(1.0 / 31.0, alpha) : alpha);
	} else {
		highp float beside = 0.0;
		for (int way = 0; way < 4 && edge.a > 0.0; way++) {
			highp vec2 there = UV + AROUND[way] / vec2(256.0, 192.0);
			beside = max(beside, solid ? texture(TEXTURE, there).a : texture(mask, there).r);
		}
		if (beside < 0.99) {
			discard;
		}
		COLOR = edge;
	}
}
"""
const COLOURS_LAYER: int = 1
const MASK_LAYER: int = 2
const DEEPEST: float = 1024.0 ## The software sprite camera sees this far either way.
const FIRST_LAYER: int = 10 ## Particles are drawn over what stands on the stage, a system after another.

static var _program: Shader
static var _mixer: Shader

var window := Rect2i(Vector2i.ZERO, Gen4Surface.SIZE) ## The part of the screen it is let into (`G2_SetWnd0Position`).
var opaque: bool = false ## No background behind it is a second target of the blending (`G2_SetBlendAlpha`).
var edge := Color.TRANSPARENT ## `G3X_EdgeMarking`, of what is solid against nothing: the line is beside it and half seen. Only once there are particles.
var shade: int = 0 ## So many lines from the top show black shapes only.
var _room: SubViewport = _picture(COLOURS_LAYER)
var _mask: SubViewport ## Made for the first particles.
var _plain := CanvasItemMaterial.new()
var _mixed: ShaderMaterial
var _actors: Array[Gen4Actor] = []
var _views: Array[NdsParticleView] = []


func _init() -> void:
	_room.world_3d = World3D.new()
	add_child(_room)
	_plain.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = _plain


static func _picture(layer: int) -> SubViewport:
	var out := SubViewport.new()
	out.transparent_bg = true
	out.render_target_update_mode = SubViewport.UPDATE_DISABLED
	out.size = Gen4Surface.SIZE
	out.handle_input_locally = false
	var camera := Camera3D.new()
	camera.cull_mask = layer
	out.add_child(camera)
	return out


func _add_mask() -> void:
	_mask = _picture(MASK_LAYER)
	_mask.world_3d = _room.world_3d
	add_child(_mask)
	_mixed = ShaderMaterial.new()
	_mixed.shader = mixer()
	_mixed.set_shader_parameter(&"mask", _mask.get_texture())


static func program() -> Shader: ## Of its actors.
	if _program == null:
		_program = Shader.new()
		_program.code = ACTOR.replace("void vertex", NdsModelShader.EXACT + "\nvoid vertex")
	return _program


static func mixer() -> Shader: ## Of its picture once there are particles.
	if _mixer == null:
		_mixer = Shader.new()
		_mixer.code = MIXED
	return _mixer


static func on(surface: Gen4Surface, priority: int = 0) -> Gen4Stage: ## Made as background 0 of [param surface], at a priority of its own.
	var out := Gen4Stage.new()
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1) # In front of the others of that priority.
	surface.add_child(out)
	return out


func add(actor: Gen4Actor) -> Gen4Actor:
	_actors.append(actor)
	actor.visible = false
	add_child(actor)
	actor.body = MeshInstance3D.new()
	actor.body.mesh = QuadMesh.new()
	actor.body.custom_aabb = NdsParticleView.EVERYWHERE
	actor.body.material_override = ShaderMaterial.new()
	actor.body.material_override.shader = program()
	actor.body.layers = COLOURS_LAYER | MASK_LAYER
	_room.add_child(actor.body)
	return actor


func remove(actor: Gen4Actor) -> void:
	if actor in _actors:
		_actors.erase(actor)
		actor.body.queue_free()
		actor.queue_free()


func add_particles(particles: NdsParticles, lens: Projection = NdsParticleView.flat()) -> NdsParticleView:
	var out := NdsParticleView.new(particles)
	out.stand_on(_through_corners(lens), mini(FIRST_LAYER + _views.size(), Material.RENDER_PRIORITY_MAX), MASK_LAYER)
	if _mask == null:
		_add_mask()
	_views.append(out)
	_room.add_child(out)
	return out


static func _through_corners(lens: Projection) -> Projection: ## The hardware draws what is at the corner of a pixel, not in its middle.
	return Projection(Transform3D(Basis(), Vector3(Gen4Sprite.CORNER.x, -Gen4Sprite.CORNER.y, 0.0) * 2.0 / Vector3(Gen4Surface.SIZE.x, Gen4Surface.SIZE.y, 1.0))) * lens


func remove_particles(view: NdsParticleView) -> void:
	if view in _views:
		_views.erase(view)
		view.queue_free()


func step() -> void:
	for view: NdsParticleView in _views:
		if view.late:
			view.draw(view.sight)
		view.particles.step()


func flush() -> void:
	var detail: int = maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1
	_room.size = Gen4Surface.SIZE * detail
	for actor: Gen4Actor in _actors:
		actor.show_body()
	var see_through: bool = false
	for view: NdsParticleView in _views:
		if not view.late:
			view.draw(view.sight)
		see_through = see_through or view.shows()
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var mixed: bool = see_through or edge.a > 0.0 and _mixed != null
	material = _mixed if mixed else _plain
	if mixed:
		_mixed.set_shader_parameter(&"opaque", opaque)
		_mixed.set_shader_parameter(&"solid", not see_through)
		_mixed.set_shader_parameter(&"edge", edge)
	if see_through:
		_mask.size = _room.size
		_mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	var dark := Rect2i(0, 0, Gen4Surface.SIZE.x, shade)
	_draw_part(window.intersection(dark), Color.BLACK)
	_draw_part(window.intersection(Rect2i(Vector2i(0, shade), Gen4Surface.SIZE)), Color.WHITE)


func _draw_part(area: Rect2i, tint: Color) -> void:
	if area.has_area():
		draw_texture_rect_region(_room.get_texture(), area, Rect2(area.position * _room.size / Gen4Surface.SIZE, area.size * _room.size / Gen4Surface.SIZE), tint)


func paint(canvas: PackedByteArray, extent: Vector2i, offset: Vector2i) -> void: ## The actors alone, the farthest first.
	var order: Array[Gen4Actor] = _actors.filter(func(actor: Gen4Actor) -> bool: return actor.shown and actor.solid > 0)
	order.sort_custom(func(a: Gen4Actor, b: Gen4Actor) -> bool: return a.depth < b.depth)
	for actor: Gen4Actor in order:
		actor.paint(canvas, extent, offset)
