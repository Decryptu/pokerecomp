class_name Gen4MapViewSky
extends Gen4MapViewWeatherPart

## A weather's picture, which the cartridge puts on background 2: before the scene and let through
## it, added to it, or behind it, where a map shows what is beyond its edge.

enum Style {
	VEIL, ## Fades in.
	SHEET, ## Is there, whole, once the rest of the weather is.
	BACK, ## Fades in behind the scene.
	FLASH, ## Lightning.
	CANOPY, ## Leaves that breathe a little.
}
enum Drift { NONE, GUST, SAND, ASH, CLOUDS }

const ARCHIVE: StringName = &"weather_sys"
const OVER_THE_MAP: int = -2 ## `z_index` of what lies between the scene and the messages.
const PICTURES: Array[Vector3i] = [ ## Palette, characters and map, `Unk_ov5_021F8D90`.
	Vector3i(21, 36, 38), Vector3i(37, 36, 38), Vector3i(9, 8, 10), Vector3i(42, 44, 43), Vector3i(30, 29, 31), Vector3i(46, 45, 47),
	Vector3i(51, 45, 47), Vector3i(52, 53, 54), Vector3i(49, 48, 50), Vector3i(55, 56, 57), Vector3i(58, 59, 60),
]
const WHOLE: int = 16 ## Of the blending unit.
const BREATH: int = 128
const LONG_FLASH: int = 36
const SHORT_FLASH: int = 200
const SWAY: Array[int] = [ ## `Unk_ov5_02201D38` by twos.
	-1, -2, -1, 0, -1, -2, -1, 0, -1, -2, -1, 0, -1, 0, -1, -2, -1, 0, 0, 0, -1, -2, -1, 0, -1, 0, -1, -2, -1, 0, -1, 0,
]
const BACK_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
%s;

uniform sampler2D picture : filter_nearest, repeat_enable;
uniform float level = 0.0;
uniform highp float away = 1.0;
uniform vec2 part = vec2(1.0, 0.75);
%s
void vertex() {
	highp vec4 middle = PROJECTION_MATRIX * vec4(0.0, 0.0, -away, 1.0);
	POSITION = vec4(VERTEX.xy * middle.w, middle.zw);
}

void fragment() {
	vec3 colour = numbered(texture(picture, SCREEN_UV * part).rgb * level, 63);
	ALBEDO = exact(colour);
}
"""

static var _program: Shader

var sounds: Array[StringName] = [] ## Asked for since the last step.
var _view: Gen4MapView
var _style: Style
var _drift: Drift
var _level: int = 0 ## At its height, of 16.
var _steps: int = 1
var _at: int = 0
var _down: bool = false
var _shown: Node ## A [Node2D] over the scene or a [MeshInstance3D] behind it.
var _picture: ImageTexture
var _scroll := Vector2.ZERO
var _far := Vector2.ZERO ## Scrolled since it is there.
var _time: int = 0
var _breath: int = 0
var _speed: int = 0
var _stage: int = 0
var _wait: int = 0
var _strength: int = 0
var _from := Vector3.ZERO


func _init(view: Gen4MapView, screen: Gen4Surface, picture: int, style: Style, level: int, steps: int, drift: Drift = Drift.NONE) -> void:
	_view = view
	_style = style
	_level = level
	_steps = steps
	_drift = drift
	_from = view.camera.target
	_picture = compose(view.files, PICTURES[picture])
	if style == Style.BACK:
		_shown = behind(view, _picture)
		view.add_child(_shown)
	else:
		_shown = _flat()
		screen.add_child(_shown)
	_show(0)


static func compose(files: Gen4Files, from: Vector3i, archive: StringName = ARCHIVE) -> ImageTexture:
	var pixels: PackedByteArray = Nds2d.characters(files.unpacked(archive, from.y))["pixels"]
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(archive, from.x))
	var map: Dictionary = Nds2d.screen(files.unpacked(archive, from.z))
	var out: Image = Image.create_empty(int(map["width"]) * Nds2d.TILE, int(map["height"]) * Nds2d.TILE, false, Image.FORMAT_RGBA8)
	var tiles: Dictionary = {}
	var entries: PackedInt32Array = map["entries"]
	for index: int in entries.size():
		var entry: int = entries[index]
		if not tiles.has(entry):
			tiles[entry] = _tile(pixels, colours, entry)
		out.blit_rect(tiles[entry], Rect2i(0, 0, Nds2d.TILE, Nds2d.TILE), Vector2i(index % int(map["width"]), index / int(map["width"])) * Nds2d.TILE)
	return ImageTexture.create_from_image(out)


static func _tile(pixels: PackedByteArray, colours: PackedByteArray, entry: int) -> Image: ## All of them use the picture's first palette, whichever they name (`Bg_ChangeTilemapRectPalette`).
	var bytes := PackedByteArray()
	bytes.resize(Nds2d.TILE_PIXELS * 4)
	var first: int = (entry & 0x3FF) * Nds2d.TILE_PIXELS
	for index: int in Nds2d.TILE_PIXELS:
		var value: int = pixels[first + index] if first + index < pixels.size() else 0
		if value != 0:
			bytes.encode_u32(index * 4, colours.decode_u32(value * 4))
	var out: Image = Image.create_from_data(Nds2d.TILE, Nds2d.TILE, false, Image.FORMAT_RGBA8, bytes)
	if entry & Nds2d.FLIP_X:
		out.flip_x()
	if entry & Nds2d.FLIP_Y:
		out.flip_y()
	return out


func _flat() -> Node2D:
	var out := Node2D.new()
	out.z_index = OVER_THE_MAP
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if _style == Style.FLASH:
		var added := CanvasItemMaterial.new()
		added.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		out.material = added
	out.draw.connect(func() -> void: out.draw_texture_rect_region(_picture, Rect2(Vector2.ZERO, Gen4Surface.SIZE), Rect2(_scroll, Gen4Surface.SIZE)))
	return out


static func program() -> Shader: ## Of what is behind.
	if _program == null:
		_program = Shader.new()
		_program.code = BACK_SHADER % [NdsEdgeLines.MARKED, NdsModelShader.EXACT + NdsEdgeLines.MARK]
	return _program


static func behind(view: Gen4MapView, picture: Texture2D) -> MeshInstance3D: ## Shows nothing until its `level` is set.
	var out := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	var material := ShaderMaterial.new()
	material.shader = program()
	material.set_shader_parameter(&"picture", picture)
	material.set_shader_parameter(&"away", view.camera.far * 0.99)
	mesh.material = material
	out.mesh = mesh
	out.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	return out


func _show(level: int) -> void: ## In sixteenths.
	_shown.set(&"visible", level > 0)
	if _shown is MeshInstance3D:
		(((_shown as MeshInstance3D).mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"level", level / float(WHOLE))
	else:
		(_shown as Node2D).modulate.a = level / float(WHOLE)


func full() -> void:
	_at = _steps
	if _style in [Style.VEIL, Style.BACK]:
		_show(_level)


func rise() -> bool:
	return _style not in [Style.VEIL, Style.BACK] or _fade()


func _fade() -> bool: ## `ov5_021D650C`.
	var part: int = _level * _at / _steps
	_show(_level - part if _down else part)
	if _at >= _steps:
		return true
	_at += 1
	return false


func hold() -> void:
	match _style:
		Style.SHEET:
			_show(WHOLE)
		Style.FLASH:
			_flash()
		Style.CANOPY:
			_breathe()


func breathe_from(breath: int, speed: int) -> void: ## `ov5_021D9C20`: starts thicker by [param breath] parts of 128, and clears by [param speed].
	_breath = breath
	_speed = speed


func _breathe() -> void:
	if _stage == 1:
		_breath += 1
		if _breath >= BREATH * 2:
			_stage = 2
	else:
		_breath -= _speed if _stage == 0 else 1
		if _breath <= 0:
			_stage = 1
	_show(_level + maxi(_breath, 0) / BREATH)


func _flash() -> void: ## `ov5_021DA748`.
	_wait -= 1
	if _wait >= -1:
		return
	_wait = -1
	match _stage:
		0:
			_stage = 1
			_at = 0
			_breath = 0
			_strength = 200 + randi() % 480
			_speed = LONG_FLASH if randi() % 3 != 0 else SHORT_FLASH
			sounds.append(&"SEQ_SE_DP_T_KAMI2" if _speed == LONG_FLASH else &"SEQ_SE_DP_T_KAMI")
		1:
			_at += 1
			_breath += _strength
			if _at >= 2:
				_stage = 2
			_show(_breath / 100)
		2:
			_breath = maxi(_breath - _speed, 0)
			if _breath == 0:
				_stage = 0
				_wait = randi() % 15 if _speed == SHORT_FLASH else _strength / 2 + randi() % 120
			_show(_breath / 100)


func leave(_keep_fog: bool) -> void:
	if _style in [Style.VEIL, Style.BACK]:
		_at = 0
		_down = true
	else:
		_show(0)


func sink() -> bool:
	return _style not in [Style.VEIL, Style.BACK] or _fade()


func pass_step() -> void:
	match _drift:
		Drift.NONE:
			return
		Drift.GUST:
			_time = (_time + 12) % 256
			_scroll = Vector2(_time * 2, -_time)
		Drift.SAND:
			_time = (_time + 6) % 256
			var by: Vector2 = _moved()
			_scroll = Vector2(_time * 2 - by.x, -_time + by.y)
		Drift.ASH:
			_time += 2
			_far += _moved() - Vector2(0.0, 0.4)
			if _time > 60:
				_time = 0
				_far.x += 32.0
			_scroll = _far
		Drift.CLOUDS:
			_time = (_time + 1) % (SWAY.size() * 16)
			var by: Vector2 = _moved()
			_far += Vector2(by.x, by.y * 0.75)
			_scroll = _far + Vector2(SWAY[_time / 16], 0.0)
	_scroll = _scroll.floor().posmodv(_picture.get_size())
	(_shown as Node2D).queue_redraw()


func _moved() -> Vector2:
	var by: Vector2 = Gen4MapViewShower.moved(_view, _from)
	_from = _view.camera.target
	return by


func drop() -> void:
	_shown.queue_free()
