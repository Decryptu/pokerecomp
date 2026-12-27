class_name Gen4TransitionLens
extends Node2D

## What is behind a screen's sprites, its 3D scene included, seen through the tricks a battle
## begins with: every line moved on its own (`REG_BG0HOFS` rewritten at each H-blank), or the
## picture blended into the one before (`GX_SetCapture`). It reads what the viewport already holds
## of this frame, so neither the scene nor the display has to know of it.

const CODE: String = """
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D now : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D before : filter_nearest, repeat_disable;
uniform int shifts[192];
uniform ivec2 weights = ivec2(16, 0);
uniform float veil = 0.0; // The brightness laid over the picture before, which is no part of it.
varying vec2 at;

void vertex() {
	at = VERTEX;
}

ivec3 whole(vec3 colour) {
	return ivec3(colour * 31.0 + 0.5);
}

void fragment() {
	int shift = shifts[clamp(int(at.y), 0, 191)];
	float from = at.x + float(shift);
	vec3 seen = from < 0.0 || from >= 256.0 ? vec3(0.0) : texture(now, SCREEN_UV + vec2(float(shift) / 256.0, 0.0)).rgb;
	if (weights.y > 0) {
		vec3 old = texture(before, SCREEN_UV).rgb;
		old = abs(veil) < 1.0 ? clamp((old - max(veil, 0.0)) / (1.0 - abs(veil)), 0.0, 1.0) : seen;
		ivec3 mixed = (whole(seen) * weights.x + whole(old) * weights.y + 8) / 16;
		seen = vec3(min(mixed, ivec3(31))) / 31.0;
	}
	COLOR = vec4(seen, 1.0);
}
"""
const LINES: int = Gen4Surface.SIZE.y

static var _program: Shader

var _memory: SubViewport ## A copy of the screen, a frame old when the lens is drawn: it is rendered first.
var _kept: bool = false
var _taken: bool = false
var _veil: int = 0


func _init() -> void:
	if _program == null:
		_program = Shader.new()
		_program.code = CODE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = _program
	z_index = Gen4Surface.plane(0, 0) + Gen4Surface.SPRITES - 10
	visible = false
	straighten()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), Color.WHITE)


func shift(lines: PackedInt32Array) -> void: ## How far left of its place each line is shown from; black comes in from the sides.
	visible = true
	(material as ShaderMaterial).set_shader_parameter(&"shifts", lines)


func straighten() -> void:
	var none := PackedInt32Array()
	none.resize(LINES)
	(material as ShaderMaterial).set_shader_parameter(&"shifts", none)


func blend(fresh: int, old: int) -> void: ## In sixteenths. More than sixteen in all grows ever brighter, as the hardware's sum does.
	visible = true
	if _memory == null:
		_remember()
	(material as ShaderMaterial).set_shader_parameter(&"weights", Vector2i(fresh, old))


func keep() -> void: ## Takes the picture that is on the screen now, for [method show_kept].
	_remember()
	_kept = true


func show_kept(part: int) -> void: ## [param part] sixteenths of its light, in place of what is behind.
	blend(0, part)


func _remember() -> void:
	if not is_inside_tree(): # Nobody is shown it.
		return
	_memory = SubViewport.new()
	_memory.disable_3d = true
	_memory.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var copy := TextureRect.new()
	copy.texture = get_viewport().get_texture()
	copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_memory.add_child(copy)
	add_child(_memory)
	(material as ShaderMaterial).set_shader_parameter(&"before", _memory.get_texture())


func flush() -> void:
	if _memory == null or _kept and _taken:
		return
	_taken = true
	_memory.size = (get_viewport() as SubViewport).size if get_viewport() is SubViewport else Vector2i(get_viewport().get_visible_rect().size)
	_memory.render_target_update_mode = SubViewport.UPDATE_ONCE
	(material as ShaderMaterial).set_shader_parameter(&"veil", _veil / 16.0)
	_veil = (get_parent() as Gen4Surface).brightness
