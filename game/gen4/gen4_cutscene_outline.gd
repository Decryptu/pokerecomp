class_name Gen4CutsceneOutline
extends RefCounted

## `G3X_EdgeMarking` over the models of a [Gen4CutsceneView]: where a solid polygon meets one of another number that is
## further away, a line of the colour its number has, half seen because the hardware's smoothing is on. What is cut out or
## seen through has no lines of its own.

const PLAIN: String = "	ALBEDO = OUTPUT_IS_SRGB ? mixed : linear(mixed);"
const NUMBERED: String = """	highp float whole = floor(clamp(depth / 2048.0, 0.0, 1.0) * 65535.0);
	mixed = vec3(float(number), floor(whole / 256.0), mod(whole, 256.0)) / 255.0;
	ALBEDO = OUTPUT_IS_SRGB ? mixed : linear(mixed);"""
const FIRST: String = "uniform highp sampler2D atlas"
const LINES: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D numbers : filter_nearest, repeat_disable;
uniform vec3 edges[8];

highp vec2 read(highp vec2 at) { // A polygon's number, 64 more if it has no lines, and how far it is.
	highp vec4 found = floor(texture(numbers, at) * 255.0 + 0.5);
	return found.a < 128.0 ? vec2(63.0, 65536.0) : vec2(found.r, found.g * 256.0 + found.b);
}

void fragment() {
	highp vec2 own = read(UV);
	COLOR = vec4(0.0);
	const vec2 AROUND[4] = {vec2(0.0, -1.0), vec2(-1.0, 0.0), vec2(1.0, 0.0), vec2(0.0, 1.0)};
	for (int way = 0; way < 4 && own.x < 63.0; way++) {
		highp vec2 other = read(UV + AROUND[way] / vec2(256.0, 192.0));
		if (own.x != mod(other.x, 64.0) && own.y < other.y) {
			COLOR = vec4(edges[int(own.x) / 8], 0.5);
		}
	}
}
"""
const LAYER: int = 2 ## Of the models drawn as numbers.
const SEEN_THROUGH: int = 64

static var _programs: Dictionary[Shader, Shader] = {}
static var _lines: Shader

var camera := Gen4MapViewCamera.new()
var _room := SubViewport.new()


func _init(over: SubViewport, edges: Array[Color]) -> void: ## [param edges]: a colour for each eight numbers.
	_room.transparent_bg = true
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_room.handle_input_locally = false
	camera.environment = null
	camera.cull_mask = LAYER
	_room.add_child(camera)
	over.add_child(_room)
	if _lines == null:
		_lines = Shader.new()
		_lines.code = LINES
	var paint := ShaderMaterial.new()
	paint.shader = _lines
	paint.set_shader_parameter(&"numbers", _room.get_texture())
	paint.set_shader_parameter(&"edges", PackedColorArray(edges))
	var sheet := ColorRect.new()
	sheet.material = paint
	sheet.size = Gen4Surface.SIZE
	over.add_child(sheet)


## The solid and the cut out of [param part] once more, as numbers; [param made] are its own materials, which move with it.
func add(part: Gen4ModelBody.Part, place: Node3D, made: Array[ShaderMaterial]) -> void:
	var shapes := NdsModelMesh.new()
	for kind: int in [NdsModelMesh.SOLID, NdsModelMesh.CUTOUT]:
		made[kind].shader = _program(part.materials[kind].shader)
		made[kind].set_shader_parameter(&"number", part.number + (0 if kind == NdsModelMesh.SOLID else SEEN_THROUGH))
		shapes.places[kind] = part.shapes.places[kind]
		shapes.texels[kind] = part.shapes.texels[kind]
		shapes.shades[kind] = part.shapes.shades[kind]
		shapes.corners[kind] = part.shapes.corners[kind]
		shapes.joints[kind] = part.shapes.joints[kind]
	var node := MeshInstance3D.new()
	node.mesh = shapes.mesh(made)
	node.custom_aabb = Gen4ModelBody.AROUND
	node.layers = LAYER
	place.add_child(node)
	part.materials.append_array(made)


static func _program(plain: Shader) -> Shader:
	if not _programs.has(plain):
		var out := Shader.new()
		out.code = plain.code.replace(PLAIN, NUMBERED).replace(FIRST, "uniform int number = 0;\n" + FIRST)
		_programs[plain] = out
	return _programs[plain]


func draw(size: Vector2i) -> void:
	_room.size = size
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
