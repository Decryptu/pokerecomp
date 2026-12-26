class_name Gen4Palette
extends RefCounted

## Colour memory of one screen's backgrounds, sprites or a window of its own, and the texture every
## picture that indexes it is drawn through. Row 0 to 15 is a sixteen colour palette.

const ROW: int = 16
const WIDTH: int = 256
const INDEXED: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D colours : filter_nearest;
uniform int first = 0;

varying vec3 tint;

void vertex() {
	tint = COLOR.rgb;
}

void fragment() {
	int index = int(texture(TEXTURE, UV).r * 255.0 + 0.5);
	int at = index + first;
	COLOR.rgb = texelFetch(colours, ivec2(at % 256, at / 256), 0).rgb * tint;
	COLOR.a = index == 0 ? 0.0 : COLOR.a;
}
"""
const MIX: String = """
uniform sampler2D under : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 parts; // Sixteenths of a picture's own colours, and of what is under it.

vec3 five(vec3 colour) {
	return floor(colour * 31.0 + 0.5);
}

vec3 mixed(vec3 own, vec3 behind) { // In the display's five bits, which drop what is less than one.
	return min(floor((five(own) * parts.x + five(behind) * parts.y) / 16.0), vec3(31.0)) / 31.0;
}
"""
const MIXED: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D colours : filter_nearest;
uniform int first = 0;
""" + MIX + """

void fragment() {
	int index = int(texture(TEXTURE, UV).r * 255.0 + 0.5);
	int at = index + first;
	vec3 own = texelFetch(colours, ivec2(at % 256, at / 256), 0).rgb;
	COLOR = vec4(mixed(own, textureLod(under, SCREEN_UV, 0.0).rgb), index == 0 ? 0.0 : 1.0);
}
"""
const SOLID := Vector2i(16, 0)

static var _shader: Shader
static var _mixed: Shader

var bytes := PackedByteArray() ## RGBA8.
var texture: ImageTexture
var _dirty: bool = false
var _materials: Dictionary = {}


func _init(colours: int = WIDTH) -> void:
	bytes.resize(ceili(float(colours) / WIDTH) * WIDTH * 4)
	for at: int in range(3, bytes.size(), 4):
		bytes[at] = 255
	texture = ImageTexture.create_from_image(_image())


func _image() -> Image:
	return Image.create_from_data(WIDTH, bytes.size() / 4 / WIDTH, false, Image.FORMAT_RGBA8, bytes)


func put(colours: PackedByteArray, at: int = 0, count: int = -1, from: int = 0) -> void: ## Colours, not rows: [param at] here, [param from] in the source.
	var total: int = mini(colours.size() / 4 - from, bytes.size() / 4 - at)
	if count >= 0:
		total = mini(total, count)
	for index: int in total:
		bytes.encode_u32((at + index) * 4, colours.decode_u32((from + index) * 4))
	_dirty = true


func load(files: Gen4Files, archive: StringName, member: int, row: int = 0, rows: int = -1, from_row: int = 0) -> void:
	put(Nds2d.palette(files.unpacked(archive, member)), row * ROW, rows * ROW if rows >= 0 else -1, from_row * ROW)


func set_colour(index: int, colour: Color) -> void:
	bytes.encode_u32(index * 4, colour.to_abgr32())
	_dirty = true


static func colour_of(bits: int) -> Color: ## A hardware colour of three times five bits.
	return Color(float(bits & 31) / 31.0, float(bits >> 5 & 31) / 31.0, float(bits >> 10 & 31) / 31.0)


func colour(index: int) -> Color:
	return Color8(bytes[index * 4], bytes[index * 4 + 1], bytes[index * 4 + 2])


func blend(first: int, count: int, towards: Color, sixteenths: int, source: PackedByteArray) -> void: ## `BlendPalette` over [param source], the untouched bytes.
	for index: int in range(first * 4, (first + count) * 4):
		if index & 3 != 3:
			var from: int = source[index] >> 3
			var value: int = from + ((roundi(towards[index & 3] * 31.0) - from) * sixteenths >> 4)
			bytes[index] = value << 3 | value >> 2
	_dirty = true


func dim(first: int, count: int, sixteenths: int, source: PackedByteArray) -> void: ## `G2_SetBlendBrightness` below 0 over [param source], which cuts off what [method blend] keeps.
	for index: int in range(first * 4, (first + count) * 4):
		if index & 3 != 3:
			var value: int = source[index] >> 3
			value -= value * sixteenths >> 4
			bytes[index] = value << 3 | value >> 2
	_dirty = true


func flush() -> void: ## Sends what changed to the picture memory; once a step is enough.
	if _dirty:
		_dirty = false
		texture.update(_image())


func material(row: int = 0, parts: Vector2i = SOLID) -> ShaderMaterial: ## For an R8 texture of indices, 0 being clear. [param parts] as [member Gen4Sprite.parts].
	var key := Vector3i(row, parts.x, parts.y)
	if not _materials.has(key):
		var out := ShaderMaterial.new()
		out.shader = _shader_for(parts)
		out.set_shader_parameter(&"colours", texture)
		out.set_shader_parameter(&"first", row * ROW)
		if parts != SOLID:
			out.set_shader_parameter(&"parts", parts)
		_materials[key] = out
	return _materials[key]


static func _shader_for(parts: Vector2i) -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = INDEXED
		_mixed = Shader.new()
		_mixed.code = MIXED
	return _shader if parts == SOLID else _mixed
