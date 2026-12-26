class_name Gen4PoketchMosaic
extends Node2D
## The mosaic of the watch's screen (`G2S_SetBGMosaicSize`, `G2S_SetOBJMosaicSize`): laid over an application's
## background and sprites, under the cover, it shows the first pixel of every square in the whole of it.

const CODE: String = """
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D now : hint_screen_texture, filter_nearest, repeat_disable;
uniform float side = 1.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 pixel = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
	vec2 from = floor(at / side) * side + 0.5;
	COLOR = vec4(texture(now, SCREEN_UV + (from - at) * pixel).rgb, 1.0);
}
"""

static var _program: Shader

var grain: int = 0: ## Pixels more than one that a square measures.
	set(value):
		grain = value
		visible = grain > 0
		(material as ShaderMaterial).set_shader_parameter(&"side", grain + 1.0)


func _init() -> void:
	if _program == null:
		_program = Shader.new()
		_program.code = CODE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = _program
	z_index = Gen4Surface.plane(Gen4PoketchApp.SPRITES, 0) + Gen4Surface.SPRITES + Gen4Surface.NEAREST + 1
	visible = false


func _draw() -> void:
	draw_rect(Rect2(Gen4PoketchApp.TILES.position * Nds2d.TILE, Gen4PoketchApp.TILES.size * Nds2d.TILE), Color.WHITE)
