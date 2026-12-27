class_name Gen5Backcloth
extends MeshInstance3D

## The picture some animations hang behind the battle, or before it (`btlv_bg.c`): it scrolls, waves, fades,
## changes its colours and is let in through a window.

const ARCHIVE: StringName = &"batt_bg"
const SHIMMERS: StringName = &"battle_pal_anim"
const COLOURS: int = 128 ## From the eighth palette on, where these pictures have theirs.
const ROW: int = 16
const FULL: int = 16
const UNDER: int = 7
const BEHIND: int = 1 ## The priority under the stage's.
const FAR: float = -0.99999
const NEAREST: int = 120
const LINES: Array[int] = [192, 256] ## A wave's length across the screen or down it.
const ACROSS: int = 32
const WHOLE := Vector4i(0, 0, 256, 192)
const DURATIONS: int = 0x80 ## In a file of colour changes: numbers of palettes up to a mark, then from here how long each.
const LAST_PALETTE: int = 0xFF
const LAST_DURATION: int = 0xFF98
const SOONER: int = 2
const FIRST_WAIT: int = 0
const CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled%s;
uniform sampler2D tiles : filter_nearest, repeat_disable;
uniform sampler2D map : filter_nearest, repeat_disable;
uniform highp vec3 colours[128];
uniform highp ivec2 extent = ivec2(32);
uniform highp ivec2 scroll = ivec2(0);
uniform highp ivec4 shown = ivec4(0, 0, 256, 192);
uniform highp vec4 wave = vec4(0.0);
uniform highp float under = 1.0;
%s
void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, %f, 1.0);
	POSITION.y *= sign(PROJECTION_MATRIX[1][1]);
}

void fragment() {
	highp ivec2 at = ivec2(floor(UV * vec2(256.0, 192.0)));
	if (at.x < shown.x || at.y < shown.y || at.x >= shown.z || at.y >= shown.w) {
		discard;
	}
	highp ivec2 spot = at + scroll;
	if (wave.x > 0.0) {
		highp int line = (at.y + int(wave.w) + 1) %% int(wave.x);
		highp int by = int(floor(sin(float(line) * wave.z) * wave.y));
		spot += wave.x > 200.0 ? ivec2(0, by) : ivec2(by, 0);
	}
	spot = ((spot %% (extent * 8)) + extent * 8) %% (extent * 8);
	highp int entry = int(texelFetch(map, spot / 8, 0).r + 0.5);
	highp ivec2 inside = spot & ivec2(7);
	if ((entry & 1024) != 0) {
		inside.x = 7 - inside.x;
	}
	if ((entry & 2048) != 0) {
		inside.y = 7 - inside.y;
	}
	highp int tile = entry & 1023;
	highp int index = int(texelFetch(tiles, ivec2((tile & 31) * 8, (tile >> 5) * 8) + inside, 0).r * 255.0 + 0.5);
	if (index == 0) {
		discard;
	}
	highp vec3 colour = colours[((entry >> 12 & 15) * 16 + index) & 127];
	ALBEDO = OUTPUT_IS_SRGB ? exact(colour) : linear(colour);
#ifdef BEFORE
	ALPHA = 1.0 - under;
#endif
}
"""

static var _programs: Dictionary[bool, Shader] = {}

var files: Gen4Files
var under: int = UNDER ## Sixteenths left of what it is hung before.
var _paint := ShaderMaterial.new()
var _colours := PackedByteArray()
var _scroll := Vector3i.ZERO
var _drift: Gen5Drift
var _pace := Vector3i.ZERO ## Of an endless scroll.
var _left: int = -1
var _wave: Dictionary = {}
var _fade := Gen5Fade.new(func(_now: Gen5Fade) -> void: _colour(), Gen5Fade.PALETTES)
var _shimmer: Dictionary = {}
var _window: Dictionary = {}


func _init(from: Gen4Files) -> void:
	files = from
	mesh = QuadMesh.new()
	custom_aabb = Gen5Fighter.EVERYWHERE
	material_override = _paint
	visible = false
	hang(BEHIND)


static func program(before: bool) -> Shader:
	if not _programs.has(before):
		var out := Shader.new()
		out.code = CODE % [", depth_test_disabled, blend_premul_alpha" if before else "", NdsModelShader.EXACT, FAR]
		if before:
			out.code = out.code.replace("render_mode", "#define BEFORE\nrender_mode")
		_programs[before] = out
	return _programs[before]


func hang(priority: int) -> void:
	_paint.shader = program(priority < BEHIND)
	_paint.render_priority = NEAREST if priority < BEHIND else 0


func show_file(number: int) -> void: ## A map, its tiles and its colours.
	var screen: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, number))
	var pixels: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, number + 1))["pixels"]
	_colours = Nds2d.palette(files.unpacked(ARCHIVE, number + 2)).slice(0, COLOURS * 4)
	_colours.resize(COLOURS * 4)
	var extent := Vector2i(screen["width"], screen["height"])
	var map := PackedFloat32Array()
	map.resize(extent.x * extent.y)
	var entries: PackedInt32Array = screen["entries"]
	for index: int in mini(entries.size(), map.size()):
		var block: int = index / (ACROSS * ACROSS)
		var inside: int = index % (ACROSS * ACROSS)
		var at := Vector2i(inside % ACROSS + block % (extent.x / ACROSS) * ACROSS, inside / ACROSS + block / (extent.x / ACROSS) * ACROSS)
		map[at.y * extent.x + at.x] = entries[index]
	_paint.set_shader_parameter(&"tiles", ImageTexture.create_from_image(Nds2d.tiles_to_image(pixels, ACROSS)))
	_paint.set_shader_parameter(&"map", ImageTexture.create_from_image(Image.create_from_data(extent.x, extent.y, false, Image.FORMAT_RF, map.to_byte_array())))
	_paint.set_shader_parameter(&"extent", extent)
	_scroll = Vector3i.ZERO
	_drift = null
	_left = -1
	hang(BEHIND)
	_colour()


func _colour() -> void:
	_paint.set_shader_parameter(&"colours", Gen5Fade.vectors(_fade.blend(_colours), COLOURS))


func move(way: int, by: Vector2i, ticks: int, wait: int, count: int, mirrored: bool) -> void:
	var to: Vector3i = Vector3i(by.x, by.y, 0) * NdsFixed.ONE
	if way == Gen5Drift.Way.SCROLL:
		_pace = to * Vector3i(-1 if mirrored else 1, 1, 1)
		_left = ticks
		return
	_drift = Gen5Drift.new(way, _scroll, to + (_scroll if way == Gen5Drift.Way.STEP else Vector3i.ZERO), ticks, wait, count)


func moving() -> bool:
	return _drift != null or _left >= 0


func ripple(down: bool, amplitude: int, degrees: int, ticks: int, fades: int, fade_ticks: int) -> void: ## [param fades]: 1 as it comes, 2 as it goes, 3 both.
	_wave = {"lines": LINES[int(down)], "far": float(amplitude) / NdsFixed.ONE, "angle": degrees * TAU / 360.0, "ticks": ticks, "fades": fades, "fade": maxi(fade_ticks, 1), "past": 0}


func waving() -> bool:
	return not _wave.is_empty()


func fade(from: int, to: int, wait: int, towards: Vector3i) -> void: ## See [method Gen5Fade.start].
	_fade.start(from, to, wait, towards)


func fading() -> bool:
	return _fade.running


func shimmer(file: int, loops: int) -> void: ## Its first palette changes over and over.
	var row: PackedByteArray = files.unpacked(SHIMMERS, file)
	var palettes: PackedByteArray = row.slice(0, row.find(LAST_PALETTE))
	var durations := PackedInt32Array()
	for index: int in palettes.size():
		durations.append(row.decode_u16(DURATIONS + index * 2))
	_shimmer = {"palettes": palettes, "durations": durations, "loops": loops, "at": 0, "past": FIRST_WAIT, "colours": Nds2d.palette(files.unpacked(SHIMMERS, file + 1))}


func shimmering() -> bool:
	return not _shimmer.is_empty()


func open_window(with: PackedInt32Array) -> void: ## Which way it grows or shrinks, its edges, what it lets in, how often and how fast, and whether it stays.
	_window = {"way": with[0], "area": Vector4i(with[1] >> 8 & 0xFF, with[2] >> 8 & 0xFF, with[1] & 0xFF, with[2] & 0xFF), "count": with[4], "every": with[5], "wait": 0, "stays": with[6] != 0}


func opening() -> bool:
	return not _window.is_empty()


func tick() -> void:
	if _left >= 0:
		_scroll += _pace
		_left -= 1
	elif _drift != null:
		_scroll = _drift.tick(_scroll)
		if _drift.done:
			_drift = null
	_paint.set_shader_parameter(&"scroll", Vector2i(_scroll.x >> NdsFixed.SHIFT, _scroll.y >> NdsFixed.SHIFT))
	if waving():
		_step_wave()
	_fade.tick()
	if shimmering():
		_step_shimmer()
	if opening():
		_step_window()
	_paint.set_shader_parameter(&"under", under / float(FULL))


func _step_wave() -> void:
	var past: int = _wave["past"]
	var far: float = _wave["far"]
	if int(_wave["fades"]) & 1 and past < _wave["fade"]:
		far *= past / float(_wave["fade"])
	elif int(_wave["fades"]) & 2 and past > int(_wave["ticks"]) - int(_wave["fade"]):
		far *= (int(_wave["ticks"]) - past) / float(_wave["fade"])
	_paint.set_shader_parameter(&"wave", Vector4(_wave["lines"], far, _wave["angle"], past % int(_wave["lines"])))
	_wave["past"] = past + 1
	if past + 1 >= _wave["ticks"]:
		_wave = {}
		_paint.set_shader_parameter(&"wave", Vector4.ZERO)


func _step_shimmer() -> void:
	var at: int = _shimmer["at"]
	if _shimmer["past"] < int(_shimmer["durations"][at]) - SOONER:
		_shimmer["past"] += 1
		return
	_shimmer["past"] = 0
	var from: int = maxi(int(_shimmer["palettes"][at]) - COLOURS / ROW, 0) * ROW * 4
	var fresh: PackedByteArray = (_shimmer["colours"] as PackedByteArray).slice(from, from + ROW * 4)
	_colours = fresh + _colours.slice(fresh.size())
	_colour()
	_shimmer["at"] = (at + 1) % (_shimmer["palettes"] as PackedByteArray).size()
	if _shimmer["at"] == 0:
		_shimmer["loops"] -= 1
		if _shimmer["loops"] <= 0:
			_shimmer = {}


func _step_window() -> void:
	if int(_window["wait"]) > 0:
		_window["wait"] -= 1
		return
	_window["wait"] = _window["every"]
	var by: int = -1 if int(_window["way"]) & 1 else 1
	_window["area"] += Vector4i(-by, 0, by, 0) if int(_window["way"]) > 1 else Vector4i(0, -by, 0, by)
	var area: Vector4i = _window["area"]
	_paint.set_shader_parameter(&"shown", Vector4i(area.x, area.y, area.z + int(area.z == 0xFF), area.w))
	_window["count"] -= 1
	if _window["count"] <= 0:
		if not _window["stays"]:
			_paint.set_shader_parameter(&"shown", WHOLE)
		_window = {}


func take_down() -> void: ## As a script ends.
	visible = false
	hang(BEHIND)
	under = UNDER
	_fade.running = false
	_fade.level = 0
	_wave = {}
	_shimmer = {}
	_window = {}
	_drift = null
	_left = -1
	_paint.set_shader_parameter(&"shown", WHOLE)
	_paint.set_shader_parameter(&"wave", Vector4.ZERO)
