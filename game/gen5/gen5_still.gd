class_name Gen5Still
extends SubViewport

## A screen's picture as it was last shown, kept while the screen goes on (`GX_SetCapture`): in the display's five bits, and without the brightness it
## had been given.

const COPY: String = """
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D shown : filter_nearest, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float veil = 0.0;
uniform float share = 1.0;

void fragment() {
	vec3 seen = (texture(shown, part.xy + UV * part.zw).rgb - max(veil, 0.0)) / (1.0 - abs(veil));
	COLOR = vec4(floor(floor(clamp(seen, vec3(0.0), vec3(1.0)) * 31.0 + 0.5) * share) / 31.0, 1.0);
}
"""

static var _program: Shader


func _init() -> void:
	disable_3d = true
	handle_input_locally = false
	size = Gen4Surface.SIZE
	render_target_update_mode = UPDATE_DISABLED


static func of(surface: Gen4Surface, dim: bool = false) -> Gen5Still: ## A child of [param surface], for as long as it is wanted; [param dim] halves its light.
	var out := Gen5Still.new()
	surface.add_child(out)
	if surface.is_inside_tree(): # Nobody is shown it otherwise.
		out._take(surface, 0.5 if dim else 1.0)
	return out


func _take(surface: Gen4Surface, share: float) -> void:
	if _program == null:
		_program = Shader.new()
		_program.code = COPY
	var spread: Transform2D = surface.get_global_transform_with_canvas()
	var whole: Vector2 = surface.get_viewport().get_visible_rect().size
	size = Gen4Surface.SIZE * maxi(roundi(spread.get_scale().x), 1)
	var paint := ShaderMaterial.new()
	paint.shader = _program
	paint.set_shader_parameter(&"shown", surface.get_viewport().get_texture())
	paint.set_shader_parameter(&"part", Vector4(spread.origin.x / whole.x, spread.origin.y / whole.y,
			Gen4Surface.SIZE.x * spread.get_scale().x / whole.x, Gen4Surface.SIZE.y * spread.get_scale().y / whole.y))
	paint.set_shader_parameter(&"veil", surface.drawn_brightness / float(Gen4Page.WHITE))
	paint.set_shader_parameter(&"share", share)
	var sheet := ColorRect.new()
	sheet.material = paint
	sheet.size = size
	add_child(sheet)
	render_target_update_mode = UPDATE_ONCE
