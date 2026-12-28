class_name Gen5MusicalLights
extends Node2D

## The dark over a Musical's stage (`sta_act_light.c`), with a round hole where a light is.

const MOST: int = 5
const PRIORITY: int = 2
const DARK: float = 6.0 / 16.0
const DISC := Vector3i(10, 20, 23) ## Characters, cells and motions.
const LIMELIGHT_ABOVE: float = 32.0
const CODE: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D disc : filter_nearest;
uniform vec2 corners[5];
uniform int count = 0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	ivec2 size = textureSize(disc, 0);
	for (int light = 0; light < count; light++) {
		ivec2 spot = ivec2(floor(at)) - ivec2(corners[light]);
		if (spot.x >= 0 && spot.y >= 0 && spot.x < size.x && spot.y < size.y && texelFetch(disc, spot, 0).r > 0.0) {
			discard;
		}
	}
}
"""

static var _shader: Shader

var _corner: Vector2i


func _init(files: Gen4Files) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var cells: Gen4Cells = Gen4Cells.open(files, Gen5MusicalCast.ARCHIVE, DISC.x, DISC.y, DISC.z)
	_corner = cells.offset(0)
	var paint := ShaderMaterial.new()
	paint.shader = _shader
	paint.set_shader_parameter(&"disc", ImageTexture.create_from_image(cells.image(0)))
	material = paint
	z_index = Gen4Surface.plane(PRIORITY, 0)


func show_stage(stage: Gen5MusicalStage) -> void: ## In the limelight there is no other.
	if stage.lit == Gen5MusicalStage.NOBODY:
		show_spots(stage.lights.values(), stage.scroll)
	else:
		show_spots([stage.performers[stage.lit].at - Vector3(0.0, LIMELIGHT_ABOVE, 0.0)], stage.scroll)


func show_spots(spots: Array[Vector3], scroll: int) -> void:
	var corners := PackedVector2Array()
	for spot: Vector3 in spots:
		corners.append(Vector2(Vector2i(int(spot.x) - scroll, int(spot.y)) + _corner))
	corners.resize(MOST)
	(material as ShaderMaterial).set_shader_parameter(&"corners", corners)
	(material as ShaderMaterial).set_shader_parameter(&"count", spots.size())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), Color(0.0, 0.0, 0.0, DARK))
