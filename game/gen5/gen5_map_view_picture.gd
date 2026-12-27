class_name Gen5MapViewPicture
extends MeshInstance3D
## What was last seen of a place, over the next one until it has faded away (`FieldTransition`'s cross-fade).

const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D picture : filter_nearest, repeat_disable;
uniform highp float whole = 1.0;
%s
void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

void fragment() {
	ALBEDO = exact(texture(picture, SCREEN_UV).rgb);
	ALPHA = whole;
}
"""

static var _shader: Shader

var _paint := ShaderMaterial.new()
var _frames: int = 0
var _left: int = -1


func _init(seen: Image) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER % NdsModelShader.EXACT
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 2.0
	mesh = sheet
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	_paint.shader = _shader
	_paint.render_priority = Material.RENDER_PRIORITY_MAX
	_paint.set_shader_parameter(&"picture", ImageTexture.create_from_image(seen))
	material_override = _paint


func dissolve(frames: int) -> void:
	_frames = frames
	_left = frames


func step() -> bool: ## False once nothing of it is left.
	if _left > 0:
		_left -= 1
		_paint.set_shader_parameter(&"whole", float(_left) / _frames)
	return _left != 0
