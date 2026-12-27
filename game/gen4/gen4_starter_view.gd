class_name Gen4StarterView
extends Gen4TitleView

## The models of the scenes in which the first Pokémon is chosen, as background 0 of a screen, with the hardware's lines.
## Each stands where the page puts its `place`, on the `frame` the page says.

const ARCHIVE: StringName = &"ev_pokeselect"
const DISC: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
%s;

uniform sampler2D disc : filter_nearest, repeat_disable;
uniform highp vec3 disc_at; // Its middle in pixels, and its size.
uniform vec3 inside;
%s
void vertex() {
	highp vec2 at = (disc_at.xy + (UV - 0.5) * vec2(textureSize(disc, 0)) * disc_at.z) / vec2(256.0, 192.0);
	POSITION = vec4(at.x * 2.0 - 1.0, 1.0 - at.y * 2.0, 0.999, 1.0);
}

void fragment() {
	if (texture(disc, UV).r == 0.0) {
		discard;
	}
	ALBEDO = exact(numbered(inside, 0));
}
"""

static var _program: Shader

var _disc: MeshInstance3D


func _init(nearest: float, farthest: float) -> void:
	super()
	camera.near = nearest
	camera.far = farthest
	outline(NdsEdgeLines.ALL_DARK)


static func program() -> Shader: ## Of the disc.
	if _program == null:
		_program = Shader.new()
		_program.code = DISC % [NdsEdgeLines.MARKED, NdsModelShader.EXACT + NdsEdgeLines.MARK]
	return _program


func over(surface: Gen4Surface, priority: int) -> Gen4StarterView:
	z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(self)
	return self


func put(files: Gen4Files, member: int, movements: Array[int] = [], at: Vector3 = Vector3.ZERO, archive: StringName = ARCHIVE) -> Gen4ModelBody: ## Members of [param archive]: a model and what moves it.
	var out: Gen4ModelBody = add(files, archive, member, movements, at)
	out.place.position = at
	out.frame = 0
	out.pose(camera.basis)
	return out


func look_down(angle: int, half_view: int, distance: float, target: Vector3) -> void: ## Angles as the games count them, 65536 to the turn.
	camera.set_half_view(half_view * Gen4MapViewCamera.TURN)
	camera.distance = distance
	camera.angles = Vector3(posmod(angle, 0x10000), 0, 0) * Gen4MapViewCamera.TURN
	camera.jump(target)


func set_disc(pixels: PackedByteArray, side: int, colour: Color) -> void: ## A flat picture in front of all the models, with a line around it as they have.
	var paint := ShaderMaterial.new()
	paint.shader = program()
	paint.set_shader_parameter(&"disc", ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_R8, pixels)))
	paint.set_shader_parameter(&"inside", Vector3(colour.r, colour.g, colour.b))
	_disc = MeshInstance3D.new()
	_disc.mesh = QuadMesh.new()
	_disc.material_override = paint
	_disc.custom_aabb = Gen4ModelBody.AROUND
	_disc.visible = false
	_room.add_child(_disc)


func show_disc(at: Vector2, size: float) -> void: ## [param size] 0 hides it.
	_disc.visible = size > 0.0
	(_disc.material_override as ShaderMaterial).set_shader_parameter(&"disc_at", Vector3(at.x, at.y, size))


func flush() -> void:
	for body: Gen4ModelBody in bodies:
		if body.place.visible and (body.joints != null or body.model.faces_camera):
			body.pose(camera.basis)
	super()
