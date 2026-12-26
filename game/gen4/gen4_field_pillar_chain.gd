class_name Gen4FieldPillarChain
extends RefCounted

## The Red Chain grows around Cyrus on Platinum's Spear Pillar (`ov6_0223E574`) while background 2 beats red over the map,
## then the map goes out under it and stays black until the scene that follows.

const ARCHIVE: StringName = &"demo_tengan_gra"
const CHAIN: int = 6
const CHAIN_MOVES: Array[int] = [4, 5]
const PICTURE := Vector3i(75, 74, 76) ## Palette, characters and map.
const WHOSE: int = 1 ## Cyrus' number on the map.
const FROM := Vector2i(0, 31) ## Sixteenths of the picture and of the map, which count no higher than 16.
const REST: int = 7 ## Steps between two beats.
const BRIGHT := Vector2i(8, 8)
const BEATS: Array[Vector2i] = [
	Vector2i(0, 16), BRIGHT, Vector2i(2, 14), BRIGHT, Vector2i(2, 14), BRIGHT, Vector2i(3, 13), BRIGHT, Vector2i(3, 13), BRIGHT, Vector2i(4, 12), BRIGHT,
]
const PAINT: String = """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec2 weights = vec2(0.0, 1.0);

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	COLOR = seen.a > 0.0 ? vec4(seen.rgb * weights.x, 1.0 - weights.y) : vec4(0.0);
}
"""

static var _program: Shader

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _sheet := Sprite2D.new()
var _weights: Vector2i = FROM


func _init(of: Gen4FieldPillarShows) -> void:
	_shows = of.shows
	_page = of.page


func run() -> void:
	_lay()
	var view: Gen4MapView = _page.view
	var at: Vector3 = Vector3(_page.field.crowd.find(WHOSE).position) / Gen4FieldPillarShows.FX
	var chain := Gen4FieldPillarModel.new(view, ARCHIVE, CHAIN, CHAIN_MOVES, at)
	await _shows.ticked
	var beat: int = 0
	var rest: int = REST
	while true:
		var ended: bool = chain.forward()
		chain.place.visible = not ended
		if beat < BEATS.size():
			rest -= 1
			if rest < 0 and _mix(BEATS[beat]):
				beat += 1
				rest = REST
		elif ended:
			break
		await _shows.ticked
	chain.leave()
	await _shows.ticked
	while not _mix(Vector2i.ZERO):
		await _shows.ticked
	_shows.start(_until_another_map.bind(view.atlas))


func _lay() -> void:
	if _program == null:
		_program = Shader.new()
		_program.code = PAINT
	_sheet.texture = Gen4MapViewSky.compose(_page.files, PICTURE, ARCHIVE)
	_sheet.centered = false
	_sheet.z_index = Gen4MapViewSky.OVER_THE_MAP
	_sheet.material = ShaderMaterial.new()
	(_sheet.material as ShaderMaterial).shader = _program
	_show()
	_page.top.add_child(_sheet)


func _mix(to: Vector2i) -> bool: ## `ov6_02240364`: a sixteenth nearer; true once it was there.
	var there: bool = _weights == to
	_weights = Vector2i(int(move_toward(_weights.x, to.x, 1.0)), int(move_toward(_weights.y, to.y, 1.0)))
	_show()
	return there


func _show() -> void:
	(_sheet.material as ShaderMaterial).set_shader_parameter(&"weights", Vector2(_weights.min(Vector2i.ONE * 16)) / 16.0)


func _until_another_map(atlas: NdsModelAtlas) -> void:
	while _page.view.atlas == atlas:
		await _shows.ticked
	_sheet.queue_free()
