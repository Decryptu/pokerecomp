class_name Gen4Afterimage
extends RefCounted

## What a scene leaves behind as it moves: each picture is mixed with the one shown before it, in the display's five bits,
## as `GX_SetCapture` does into the bank the screen is read from. Two pictures take turns, each made from the other.

const MIX: String = """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D fresh : filter_nearest;
uniform sampler2D past : filter_nearest;
uniform vec2 parts;

vec3 five(vec3 colour) {
	return floor(colour * 31.0 + 0.5);
}

void fragment() {
	COLOR = vec4(min(floor((five(texture(fresh, UV).rgb) * parts.x + five(texture(past, UV).rgb) * parts.y) / 16.0), vec3(31.0)) / 31.0, 1.0);
}
"""
const WHOLE := Vector2(16, 0)

static var _shader: Shader

var _rooms: Array[SubViewport] = []
var _paints: Array[ShaderMaterial] = []
var _parts: Vector2
var _source: SubViewport
var _turn: int = -1


## [param source] is what is drawn; [param parts] are the sixteenths of the new picture and of the one before.
func _init(host: Node, source: SubViewport, parts: Vector2i) -> void:
	_parts = parts
	_source = source
	for index: int in 2:
		_rooms.append(_room())
	host.remove_child(source)
	_rooms[1].add_child(source) ## A viewport is drawn after those inside it.
	_rooms[0].add_child(_rooms[1])
	host.add_child(_rooms[0])
	for index: int in 2:
		_paints[index].set_shader_parameter(&"fresh", source.get_texture())
		_paints[index].set_shader_parameter(&"past", _rooms[1 - index].get_texture())


static func mixer() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = MIX
	return _shader


func _room() -> SubViewport:
	var out := SubViewport.new()
	out.render_target_update_mode = SubViewport.UPDATE_DISABLED
	out.handle_input_locally = false
	out.size = Gen4Surface.SIZE
	var paint := ShaderMaterial.new()
	paint.shader = mixer()
	_paints.append(paint)
	var sheet := ColorRect.new()
	sheet.material = paint
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.add_child(sheet)
	return out


func mix(size: Vector2i) -> void: ## Once a step. The first picture is kept whole.
	var first: bool = _turn < 0
	_turn = 1 - maxi(_turn, 0)
	for room: SubViewport in _rooms:
		room.size = size
	_paints[_turn].set_shader_parameter(&"parts", WHOLE if first else _parts)
	_rooms[_turn].render_target_update_mode = SubViewport.UPDATE_ONCE


func picture() -> Texture2D:
	return _rooms[maxi(_turn, 0)].get_texture()


func close() -> void: ## What is drawn goes back to its host.
	var host: Node = _rooms[0].get_parent()
	_rooms[1].remove_child(_source)
	host.add_child(_source)
	host.remove_child(_rooms[0])
	_rooms[0].queue_free()
