class_name Gen4HeartGoldSafariModel
extends Node2D
## An object of the Safari Zone as its list shows it (`ov108_021E8F00`): a building of the map, seen from the south and
## as far off as its own row says, as background 0 of its surface.

const VIEWS: StringName = &"table/safari_views"
const ROW: int = 8
const DOWN: int = 0xDD62 ## The camera's lean, in 65536ths of a turn.
const HALF_VIEW: int = 0x5C1
const NEAREST: float = 100.0
const FARTHEST: float = 1200.0
const LIGHT_WAYS: Array[Vector3] = [Vector3(-296.0, -296.0, -296.0) / 512.0, Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN] ## Nobody sets any: as `NNS_G3dGlbInit` leaves them.
const LIGHT_COLOURS: Array[Vector3] = [Vector3(31.0, 31.0, 31.0), Vector3(31.0, 0.0, 0.0), Vector3(0.0, 31.0, 0.0), Vector3(0.0, 0.0, 31.0)]
const AROUND := AABB(Vector3.ONE * -512.0, Vector3.ONE * 1024.0)

var _files: Gen4Files
var _views: PackedByteArray
var _room := SubViewport.new()
var _camera := Gen4MapViewCamera.new()
var _body := MeshInstance3D.new()
var _atlas: NdsModelAtlas
var _model: Gen4MapViewModel


func _init(files: Gen4Files) -> void:
	_files = files
	_views = files.member(VIEWS)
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
	_camera.set_angles(Vector3(DOWN, 0.0, 0.0) * Gen4MapViewCamera.TURN)
	_body.custom_aabb = AROUND
	_room.add_child(_camera)
	_room.add_child(_body)
	add_child(_room)


static func on(surface: Gen4Surface, priority: int, files: Gen4Files) -> Gen4HeartGoldSafariModel:
	var out := Gen4HeartGoldSafariModel.new(files)
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	return out


func show_object(object: int, gender: int) -> void: ## Nothing for a negative one.
	visible = object >= 0
	if not visible:
		return
	var number: int = Gen4SafariAreas.model(object, gender)
	_atlas = NdsModelAtlas.new(256)
	_atlas.set_parameter(&"light_ways", PackedVector3Array(LIGHT_WAYS))
	_atlas.set_parameter(&"light_colours", PackedVector3Array(LIGHT_COLOURS))
	_camera.mark_edges(_atlas, NdsEdgeLines.BLACK_FIRST, true)
	_model = Gen4MapViewModel.open(_atlas, number, _files.member(&"build_model", number), -1, false)
	_model.set_animations(_files.member(&"bm_anime_list", number), func(id: int) -> PackedByteArray: return _files.member(&"bm_anime", id))
	if _model.by_hour:
		_model.animations.clear()
	_model.finish()
	_body.mesh = _model.mesh()
	_camera.set_distance(float(_views.decode_u16(object * ROW)))
	_body.position = -Vector3(_views.decode_s16(object * ROW + 2), _views.decode_s16(object * ROW + 4), _views.decode_s16(object * ROW + 6))


func step() -> void:
	if visible:
		_model.step(0)


func flush() -> void:
	if not visible or _atlas == null:
		return
	_atlas.commit()
	_room.size = Gen4Surface.SIZE * (maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_room.get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
