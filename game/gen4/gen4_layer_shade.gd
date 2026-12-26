class_name Gen4LayerShade
extends RefCounted

## `G2_SetBlendAlpha` between two backgrounds with nothing left of the second: the first is darker wherever the
## second is under it, and whole everywhere else.

const UNIFORMS: String = "varying vec2 at;"
const UNDER: String = """varying vec2 at;
uniform sampler2D under_tiles : filter_nearest;
uniform sampler2D under_map : filter_nearest;
uniform ivec2 under_scroll = ivec2(0);
uniform ivec2 under_area = ivec2(0);
uniform float part;

bool covers(ivec2 spot) {
	ivec2 whole = under_area * 8;
	if (whole.x == 0) {
		return false;
	}
	spot = (((spot + under_scroll) % whole) + whole) % whole;
	vec4 entry = texelFetch(under_map, spot / 8, 0);
	int high = int(entry.g * 255.0 + 0.5);
	int tile = int(entry.r * 255.0 + 0.5) + (high & 3) * 256;
	ivec2 inside = spot % 8;
	inside.x = (high & 4) != 0 ? 7 - inside.x : inside.x;
	inside.y = (high & 8) != 0 ? 7 - inside.y : inside.y;
	return texelFetch(under_tiles, ivec2(tile % 32, tile / 32) * 8 + inside, 0).r > 0.0;
}"""
const DARKER: String = "COLOR.rgb = covers(ivec2(floor(at))) ? floor(floor(COLOR.rgb * 31.0 + 0.5) * part) / 31.0 : COLOR.rgb;\n\t" ## In the console's 32 shades.
const ALPHA: String = "COLOR.a = index == 0 ? 0.0 : COLOR.a;"

static var _shader: Shader

var _over: Gen4Layer
var _under: Gen4Layer


func _init(over: Gen4Layer, under: Gen4Layer, sixteenths: int) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = Gen4Layer.SHADER.replace(UNIFORMS, UNDER).replace(ALPHA, DARKER + ALPHA)
	_over = over
	_under = under
	(over.material as ShaderMaterial).shader = _shader
	(over.material as ShaderMaterial).set_shader_parameter(&"part", sixteenths / 16.0)


func follow() -> void: ## Every step: where the second is now.
	_under.flush()
	var from: ShaderMaterial = _under.material
	var to: ShaderMaterial = _over.material
	for name: StringName in [&"tiles", &"map"]:
		to.set_shader_parameter("under_%s" % name, from.get_shader_parameter(name))
	to.set_shader_parameter(&"under_scroll", _under.scroll)
	to.set_shader_parameter(&"under_area", _under.size)
