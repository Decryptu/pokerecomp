class_name Gen5EvolutionPicture
extends MultiMeshInstance3D

## Draws [Gen5EvolutionPieces]: each square with its part of one form's still picture or of the other's, and one more for the rows that are still whole.

const DOTS: int = 96
const REST_TOPS: Array[int] = [ ## 4096ths of the picture above its middle, by the rows gone,
	0x800, 0x72B, 0x655, 0x555, 0x480, 0x3AB, 0x2AB, 0x1D5, 0x100, 0, -0xD5, -0x1AB, -0x2AB, -0x380, -0x455, -0x555, -0x62B, -0x700, -0x800,
]
const REST_DOTS: Array[int] = [0, 5, 10, 16, 21, 26, 32, 37, 42, 48, 53, 58, 64, 69, 74, 80, 85, 90, 96] ## and the dots.
const FLOATS: int = 16
const CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform highp sampler2D forms : filter_nearest, repeat_disable;
uniform int light;
varying flat highp vec4 area;
%s
void vertex() {
	area = INSTANCE_CUSTOM;
}

void fragment() {
	highp vec4 seen = texture(forms, area.xy + area.zw * UV);
	if (seen.a < 0.5) {
		discard;
	}
	highp vec3 colour = floor(seen.rgb * 31.0 + 0.5);
	colour = (light == 31 ? vec3(31.0) : colour + floor((31.0 - colour) * float(light) / 32.0)) / 31.0;
	ALBEDO = OUTPUT_IS_SRGB ? exact(colour) : linear(colour);
}
"""

static var _shader: Shader

var _numbers := PackedFloat32Array()


func _init(files_of: GameData, before: Dictionary, after: Dictionary) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE % NdsModelShader.EXACT
	var paint := ShaderMaterial.new()
	paint.shader = _shader
	paint.set_shader_parameter(&"forms", ImageTexture.create_from_image(_sheet(files_of, [before, after])))
	material_override = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = Gen5EvolutionPieces.COUNT + 1
	custom_aabb = NdsParticleView.EVERYWHERE
	_numbers.resize(multimesh.instance_count * FLOATS)


static func _sheet(data: GameData, mons: Array[Dictionary]) -> Image: ## Side by side.
	var out := Image.create_empty(DOTS * mons.size(), DOTS, false, Image.FORMAT_RGBA8)
	for number: int in mons.size():
		var still: Array = Gen5Pics.still(data, mons[number])
		var colours: PackedByteArray = still[1]
		var picture: Image = (still[0] as Gen4Cells).image(0)
		for y: int in mini(picture.get_height(), DOTS):
			for x: int in mini(picture.get_width(), DOTS):
				var index: int = picture.get_pixel(x, y).r8
				if index != 0:
					out.set_pixel(DOTS * number + x, y, Color8(colours[index * 4], colours[index * 4 + 1], colours[index * 4 + 2]))
	return out


func show_pieces(pieces: Gen5EvolutionPieces) -> void:
	material_override.set_shader_parameter(&"light", pieces.light)
	var shown: int = pieces.rows * Gen5EvolutionPieces.SIDE
	var part: float = 1.0 / Gen5EvolutionPieces.SIDE
	for index: int in shown:
		var column: int = index % Gen5EvolutionPieces.SIDE
		var row: int = index / Gen5EvolutionPieces.SIDE
		_put(index, pieces.places[index], Vector2.ONE * Gen5EvolutionPieces.SIZE,
			Rect2((column * part + pieces.changed[index]) / 2.0, row * part, part / 2.0, part))
	if pieces.rows < Gen5EvolutionPieces.SIDE:
		var top: float = REST_TOPS[pieces.rows] / 4096.0
		var from: float = float(REST_DOTS[pieces.rows]) / DOTS
		var middle := Vector3(0.0, (top - 0.5) / 2.0 * Gen5EvolutionPieces.WIDTH, 0.0)
		_put(shown, middle, Vector2(1.0, top + 0.5) * Gen5EvolutionPieces.WIDTH, Rect2(0.0, from, 0.5, 1.0 - from))
		shown += 1
	multimesh.visible_instance_count = shown
	multimesh.buffer = _numbers


func _put(index: int, at: Vector3, size: Vector2, area: Rect2) -> void:
	var first: int = index * FLOATS
	_numbers[first] = size.x
	_numbers[first + 3] = at.x
	_numbers[first + 5] = size.y
	_numbers[first + 7] = at.y
	_numbers[first + 10] = 1.0
	_numbers[first + 11] = at.z
	_numbers[first + 12] = area.position.x
	_numbers[first + 13] = area.position.y
	_numbers[first + 14] = area.size.x
	_numbers[first + 15] = area.size.y
