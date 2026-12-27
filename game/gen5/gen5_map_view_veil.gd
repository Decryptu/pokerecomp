class_name Gen5MapViewVeil
extends Gen4MapViewWeatherPart
## A picture before all of the scene in a weather (`weather_3d_bg.c`), which repeats and drifts: sand, rain, snow.

enum Drift { SAND, SNOW, RAIN, GUSTS }

const SNOW: Array[Vector2i] = [
	Vector2i(7, 3), Vector2i(8, 2), Vector2i(8, 1), Vector2i(8, 2), Vector2i(8, 1), Vector2i(8, 2), Vector2i(7, 3), Vector2i(7, 2), Vector2i(7, 3),
]
const AWAY: float = 80.0
const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
%s;

uniform sampler2D picture : filter_nearest, repeat_enable;
uniform highp float away;
uniform highp vec4 part; // Its corner and its size, in pictures.
%s
void vertex() {
	highp vec4 middle = PROJECTION_MATRIX * vec4(0.0, 0.0, -away, 1.0);
	POSITION = vec4(VERTEX.xy * middle.w, middle.zw);
}

void fragment() {
	highp vec4 seen = texture(picture, part.xy + SCREEN_UV * part.zw);
	if (seen.a < 0.5) {
		discard;
	}
	vec3 colour = numbered(seen.rgb, %d);
	ALBEDO = exact(colour);
}
"""
const SNOW_STEPS: int = 28
const TURN: int = 256

static var _shader: Shader

var scale: float = 1.0 ## Of what is seen of the picture.
var by := Vector2i.ZERO ## Drifts this much a step more, for [constant Drift.GUSTS].
var _view: Gen4MapView
var _drift: Drift
var _shown := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _size := Vector2.ONE
var _scroll := Vector2i.ZERO
var _offset := Vector2.ZERO
var _time: int = 0
var _at: int = 0 ## Steps before it is there, 0 for once the rest of the weather is.
var _from := Vector3.ZERO


func _init(view: Gen4MapView, member: int, drift: Drift, at: int = 0) -> void:
	_view = view
	_drift = drift
	_at = at
	_from = view.camera.target
	var texture := NdsTexture.open(view.files.member(&"weather", member))
	texture.cards = true
	_size = texture.size(0)
	_paint.shader = _program()
	_paint.set_shader_parameter(&"picture", ImageTexture.create_from_image(texture.image(0, 0)))
	_paint.set_shader_parameter(&"away", AWAY)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 2.0
	sheet.material = _paint
	_shown.mesh = sheet
	_shown.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	_shown.visible = false
	view.add_child(_shown)


static func _program() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER % [NdsEdgeLines.MARKED, NdsModelShader.EXACT + NdsEdgeLines.MARK, NdsEdgeLines.BESIDE.y]
	return _shader


func show(on: bool = true) -> void:
	_shown.visible = on


func full() -> void:
	show()


func rise() -> bool:
	if _at <= 0:
		return true
	_at -= 1
	_shown.visible = _at == 0
	return _at == 0


func hold() -> void:
	if _drift != Drift.GUSTS:
		show()


func leave(_keep_fog: bool) -> void:
	show(false)


func pass_step() -> void:
	var moved := Vector2i(Gen4MapViewShower.moved(_view, _from))
	if moved != Vector2i.ZERO:
		_from = _view.camera.target
	match _drift:
		Drift.SAND:
			_scroll = (_scroll + Vector2i.ONE * 6) % TURN
			_offset = Vector2(-_scroll * 2 + Vector2i(-moved.x, moved.y))
		Drift.SNOW:
			_scroll = (_scroll + SNOW[_time / SNOW_STEPS] - moved / 2) % TURN
			_time = (_time + 1) % (SNOW.size() * SNOW_STEPS)
			_offset = Vector2(-_scroll)
		_:
			_scroll = (_scroll + (by if _drift == Drift.GUSTS else Vector2i.ONE * 9)) % TURN
			_offset = Vector2(-_scroll + Vector2i(-moved.x, moved.y))
	var seen: Vector2 = Vector2(Gen4Surface.SIZE) * scale / _size
	var corner: Vector2 = (_offset * scale / _size).posmod(1.0)
	_paint.set_shader_parameter(&"part", Vector4(corner.x, corner.y, seen.x, seen.y))


func drop() -> void:
	_shown.queue_free()
