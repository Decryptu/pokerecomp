class_name Gen4TitleView
extends Node2D

## The models of a title screen (`TitleScreen_Render`), as background 0 of its surface: under the
## same two lights, and seen from where the page puts the camera. Each plays its files in a loop.

const HALF_VIEW: int = 0xB60
const NEAREST: float = 8.0
const FARTHEST: float = 4096.0 ## The cartridge's own planes hide nothing: its near one is at 0.
const WHITE := Vector3.ONE * 31.0
const TEN_BITS: int = 512 ## 1.0 in a light's way, which wraps round to -1.0.

var bodies: Array[Gen4ModelBody] = []
var still: bool = false ## They stay on the frame they are on.
var camera := Gen4MapViewCamera.new()
var _room := SubViewport.new()
var _atlas := NdsModelAtlas.new()
var _from: Vector3
var _target: Vector3
var _drawn: Array[Vector3] = [] ## The camera's two points and every body's, as they were on the last step.
var _count: int = 0 ## Of parts.
var _owners: Dictionary = {} ## Of the atlas's rows: twice the same model has rows for each.


func _init() -> void:
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_room.size = Gen4Surface.SIZE
	_room.handle_input_locally = false
	camera.environment = null
	camera.near = NEAREST
	camera.far = FARTHEST
	camera.set_half_view(HALF_VIEW * Gen4MapViewCamera.TURN)
	_room.add_child(camera)
	add_child(_room)
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = paint


static func on(surface: Gen4Surface, priority: int) -> Gen4TitleView:
	var out := Gen4TitleView.new()
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	return out


func add(files: Gen4Files, archive: StringName, member: int, movements: Array[int], at: Vector3 = Vector3.ZERO, shared: bool = false) -> Gen4ModelBody: ## [param shared]: as in [method NdsModelAtlas.add_model].
	var owner_name := StringName("%s %d" % [archive, member])
	if _owners.has(owner_name):
		owner_name = StringName("%s, %d" % [owner_name, bodies.size()])
	_owners[owner_name] = true
	var files_of: Array[PackedByteArray] = []
	for number: int in movements:
		files_of.append(files.unpacked(archive, number))
	var file: PackedByteArray = files.unpacked(archive, member)
	var body := Gen4ModelBody.new(_atlas, NdsModel.parse(file), _atlas.add_set(NdsTexture.open(file)), files_of, owner_name, shared, _count)
	_count += body.parts.size()
	body.at = at
	_room.add_child(body.place)
	bodies.append(body)
	return body


func outline(colours: Array[Vector3i]) -> void: ## `G3X_SetEdgeColorTable`, for a scene that has `G3X_EdgeMarking` on.
	camera.mark_edges(_atlas, colours, true)


func light(ways: Array[Vector3], colours: Array[Vector3] = [WHITE, WHITE]) -> void: ## `NNS_G3dGlbLightVector` and `NNS_G3dGlbLightColor`.
	_atlas.set_parameter(&"light_ways", PackedVector3Array([ten_bits(ways[0]), ten_bits(ways[1]), Vector3.ZERO, Vector3.ZERO]))
	_atlas.set_parameter(&"light_colours", PackedVector3Array([colours[0], colours[1], Vector3.ZERO, Vector3.ZERO]))


func light_as(area: Gen4MapViewLight, seconds: int) -> void: ## As a map is at this second of the day.
	area.apply([_atlas] as Array[NdsModelAtlas], seconds, true)


static func ten_bits(way: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for axis: int in 3:
		out[axis] = float(wrapi(floori(way[axis] * TEN_BITS), -TEN_BITS, TEN_BITS)) / TEN_BITS
	return out


func look(from: Vector3, target: Vector3) -> void:
	_from = from
	_target = target


func step() -> void: ## What is drawn on one step is seen on the next, as on the hardware: the first shows nothing, the second every file's first frame.
	visible = not _drawn.is_empty()
	if visible:
		camera.look_at_from_position(_drawn[0], _drawn[1])
		for index: int in bodies.size():
			bodies[index].place.position = _drawn[index + 2]
			_advance(bodies[index])
	_drawn = [_from, _target]
	for body: Gen4ModelBody in bodies:
		_drawn.append(body.at)


func _advance(body: Gen4ModelBody) -> void:
	if body.frame >= 0 and not still:
		body.player.step()
	if body.frame < 0 or not still:
		body.frame += 1
	if body.joints != null:
		body.frame %= body.joints.frames
	body.pose(camera.basis)


func flush() -> void:
	_atlas.commit()
	_room.size = Gen4Surface.SIZE * (maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_room.get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
