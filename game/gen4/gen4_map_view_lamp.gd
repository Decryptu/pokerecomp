class_name Gen4MapViewLamp
extends Gen4MapViewWeatherPart

## HeartGold's dark caves (`ov01_021ED710`): black fog hides the whole scene but for the pixels
## under a round spot that stands a third of the way from the player to the camera, facing it, which
## take the fog off as they darken towards its edge. Here the spot goes on black beyond that edge instead.

const MODEL: int = 106 ## `dun_spot` in `fldeff`.
const LIT: float = 4.0 ## How much larger Flash makes it, in [constant STEPS] steps after a white flash.
const STEPS: int = 24
const FLASH: int = 6
const FAR: float = 4000.0
const SUBTEXELS: float = 16.0
const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D dark : filter_nearest, repeat_disable;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = texture(dark, UV).r;
}
"""

static var _program: Shader

var _view: Gen4MapView
var _screen: Gen4Surface
var _spot := MeshInstance3D.new()
var _size: float = 1.0
var _at: int = 0
var _aside: Vector3 ## From the player. It keeps to where the camera was at first (`ov01_02203EA0`).


func _init(view: Gen4MapView, screen: Gen4Surface, lit: bool) -> void:
	_view = view
	_screen = screen
	_size = LIT if lit else 1.0
	var file: PackedByteArray = view.files.member(&"fldeff", MODEL)
	_spot.mesh = _mesh(NdsModel.parse(file), _material(NdsTexture.open(file)))
	_spot.custom_aabb = AABB(Vector3.ONE * -FAR, Vector3.ONE * FAR * 2.0)
	view.add_child(_spot)
	_aside = (view.camera.position - view.watched) / 3.0
	_place()


static func program() -> Shader:
	if _program == null:
		_program = Shader.new()
		_program.code = SHADER
	return _program


static func _material(textures: NdsTexture) -> ShaderMaterial: ## A blended black of 31 levels leaves `31 - level` parts of 32 of what it covers.
	var picture: Image = textures.image(0, 0)
	var levels := PackedByteArray()
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var level: int = roundi(picture.get_pixel(x, y).a * 31.0)
			levels.append(255 if level == 31 else (level + 1) * 8 if level > 0 else 0)
	var out := ShaderMaterial.new()
	out.shader = program()
	out.render_priority = RenderingServer.MATERIAL_RENDER_PRIORITY_MAX
	out.set_shader_parameter(&"dark", ImageTexture.create_from_image(Image.create_from_data(picture.get_width(), picture.get_height(), false, Image.FORMAT_R8, levels)))
	return out


static func _mesh(model: NdsModel, material: ShaderMaterial) -> ArrayMesh:
	var spot := NdsModelMesh.new()
	spot.add(model, model.pose(), [{"hidden": false, "row": 0, "colour": 0, "kinds": [NdsModelMesh.BLENDED], "double": false}] as Array[Dictionary])
	var places: PackedVector3Array = spot.places[NdsModelMesh.BLENDED]
	var texels: PackedVector2Array = spot.texels[NdsModelMesh.BLENDED]
	var area: Vector2 = model.materials[0]["size"]
	for index: int in texels.size():
		texels[index] /= area * SUBTEXELS
	var corners: PackedInt32Array = spot.corners[NdsModelMesh.BLENDED]
	var half := Vector2.ZERO
	for place: Vector3 in places:
		half = half.max(Vector2(place.x, place.y).abs())
	for beyond: Rect2 in [
		Rect2(-FAR, half.y, FAR * 2.0, FAR), Rect2(-FAR, -half.y - FAR, FAR * 2.0, FAR),
		Rect2(-FAR, -half.y, FAR - half.x, half.y * 2.0), Rect2(half.x, -half.y, FAR - half.x, half.y * 2.0),
	]:
		var first: int = places.size()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var at: Vector2 = beyond.position + beyond.size * corner
			places.append(Vector3(at.x, at.y, places[0].z))
			texels.append(Vector2.ZERO)
		corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_TEX_UV] = texels
	arrays[Mesh.ARRAY_INDEX] = corners
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


func _place() -> void:
	_spot.transform = Transform3D(_view.camera.basis * _size, _view.watched + _aside)


func leave(_keep_fog: bool) -> void:
	_at = 0


func sink() -> bool: ## Only from the small one: once Flash is used, the wide one goes at once.
	if _at == 0 and _size >= LIT:
		return true
	_at += 1
	var bright: int = mini(_at, FLASH * 2 - _at)
	_screen.brightness = maxi(bright, 0) * 16 / FLASH
	if _at > FLASH * 2:
		_size = 1.0 + (LIT - 1.0) * (_at - FLASH * 2) / STEPS
	return _at >= FLASH * 2 + STEPS


func pass_step() -> void:
	_place()


func drop() -> void:
	_spot.queue_free()
