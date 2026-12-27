class_name NdsEdgeLines
extends MeshInstance3D

## `G3X_EdgeMarking`: a line where a polygon stands in front of one of another number, one DS pixel wide and half seen, as it is
## with the hardware's smoothing on. What [NdsModelShader] draws opaque while its `marked` is on leaves the polygon number in
## the two bits of each channel that the DS has no use for; this sheet before the camera reads them once all of that is
## there, draws the lines and cleans the colours, and what is translucent comes over it. As on the hardware, a line lies on
## the near polygon's own pixels at its left and its top, and just beside it at its right and its bottom.
## Any other opaque material of such a scene has to write [method code] with [constant MARK], or it is taken for number 0
## or let alone: only pixels with [constant STENCIL] are looked at.

const DARK := Vector3i(4, 4, 4)
const ALL_DARK: Array[Vector3i] = [DARK] ## What nearly every scene has: this, or black first.
const BLACK_FIRST: Array[Vector3i] = [Vector3i.ZERO, DARK]
const COLOURS: int = 8
const NOTHING: int = 63 ## The number of what is empty, the hardware's clear plane.
const QUIET: int = 6 ## No model of the five games has it: number 0 cut out, which has its edges where there is no texel.
## No model has these either: what stands for the numbers up to 7 and for the others where a texture can be half clear. The
## hardware takes all of such a polygon for translucent and draws no line on it, only beside it, on all four sides.
const BESIDE := Vector2i(7, 31)
const STENCIL: int = 128
const MARKED: String = "stencil_mode write, %d" % STENCIL ## For the opaque materials of such a scene.
const MARK: String = """
highp vec3 numbered(highp vec3 colour, int number) { // Six bits of colour in each channel, then two of the number.
	return (floor(colour * 63.0 + 0.5) * 4.0 + vec3(ivec3(number >> 4, number >> 2, number) & ivec3(3))) / 255.0;
}
"""
const LOOKED_AT: String = ";\nstencil_mode read, compare_equal, %d" % STENCIL
const CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled%s;

const int NOTHING = 63;
const int QUIET = 6;
const ivec2 BESIDE = ivec2(7, 31);
const highp float CONTACT = 4.0; // The ground counts as so much further, as what stands on it has the edge where they meet.
const ivec2 AROUND[4] = {ivec2(-1, 0), ivec2(0, -1), ivec2(1, 0), ivec2(0, 1)};

uniform highp sampler2D drawn : hint_screen_texture, filter_nearest, repeat_disable;
uniform highp sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform highp vec3 edges[8]; // One for each eight numbers.
uniform highp float lines = 192.0;
%s
void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

highp ivec4 read(highp ivec2 at) {
	return ivec4(texelFetch(drawn, at, 0) * 255.0 + 0.5);
}

int marked(highp ivec4 seen) {
	return seen.a == 0 ? NOTHING : (seen.r & 3) << 4 | (seen.g & 3) << 2 | seen.b & 3;
}

bool beside(int number) {
	return number == BESIDE.x || number == BESIDE.y;
}

highp vec3 clean(highp ivec4 seen) {
	return vec3(seen.rgb >> ivec3(2)) / 63.0;
}

highp float far(highp ivec2 at, int number, highp mat4 back) {
	highp vec2 eye = (back * vec4(0.0, 0.0, texelFetch(depths, at, 0).r * 2.0 - 1.0, 1.0)).zw;
	return (number == 0 ? CONTACT : 0.0) - eye.x / eye.y;
}

void fragment() {
	highp ivec2 here = ivec2(FRAGCOORD.xy);
	highp ivec2 last = ivec2(VIEWPORT_SIZE) - 1;
	highp ivec4 own = read(here);
	int mine = marked(own);
	int wide = max(int(VIEWPORT_SIZE.y / lines + 0.5), 1);
	highp vec4 painted = vec4(clean(own), own.a == 0 ? 0.0 : 1.0);
	for (int way = 0; way < 4; way++) {
		highp ivec2 there = here + AROUND[way] * wide;
		if (there != clamp(there, ivec2(0), last)) {
			continue;
		}
		highp ivec4 other = read(there);
		int its = marked(other);
		if (other.a == 0 || its == mine || min(its, mine) == 0 && max(its, mine) == QUIET || beside(mine) || way > 1 && own.a != 0 && !beside(its)) {
			continue;
		}
		highp float near = far(here, mine, INV_PROJECTION_MATRIX);
		highp float beyond = far(there, its, INV_PROJECTION_MATRIX);
		int number = near < beyond ? mine : its;
		if (number == QUIET || way > 1 && number == mine) {
			continue;
		}
		highp vec3 line = mix(edges[number >> 3], fog_colour.rgb, fogged(min(near, beyond)));
		painted = own.a == 0 ? vec4(line, 0.5) : vec4(mix(near < beyond ? clean(other) : painted.rgb, line, 0.5), 1.0);
		break;
	}
	if (painted.a == 0.0) {
		discard;
	}
	ALBEDO = exact(painted.rgb);
	ALPHA = painted.a;
}
"""

static var _programs: Array[Shader] = [null, null]

var _paint := ShaderMaterial.new()
var _atlas: NdsModelAtlas


## [param bare]: over nothing, where the lines around the models are too.
func _init(atlas: NdsModelAtlas, colours: Array[Vector3i], bare: bool = false) -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	mesh = sheet
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	_paint.shader = program(bare)
	_paint.render_priority = Material.RENDER_PRIORITY_MIN
	material_override = _paint
	paint(colours)
	_atlas = atlas
	atlas.follow(_paint)
	mark(true)


static func program(bare: bool) -> Shader:
	if _programs[int(bare)] == null:
		var out := Shader.new()
		out.code = CODE % ["" if bare else LOOKED_AT, NdsModelShader.EXACT + NdsModelShader.FOG]
		_programs[int(bare)] = out
	return _programs[int(bare)]


## What a material's pixels say: its polygon number, [constant QUIET] or one of [constant BESIDE].
static func code(number: int, cut_out: bool, half_clear: bool = false) -> int:
	if number == 0:
		return QUIET if cut_out else 0
	return BESIDE[0 if number < COLOURS else 1] if half_clear else number


func mark(on: bool) -> void: ## `G3X_EdgeMarking`
	visible = on
	_atlas.set_parameter(&"marked", on)


## `G3X_SetEdgeColorTable`: one `GX_RGB` for each eight numbers, the last for all that are left.
func paint(colours: Array[Vector3i]) -> void:
	var edges := PackedVector3Array()
	for index: int in COLOURS:
		var five: Vector3i = colours[mini(index, colours.size() - 1)]
		edges.append(Vector3(five * 2 + five.mini(1)) / 63.0)
	_paint.set_shader_parameter(&"edges", edges)


func count_lines(lines: float) -> void: ## How many of the DS's the picture is high.
	_paint.set_shader_parameter(&"lines", lines)
