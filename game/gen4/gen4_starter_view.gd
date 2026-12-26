class_name Gen4StarterView
extends Gen4TitleView

## The models of the scenes in which the first Pokémon is chosen, as background 0 of a screen. Each stands where the
## page puts its `place`, on the `frame` the page says. As the hardware does with its edge marking and smoothing on, a line half
## seen through goes wherever one polygon number is in front of another, the borders of the screen included.

const ARCHIVE: StringName = &"ev_pokeselect"
const PAINTED: int = 1 ## What each of the two cameras sees.
const NUMBERED: int = 2
const PAINT: String = "	ALBEDO = "
const NUMBER: String = """	highp float whole = floor(clamp(depth / %f, 0.0, 1.0) * 65535.0);
	mixed = vec3(%d.0, floor(whole / 256.0), mod(whole, 256.0)) / 255.0;
"""
const OUTLINE: String = """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

const highp vec2 SCREEN = vec2(256.0, 192.0);
const highp vec2 NOTHING = vec2(63.0, 65536.0); // The number and the distance of the hardware's clear plane.
const vec3 EDGE = vec3(4.0 / 31.0);

uniform sampler2D numbers : filter_nearest, repeat_disable;
uniform sampler2D disc : filter_nearest, repeat_disable;
uniform highp vec3 disc_at; // Its middle in pixels, and its size.
uniform vec3 disc_colour;

bool covered(highp vec2 at) {
	highp vec2 texel = ((at * SCREEN - disc_at.xy) / max(disc_at.z, 0.001)) / vec2(textureSize(disc, 0)) + 0.5;
	return disc_at.z > 0.0 && texel == clamp(texel, vec2(0.0), vec2(1.0)) && texture(disc, texel).r > 0.0;
}

highp vec2 read(highp vec2 at) {
	if (at != clamp(at, vec2(0.0), vec2(1.0))) {
		return NOTHING;
	}
	if (covered(at)) {
		return vec2(0.0, -1.0);
	}
	highp vec4 found = floor(texture(numbers, at) * 255.0 + 0.5);
	return found.a < 128.0 ? NOTHING : vec2(found.r, found.g * 256.0 + found.b);
}

vec4 seen(sampler2D picture, highp vec2 at) {
	return covered(at) ? vec4(disc_colour, 1.0) : texture(picture, at);
}

void fragment() {
	COLOR = seen(TEXTURE, UV);
	highp vec2 own = read(UV);
	const vec2 AROUND[4] = {vec2(0.0, -1.0), vec2(-1.0, 0.0), vec2(1.0, 0.0), vec2(0.0, 1.0)};
	for (int way = 0; way < 4; way++) {
		highp vec2 beside = UV + AROUND[way] / SCREEN;
		highp vec2 other = read(beside);
		if (own.x != other.x && own.y < other.y) {
			COLOR = mix(seen(TEXTURE, clamp(beside, vec2(0.0), vec2(1.0))), vec4(EDGE, 1.0), 0.5);
			break;
		}
	}
}
"""

static var _numbering: Dictionary = {} ## A number and how far it is told to, to the program that writes it.
static var _outline: Shader

var _numbers := SubViewport.new()
var _second := Gen4MapViewCamera.new()


func _init(nearest: float, farthest: float) -> void:
	super()
	_room.own_world_3d = false
	_room.world_3d = World3D.new()
	_numbers.world_3d = _room.world_3d
	_numbers.transparent_bg = true
	_numbers.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_numbers.size = Gen4Surface.SIZE
	_numbers.handle_input_locally = false
	_second.environment = null
	_numbers.add_child(_second)
	add_child(_numbers)
	camera.cull_mask = PAINTED
	_second.cull_mask = NUMBERED
	for each: Gen4MapViewCamera in [camera, _second]:
		each.near = nearest
		each.far = farthest
	if _outline == null:
		_outline = Shader.new()
		_outline.code = OUTLINE
	var paint := ShaderMaterial.new()
	paint.shader = _outline
	paint.set_shader_parameter(&"numbers", _numbers.get_texture())
	material = paint


func over(surface: Gen4Surface, priority: int) -> Gen4StarterView:
	z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(self)
	return self


func put(files: Gen4Files, member: int, movements: Array[int] = [], at: Vector3 = Vector3.ZERO, archive: StringName = ARCHIVE) -> Gen4ModelBody: ## Members of [param archive]: a model and what moves it.
	var out: Gen4ModelBody = add(files, archive, member, movements, at)
	out.place.position = at
	out.frame = 0
	for part: Gen4ModelBody.Part in out.parts:
		_number_part(out, part)
	out.pose(camera.basis)
	return out


func _number_part(body: Gen4ModelBody, part: Gen4ModelBody.Part) -> void: ## What is seen through leaves the number under it.
	var paint: ShaderMaterial = _atlas.more_materials()[NdsModelMesh.CUTOUT]
	paint.shader = _telling(paint.shader, part.number, camera.far)
	part.materials.append(paint)
	part.shapes.corners[NdsModelMesh.BLENDED] = PackedInt32Array()
	if part.shapes.is_empty():
		return
	var node := MeshInstance3D.new()
	node.mesh = part.shapes.mesh([paint, paint, paint] as Array[ShaderMaterial])
	node.custom_aabb = Gen4ModelBody.AROUND
	node.layers = NUMBERED
	body.place.add_child(node)


static func _telling(plain: Shader, number: int, farthest: float) -> Shader: ## [param plain], with a polygon number and a distance for a colour.
	var key := Vector2i(number, int(farthest))
	if not _numbering.has(key):
		var out := Shader.new()
		out.code = plain.code.replace(PAINT, NUMBER % [farthest, number] + PAINT)
		_numbering[key] = out
	return _numbering[key]


func look_down(angle: int, half_view: int, distance: float, target: Vector3) -> void: ## Angles as the games count them, 65536 to the turn.
	for each: Gen4MapViewCamera in [camera, _second]:
		each.set_half_view(half_view * Gen4MapViewCamera.TURN)
		each.distance = distance
		each.angles = Vector3(posmod(angle, 0x10000), 0, 0) * Gen4MapViewCamera.TURN
		each.jump(target)


func set_disc(pixels: PackedByteArray, side: int, colour: Color) -> void: ## A flat picture in front of all the models, with an outline as they have.
	(material as ShaderMaterial).set_shader_parameter(&"disc", ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_R8, pixels)))
	(material as ShaderMaterial).set_shader_parameter(&"disc_colour", Vector3(colour.r, colour.g, colour.b))


func show_disc(at: Vector2, size: float) -> void: ## [param size] 0 hides it.
	(material as ShaderMaterial).set_shader_parameter(&"disc_at", Vector3(at.x, at.y, size))


func flush() -> void:
	for body: Gen4ModelBody in bodies:
		if body.place.visible and (body.joints != null or body.model.faces_camera):
			body.pose(camera.basis)
	super()
	_numbers.size = _room.size
	_numbers.render_target_update_mode = SubViewport.UPDATE_ONCE
