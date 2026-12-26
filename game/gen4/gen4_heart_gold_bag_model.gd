class_name Gen4HeartGoldBagModel
extends Node2D

## The player with the bag on the upper screen (`BagApp_Init3D` and `BagApp_Update3D`), as background 0 of
## its surface: the pocket that is open moves, and the camera goes round to it.

const ARCHIVE: StringName = &"bag_gra"
const MODELS: Array[int] = [55, 74] ## The boy's and the girl's; then a spare animation, eight of pictures, eight of joints, and one for all pockets.
const POCKETS: int = 8
const PICTURES: int = 2
const SHARED: int = 18
const START: int = 0 ## The camera's place the page opens with; the pockets' follow it.
const ANCHOR: int = 16 ## Bytes of a place.
const CIRCLE: int = 0x10000
const HALF_VIEW: int = 0xA01
const NEAREST: float = 123.0
const FARTHEST: float = 1700.0
const MOVE: int = 7 ## Steps the camera takes from one pocket to another.
const AROUND := AABB(Vector3.ONE * -512.0, Vector3.ONE * 1024.0)
const EDGES: Array[Vector3i] = [Vector3i(10, 10, 10), Vector3i(15, 9, 4), Vector3i(20, 20, 20), Vector3i.ZERO] ## `sEdgeColorTable`
const MIXED: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D under : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() { // The 3D layer has six bits a colour, the backgrounds five.
	highp vec4 dot = texture(TEXTURE, UV);
	highp float alpha = floor(dot.a * 31.0 + 0.5);
	if (alpha == 0.0) {
		discard;
	}
	highp vec3 own = floor(dot.rgb / dot.a * 63.0 + 0.5);
	highp vec3 below = floor(textureLod(under, SCREEN_UV, 0.0).rgb * 31.0 + 0.5) * 2.0;
	COLOR = vec4(floor((own * (alpha + 1.0) + below * (31.0 - alpha)) / 64.0) / 31.0, 1.0);
}
"""

static var _shader: Shader

var _room := SubViewport.new()
var _camera := Gen4MapViewCamera.new()
var _body := MeshInstance3D.new()
var _atlas := NdsModelAtlas.new(256)
var _player: NdsModelPlayer
var _anchors: PackedByteArray
var _pocket: int = 0
var _places := Vector2i.ZERO ## The camera's last place and the one it goes to.
var _after: int = -1 ## Where it goes once it is there.
var _step: int = MOVE


func _init(data: GameData, gender: int, pocket: int) -> void:
	var files: Gen4Files = data.gen4_files()
	var first: int = MODELS[gender]
	_anchors = files.member(&"table/bag_cameras").slice(gender * (POCKETS + 1) * ANCHOR, (gender + 1) * (POCKETS + 1) * ANCHOR)
	_furnish()
	_open(files.unpacked(ARCHIVE, first))
	for number: int in range(PICTURES, SHARED + 1):
		_player.add(files.unpacked(ARCHIVE, first + number))
	enter(pocket)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = MIXED
	var paint := ShaderMaterial.new()
	paint.shader = _shader
	material = paint


func enter(pocket: int) -> void: ## From where the bag opens.
	_play(pocket)
	_places = Vector2i(START, START)
	_step = MOVE
	_after = -1
	_place_camera(START, START)
	go_to(pocket)


static func on(surface: Gen4Surface, priority: int, data: GameData, gender: int, pocket: int) -> Gen4HeartGoldBagModel:
	var out := Gen4HeartGoldBagModel.new(data, gender, pocket)
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	return out


func _furnish() -> void:
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_room.size = Gen4Surface.SIZE
	_room.handle_input_locally = false
	_camera.environment = null
	_camera.near = NEAREST
	_camera.far = FARTHEST
	_camera.clip = Vector2(NEAREST, FARTHEST)
	_camera.set_half_view(HALF_VIEW * Gen4MapViewCamera.TURN)
	_camera.mark_edges(_atlas, EDGES, true)
	_room.add_child(_camera)
	_body.custom_aabb = AROUND
	_room.add_child(_body)
	add_child(_room)


func _open(file: PackedByteArray) -> void:
	var model: NdsModel = NdsModel.parse(file)
	var textures: int = _atlas.add_set(NdsTexture.open(file))
	var rows: Array[Dictionary] = _atlas.add_model(model, textures, ARCHIVE, false)
	var mesh := NdsModelMesh.new()
	mesh.add(model, model.pose(), rows, true)
	_atlas.set_parameter(&"light_ways", PackedVector3Array([Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT])) ## `FX32_ONE` in ten bits is -1.
	_atlas.set_parameter(&"light_colours", PackedVector3Array([Vector3.ONE * 31.0, Vector3.ONE * 31.0, Vector3.ONE * 31.0, Vector3.ONE * 31.0]))
	_player = NdsModelPlayer.new(_atlas, model, ARCHIVE, textures, mesh)
	_player.materials = _atlas.more_materials()
	_body.mesh = mesh.mesh(_player.materials)


func _play(pocket: int) -> void: ## `BagApp_SwitchPlayerModelAnimsToNewPocket`
	_pocket = pocket
	for number: int in _player.tracks.size():
		_player.tracks[number].running = false
	for number: int in [pocket, POCKETS + pocket, POCKETS * 2]:
		_player.restart(number)


func show_pocket(pocket: int) -> void: ## Its own movement from the start, and the camera on its way.
	_play(pocket)
	go_to(pocket)


func go_to(pocket: int) -> void: ## `BagApp3DState_BeginMoveCamera`
	if _step < MOVE:
		_after = START + 1 + pocket
		return
	_places = Vector2i(_places.y, START + 1 + pocket)
	_step = 0


func step() -> void:
	_move_camera()
	_player.step()


func _move_camera() -> void: ## `BagApp3DState_UpdateCameraPosition`
	if _step == MOVE:
		return
	_step += 1
	_place_camera(_places.x, _places.y)
	if _step == MOVE and _after >= 0:
		_places = Vector2i(_places.y, _after)
		_after = -1
		_step = 0


func _place_camera(from: int, to: int) -> void: ## [member _step] of [constant MOVE] on the way, the shorter way round for its height.
	var up: int = _word(to, 0) - _word(from, 0)
	if absi(up) > CIRCLE / 2:
		up -= signi(up) * CIRCLE
	var angles := Vector2(_word(from, 0) + up / MOVE * _step, _word(from, 2) + (_word(to, 2) - _word(from, 2)) / MOVE * _step)
	var away: Vector2 = _long(from).lerp(_long(to), float(_step) / MOVE)
	_camera.distance = away.x
	_camera.set_angles(Vector3(fposmod(angles.x, CIRCLE), angles.y, 0.0) * Gen4MapViewCamera.TURN)
	_body.position.y = away.y


func _word(place: int, at: int) -> int:
	return _anchors.decode_u16(place * ANCHOR + at)


func _long(place: int) -> Vector2:
	return Vector2(_anchors.decode_s32(place * ANCHOR + 8), _anchors.decode_s32(place * ANCHOR + 12)) * NdsModel.FX


func flush() -> void:
	_atlas.commit()
	_room.size = Gen4Surface.SIZE * (maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_room.get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
