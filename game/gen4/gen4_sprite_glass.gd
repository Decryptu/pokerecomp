class_name Gen4SpriteGlass
extends CanvasGroup
## Sprites of one priority that show through (`GX_OAM_MODE_XLU`): each hides the ones behind it all the same, and what
## is left to see of them together is mixed with the backgrounds.

const CODE: String = """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D drawn : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 parts;

void fragment() {
	vec4 colour = textureLod(drawn, SCREEN_UV, 0.0);
	COLOR = vec4(colour.rgb * parts.x, colour.a * (1.0 - parts.y));
}
"""

static var _shader: Shader

var _surface: Gen4Surface


func _init(surface: Gen4Surface, priority: int, own: int, under: int) -> void: ## In sixteenths, as [method Gen4Layer.add_up].
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var mixed := ShaderMaterial.new()
	mixed.shader = _shader
	mixed.set_shader_parameter(&"parts", Vector2(own, under) / Gen4Layer.WHOLE)
	material = mixed
	_surface = surface
	z_index = Gen4Surface.depth(priority, 0)
	surface.add_child(self)


func add(cells: Gen4Cells, sequence: int, at: Vector2i) -> Gen4Sprite: ## Behind all that are there.
	var out: Gen4Sprite = _surface.sprite(cells, sequence, at)
	out.reparent(self, false)
	move_child(out, 0)
	out.z_index = 0
	return out


func step() -> void:
	for sprite: Gen4Sprite in get_children():
		sprite.step()
