class_name NdsModelShader
extends RefCounted

## The DS geometry and rendering engines as one small program. A vertex brings a material row, its texel and either a normal, lit here by up to four
## lights the way `NORMAL` does, or a colour. A pixel is two lookups, the texel's byte then its colour, modulated in six bits: the DS widens a five
## bit channel to twice itself plus one, and leaves zero alone. It winds a front face the other way round, hence `cull_front`. The `lamps` are cards
## or cones that take the fog off what is behind them, see [Gen4MapViewDark].

## What `ALBEDO` has to be for a colour to reach the picture as it is. The Compatibility renderer takes every one to linear
## light and back by two approximations (`srgb_to_linear` and `linear_to_srgb` of its `scene.glsl`), which leave a dark one
## up to seven levels of 255 darker; this is right to a twentieth of a level.
const EXACT: String = """
highp vec3 exact(highp vec3 colour) {
	return colour + 0.0269 * exp2(-13.4084 * colour) + colour * (1.0 - colour) * (colour * (colour * 0.0274 - 0.0061) - 0.0092);
}

highp vec3 linear(highp vec3 colour) {
	return mix(pow((colour + 0.055) / 1.055, vec3(2.4)), colour / 12.92, vec3(lessThan(colour, vec3(0.04045))));
}
"""
## How much of the fog there is so far from the camera; none beyond the lamps' reach is known here.
const FOG: String = """
uniform highp vec4 fog_colour = vec4(0.0);
uniform highp vec2 fog_range = vec2(0.0);
uniform highp vec3 fog_depth = vec3(0.0);
uniform highp float fog_table[33];

highp float fogged(highp float depth) {
	if (fog_range.y <= 0.0) {
		return 0.0;
	}
	highp float step = clamp((fog_depth.x + fog_depth.y / depth + fog_depth.z * depth - fog_range.x) / fog_range.y, 0.0, 32.0);
	int entry = int(step);
	return mix(fog_table[entry], fog_table[min(entry + 1, 32)], fract(step)) * fog_colour.a;
}
"""
const CODE: String = """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled%s;

uniform highp sampler2D atlas : filter_nearest, repeat_disable;
uniform highp sampler2D palettes : filter_nearest, repeat_disable;
uniform highp sampler2D rows : filter_nearest, repeat_disable;
uniform highp vec3 light_ways[4];
uniform highp vec2 stretch = vec2(1.0);
uniform highp vec3 light_colours[4];
uniform bool marked = false;
uniform int lamps = 0;
uniform highp vec4 tint = vec4(0.0);
uniform highp vec4 lamp_rows[24];
uniform highp float lamp_tip = -1.0;
#ifdef JOINTED
uniform highp vec4 bones[192];
#endif
#ifdef NEARER
uniform highp float nearer = 4.0;
uniform bool faces = false;
uniform bool steady = false;
#endif

%s
varying flat highp ivec4 area;
varying flat highp ivec3 style;
varying flat highp float solid;
varying highp vec2 texel;
varying highp float depth;
varying highp vec3 shade;

highp vec3 lit(highp vec3 normal, highp vec3 sight, int row, int mask) {
	highp vec3 diffuse = texelFetch(rows, ivec2(4, row), 0).rgb;
	highp vec3 ambient = texelFetch(rows, ivec2(5, row), 0).rgb;
	highp vec3 specular = texelFetch(rows, ivec2(6, row), 0).rgb;
	highp vec3 sum = texelFetch(rows, ivec2(7, row), 0).rgb;
	for (int index = 0; index < 4; index++) {
		if ((mask >> index & 1) != 0) {
			highp float level = clamp(-dot(light_ways[index], normal), 0.0, 1.0);
			highp float shine = max(-dot(normalize(light_ways[index] + sight + vec3(1e-6)), normal), 0.0);
			shine = clamp(2.0 * shine * shine - 1.0, 0.0, 1.0);
			highp vec3 light = light_colours[index] / 32.0;
			sum += floor(light * diffuse * level + 0.001) + floor(light * specular * shine + 0.001) + floor(light * ambient + 0.001);
		}
	}
	return min(sum, vec3(31.0));
}

highp vec3 widened(highp vec3 five) {
	return five * 2.0 + min(five, vec3(1.0));
}

void vertex() {
	int code = int(CUSTOM0.w + 0.5);
	int row = code >> 1;
	highp vec4 first = texelFetch(rows, ivec2(0, row), 0);
	highp vec4 second = texelFetch(rows, ivec2(1, row), 0);
	highp vec4 turn = texelFetch(rows, ivec2(2, row), 0);
	highp vec4 shift = texelFetch(rows, ivec2(3, row), 0);
	area = ivec4(first + 0.5);
	style = ivec3(second.xyw + 0.5);
	solid = second.z;
	texel = (turn.xy * UV.x + turn.zw * UV.y) / 16.0 + shift.xy;
	highp vec3 normal = CUSTOM0.xyz;
#ifdef JOINTED
	int bone = int(UV2.x + 0.5) * 3;
	highp vec4 point = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bones[bone], point), dot(bones[bone + 1], point), dot(bones[bone + 2], point));
	highp vec3 across = vec3(bones[bone].x, bones[bone + 1].x, bones[bone + 2].x);
	highp vec3 up = vec3(bones[bone].y, bones[bone + 1].y, bones[bone + 2].y);
	highp vec3 toward = vec3(bones[bone].z, bones[bone + 1].z, bones[bone + 2].z);
	if ((code & 1) != 0) {
		normal = normalize(across + vec3(1e-9)) * normal.x + normalize(up + vec3(1e-9)) * normal.y + normalize(toward + vec3(1e-9)) * normal.z;
	}
#endif
	if ((style.y & 16) != 0) {
		highp vec4 place = MODEL_MATRIX * vec4(VERTEX, 1.0);
		texel = vec2(dot(turn, place), dot(shift, place));
	}
	highp vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
#ifdef NEARER
	if (faces) {
		seen = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0) + vec4(mat3(MODEL_MATRIX) * VERTEX, 0.0);
		normal = steady ? normal : mat3(INV_VIEW_MATRIX) * normal;
	}
#endif
	seen.xy *= stretch;
	POSITION = PROJECTION_MATRIX * seen;
#ifdef NEARER
	POSITION.z = (PROJECTION_MATRIX * (seen + vec4(0.0, 0.0, nearer, 0.0))).z;
#endif
#ifdef BENEATH
	POSITION.z = POSITION.w * -0.99999;
#endif
	if ((code & 1) != 0) {
		normal = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)) * normal;
		shade = widened(lit(normal, -INV_VIEW_MATRIX[2].xyz, row, style.z & 15));
	} else {
		shade = widened(CUSTOM0.x < 0.0 ? texelFetch(rows, ivec2(4, row), 0).rgb : CUSTOM0.xyz);
	}
	depth = -seen.z;
#ifdef OVER
	depth = PROJECTION_MATRIX[2].w == 0.0 ? depth - nearer : depth / (1.0 + nearer * PROJECTION_MATRIX[2].z / PROJECTION_MATRIX[3].z);
#endif
}

bool through_card(highp vec3 from, highp vec3 way) {
	highp float part = -from.z / way.z;
	return part > 0.0 && part < 1.0 && all(lessThan(abs(from.xy + way.xy * part), vec2(1.0)));
}

bool through_cone(highp vec3 from, highp vec3 way) {
	highp vec2 ends = vec2(-from.y, 1.0 - from.y) / (way.y + 1e-9);
	highp float first = clamp(min(ends.x, ends.y), 0.0, 1.0);
	highp float last = clamp(max(ends.x, ends.y), 0.0, 1.0);
	highp vec2 wide = vec2(1.0 + (lamp_tip - 1.0) * from.y, (lamp_tip - 1.0) * way.y);
	highp vec3 terms = vec3(dot(way.xz, way.xz), dot(from.xz, way.xz), dot(from.xz, from.xz)) - wide.yxx * wide.yyx;
	highp vec3 at = vec3(first, terms.x > 0.0 ? clamp(-terms.y / terms.x, first, last) : last, last);
	return first < last && any(lessThan((terms.x * at + 2.0 * terms.y) * at + terms.z, vec3(0.0)));
}

highp vec3 beside_lamp(int row, highp vec4 place) {
	return vec3(dot(lamp_rows[row], place), dot(lamp_rows[row + 1], place), dot(lamp_rows[row + 2], place));
}

bool lamplit(highp vec3 eye, highp vec3 here) {
	for (int row = 0; row < lamps * 3; row += 3) {
		highp vec3 from = beside_lamp(row, vec4(eye, 1.0));
		highp vec3 way = beside_lamp(row, vec4(here, 1.0)) - from;
		if (lamp_tip < 0.0 ? through_card(from, way) : through_cone(from, way)) {
			return true;
		}
	}
	return false;
}

void fragment() {
	highp ivec2 at = ivec2(floor(texel));
	highp ivec2 last = area.zw - 1;
	highp ivec2 inside = at & last;
	if ((style.y & 4) != 0 && (at.x & area.z) != 0) {
		inside.x = last.x - inside.x;
	}
	if ((style.y & 8) != 0 && (at.y & area.w) != 0) {
		inside.y = last.y - inside.y;
	}
	if ((style.y & 1) == 0) {
		inside.x = clamp(at.x, 0, last.x);
	}
	if ((style.y & 2) == 0) {
		inside.y = clamp(at.y, 0, last.y);
	}
	int value = int(texelFetch(atlas, area.xy + inside, 0).r * 255.0 + 0.5);
	highp vec4 colour = texelFetch(palettes, ivec2(value, style.x), 0);
#ifdef CUTOUT
	if (colour.a < 0.99) {
		discard;
	}
#endif
#ifdef BLENDED
	highp float cover = colour.a * solid;
	if (cover < 0.002 || cover > 0.99) {
		discard;
	}
	ALPHA = cover;
#endif
	highp vec3 five = floor(colour.rgb * 31.0 + 0.5);
	five += floor((tint.rgb - five) * tint.a);
	highp vec3 mixed = floor(((widened(five) + 1.0) * (floor(shade + 0.01) + 1.0) - 1.0) / 64.0) / 63.0;
	if (fog_range.y > 0.0 && (style.z & 16) != 0) {
		highp float amount = fogged(depth);
		if (lamps > 0 && lamplit(INV_VIEW_MATRIX[3].xyz, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
#ifdef BLENDED
			if (style.z >> 5 == 0 || style.z >> 5 == QUIET) { // The lamps' own number: they are not blended over it.
				ALPHA = 1.0 - (1.0 - cover) * (1.0 - amount);
			} else
#endif
			amount = 0.0;
		}
		mixed = mix(mixed, fog_colour.rgb, amount);
	}
#ifndef BLENDED
	if (marked) {
		mixed = numbered(mixed, style.z >> 5);
	}
#endif
	ALBEDO = OUTPUT_IS_SRGB ? exact(mixed) : linear(mixed);
#ifdef BENEATH
	ALPHA = 1.0;
#endif
}
"""
## The DS never blends a polygon over another translucent one of the same number, so shadows that
## meet stay even. Scenery has number 0 throughout, and what is drawn [code]nearer[/code] another one.
const ONCE: String = "stencil_mode read, write, compare_not_equal, %d"
const WAYS: Array[String] = ["", "#define CUTOUT\n", "#define BLENDED\n#define QUIET %d\n" % NdsEdgeLines.QUIET]

const CAST: int = 16 ## Beside a material's wrap: its texel comes from the place in the world.
const BENEATH: int = 16 ## Among the numbers of the programs.

static var _made: Dictionary = {}


## The fog looks at the depth a pixel was drawn with. What is blended leaves the one of the ground behind it.
static func program(kind: int, jointed: bool = false, nearer: bool = false) -> Shader:
	var key: int = kind | (4 if jointed else 0) | (8 if nearer else 0)
	if not _made.has(key):
		var out := Shader.new()
		var modes: String = ", depth_draw_never, blend_mix;\n" + ONCE % (2 if nearer else 1) if kind == NdsModelMesh.BLENDED else ";\n" + NdsEdgeLines.MARKED
		var ways: String = WAYS[kind] + ("#define JOINTED\n" if jointed else "") + ("#define NEARER\n" if nearer else "") + ("#define OVER\n" if nearer and kind != NdsModelMesh.BLENDED else "")
		out.code = (CODE % [modes, EXACT + FOG + NdsEdgeLines.MARK]).replace("render_mode", ways + "render_mode")
		_made[key] = out
	return _made[key]


## The DS blends nothing with an empty pixel: what is translucent is whole there. So it is drawn once whole behind all else,
## after [NdsEdgeLines] has looked at what is empty, and then as it is.
static func beneath() -> Shader:
	if not _made.has(BENEATH):
		var out := Shader.new()
		out.code = (CODE % [", depth_draw_never", EXACT + FOG + NdsEdgeLines.MARK]).replace("render_mode", WAYS[NdsModelMesh.BLENDED] + "#define BENEATH\nrender_mode")
		_made[BENEATH] = out
	return _made[BENEATH]


## Something invisible to put in front of the camera for a frame while the screen is dark: it draws
## with every program once, so that none has to be compiled in the middle of a walk.
static func rehearsal() -> MeshInstance3D:
	var points := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var mesh := ArrayMesh.new()
	var programs: Array[Shader] = [beneath()]
	for key: int in WAYS.size() * 3:
		programs.append(program(key % WAYS.size(), key / WAYS.size() == 1, key / WAYS.size() == 2))
	for key: int in programs.size():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material := ShaderMaterial.new()
		material.shader = programs[key]
		mesh.surface_set_material(key, material)
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	return out
