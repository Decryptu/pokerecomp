class_name Gen4HeartGoldBagModel
extends Node2D

## The player with the bag on the upper screen (`BagApp_Init3D` and `BagApp_Update3D`), as background 0 of
## its surface: the pocket that is open moves, and the camera goes round to it. The outlines are the
## hardware's own, a colour for each eight polygon numbers, half seen as they are with its smoothing on.

const ARCHIVE: StringName = &"bag_gra"
const MODELS: Array[int] = [55, 74] ## The boy's and the girl's; then a spare animation, eight of pictures, eight of joints, and one for all pockets.
const POCKETS: int = 8
const PICTURES: int = 2
const JOINTS: int = 10
const SHARED: int = 18
const START: int = 0 ## The camera's place the page opens with; the pockets' follow it.
const ANCHOR: int = 16 ## Bytes of a place.
const CIRCLE: int = 0x10000
const HALF_VIEW: int = 0xA01
const NEAREST: float = 123.0
const FARTHEST: float = 1700.0
const MOVE: int = 7 ## Steps the camera takes from one pocket to another.
const AROUND := AABB(Vector3.ONE * -512.0, Vector3.ONE * 1024.0)
const EDGES: Array[Color] = [Color8(82, 82, 82), Color8(123, 74, 33), Color8(165, 165, 165)] ## `sEdgeColorTable`
const NUMBERS: String = """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform highp vec4 bones[192];
uniform int numbers[32]; // The polygon number of each material.
varying flat highp float number;
varying highp float depth;

highp vec3 linear(highp vec3 colour) {
	return mix(pow((colour + 0.055) / 1.055, vec3(2.4)), colour / 12.92, vec3(lessThan(colour, vec3(0.04045))));
}

void vertex() {
	int bone = int(UV2.x + 0.5) * 3;
	highp vec4 point = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bones[bone], point), dot(bones[bone + 1], point), dot(bones[bone + 2], point));
	number = float(numbers[int(CUSTOM0.w + 0.5) >> 1]);
	depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z / 1700.0;
}

void fragment() {
	highp float whole = floor(clamp(depth, 0.0, 1.0) * 65535.0);
	highp vec3 colour = vec3(number, floor(whole / 256.0), mod(whole, 256.0)) / 255.0;
	ALBEDO = OUTPUT_IS_SRGB ? colour : linear(colour);
}
"""
const OUTLINE: String = """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D numbers : filter_nearest, repeat_disable;
uniform vec3 edges[3];

highp vec2 read(highp vec2 at) { // A polygon's number and how far it is; none is behind everything.
	highp vec4 found = floor(texture(numbers, at) * 255.0 + 0.5);
	return found.a < 128.0 ? vec2(0.0, 65536.0) : vec2(found.r, found.g * 256.0 + found.b);
}

void fragment() {
	COLOR = texture(TEXTURE, UV);
	highp vec2 own = read(UV);
	const vec2 AROUND[4] = {vec2(0.0, -1.0), vec2(-1.0, 0.0), vec2(1.0, 0.0), vec2(0.0, 1.0)};
	for (int way = 0; way < 4; way++) {
		highp vec2 beside = UV + AROUND[way] / vec2(256.0, 192.0);
		highp vec2 other = read(beside);
		if (own.x != other.x && own.y < other.y) {
			COLOR = mix(texture(TEXTURE, beside), vec4(edges[int(own.x) / 8], 1.0), 0.5);
			break;
		}
	}
}
"""

var _rooms: Array[SubViewport] = [] ## The picture, and the polygon numbers its outlines are found with.
var _cameras: Array[Gen4MapViewCamera] = []
var _bodies: Array[MeshInstance3D] = []
var _atlas := NdsModelAtlas.new(256)
var _player: NdsModelPlayer
var _numbered := ShaderMaterial.new()
var _anchors: PackedByteArray
var _pocket: int = 0
var _places := Vector2i.ZERO ## The camera's last place and the one it goes to.
var _after: int = -1 ## Where it goes once it is there.
var _step: int = MOVE


func _init(data: GameData, gender: int, pocket: int) -> void:
	var files: Gen4Files = data.gen4_files()
	var first: int = MODELS[gender]
	_anchors = files.member(&"table/bag_cameras").slice(gender * (POCKETS + 1) * ANCHOR, (gender + 1) * (POCKETS + 1) * ANCHOR)
	for index: int in 2:
		_rooms.append(_room())
		_cameras.append(_rooms[index].get_child(0))
		_bodies.append(_rooms[index].get_child(1))
	_open(files.unpacked(ARCHIVE, first))
	for number: int in range(PICTURES, SHARED + 1):
		_player.add(files.unpacked(ARCHIVE, first + number))
	enter(pocket)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = OUTLINE
	paint.set_shader_parameter(&"numbers", _rooms[1].get_texture())
	paint.set_shader_parameter(&"edges", PackedColorArray(EDGES))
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


func _room() -> SubViewport:
	var out := SubViewport.new()
	out.own_world_3d = true
	out.transparent_bg = true
	out.render_target_update_mode = SubViewport.UPDATE_DISABLED
	out.size = Gen4Surface.SIZE
	out.handle_input_locally = false
	var camera := Gen4MapViewCamera.new()
	camera.environment = null
	camera.near = NEAREST
	camera.far = FARTHEST
	camera.clip = Vector2(NEAREST, FARTHEST)
	camera.set_half_view(HALF_VIEW * Gen4MapViewCamera.TURN)
	out.add_child(camera)
	var body := MeshInstance3D.new()
	body.custom_aabb = AROUND
	out.add_child(body)
	add_child(out)
	return out


func _open(file: PackedByteArray) -> void:
	var model: NdsModel = NdsModel.parse(file)
	var textures: int = _atlas.add_set(NdsTexture.open(file))
	var rows: Array[Dictionary] = _atlas.add_model(model, textures, ARCHIVE, false)
	var mesh := NdsModelMesh.new()
	mesh.add(model, model.pose(), rows, true)
	_atlas.set_parameter(&"light_ways", PackedVector3Array([Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT])) ## `FX32_ONE` in ten bits is -1.
	_atlas.set_parameter(&"light_colours", PackedVector3Array([Vector3.ONE * 31.0, Vector3.ONE * 31.0, Vector3.ONE * 31.0, Vector3.ONE * 31.0]))
	_player = NdsModelPlayer.new(_atlas, model, ARCHIVE, textures, mesh)
	var numbers := PackedInt32Array()
	numbers.resize(32)
	for index: int in rows.size():
		numbers[rows[index]["row"]] = int(model.materials[index]["attributes"]) >> 24 & 63
	_numbered.shader = Shader.new()
	_numbered.shader.code = NUMBERS
	_numbered.set_shader_parameter(&"numbers", numbers)
	_player.materials = _atlas.more_materials()
	_player.materials.append(_numbered)
	_bodies[0].mesh = mesh.mesh(_player.materials)
	_bodies[1].mesh = _solid(mesh).mesh([_numbered] as Array[ShaderMaterial])


static func _solid(mesh: NdsModelMesh) -> NdsModelMesh: ## Only what the hardware marks: shadows and glints are seen through.
	var out := NdsModelMesh.new()
	out.places[0] = mesh.places[0]
	out.texels[0] = mesh.texels[0]
	out.shades[0] = mesh.shades[0]
	out.corners[0] = mesh.corners[0]
	out.joints[0] = mesh.joints[0]
	return out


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
	for index: int in 2:
		_cameras[index].distance = away.x
		_cameras[index].set_angles(Vector3(fposmod(angles.x, CIRCLE), angles.y, 0.0) * Gen4MapViewCamera.TURN)
		_bodies[index].position.y = away.y


func _word(place: int, at: int) -> int:
	return _anchors.decode_u16(place * ANCHOR + at)


func _long(place: int) -> Vector2:
	return Vector2(_anchors.decode_s32(place * ANCHOR + 8), _anchors.decode_s32(place * ANCHOR + 12)) * NdsModel.FX


func flush() -> void:
	var detail: int = maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1
	_atlas.commit()
	for room: SubViewport in _rooms:
		room.size = Gen4Surface.SIZE * detail
		room.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_rooms[0].get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
