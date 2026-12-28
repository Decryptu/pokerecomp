class_name Gen5View
extends Gen4TitleView

## Models seen as `ica_anim.c` moves the camera: along a [NdsCurve], [member pace] frames of it and of theirs to a step.

const LIGHT: float = 4095.0 / 4096.0
const WAYS: Array[Vector3] = [Vector3(LIGHT, -LIGHT / 2.0, -LIGHT), Vector3.ONE * -LIGHT, Vector3.ONE * -LIGHT, Vector3.ONE * -LIGHT]
const CROSSED: Array[Vector3] = [Vector3.ONE * -LIGHT, Vector3(LIGHT, -LIGHT, -LIGHT), Vector3.ONE * -LIGHT, Vector3.ONE * -LIGHT] ## The other scenes'.
const FRAMES: int = 2 ## To a step.

var curve: NdsCurve
var other: Other ## The same scene on the other screen.


static func over(surface: Gen4Surface, priority: int, half_view: float = 30.0) -> Gen5View:
	var out := Gen5View.new()
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	out.pace = FRAMES
	out.camera.near = 0.1
	out.camera.far = 2048.0
	out.camera.set_half_view(deg_to_rad(half_view))
	out.light(WAYS)
	return out


func follow(bytes: PackedByteArray) -> void:
	curve = NdsCurve.new(bytes)


func seek(frame: int) -> void: ## Everything at once.
	if curve != null:
		curve.frame = frame
	for body: Gen4ModelBody in bodies:
		pose(body, frame)


static func pose(body: Gen4ModelBody, frame: int) -> void:
	body.frame = frame % body.joints.frames if body.joints != null else frame
	for track: int in body.player.tracks.size():
		body.player.seek(track, frame % maxi(body.player.tracks[track].animation.frames, 1))


static func hold(body: Gen4ModelBody, frame: int) -> void: ## The same, each of its animations staying on its last frame.
	if body.joints != null:
		body.frame = mini(frame, body.joints.frames - 1)
	for track: int in body.player.tracks.size():
		body.player.seek(track, frame)


static func length_of(body: Gen4ModelBody) -> int: ## Frames of its longest animation.
	var out: int = body.joints.frames if body.joints != null else 0
	for track: NdsModelPlayer.Track in body.player.tracks:
		out = maxi(out, track.animation.frames)
	return out


func place(thing: Node3D) -> void: ## Something besides the models, such as particles.
	_room.add_child(thing)


func step() -> void:
	if curve != null:
		see_from(on_curve(curve))
		curve.frame = mini(curve.frame + pace, curve.frames - 1)
	super()
	if other != null:
		other.visible = visible
		other.camera.transform = camera.transform


static func on_curve(path: NdsCurve) -> Transform3D: ## `GFL_G3DCurveApplyCamera`: turned about X, then Y, then Z.
	var turn: Vector3 = path.turn() * (PI / 180.0)
	return Transform3D(Basis(Vector3.BACK, turn.z) * Basis(Vector3.UP, turn.y) * Basis(Vector3.RIGHT, turn.x), path.place())


func show_on(surface: Gen4Surface, priority: int) -> void: ## A second screen for it, to be tilted another way.
	_room.own_world_3d = false
	_room.world_3d = World3D.new()
	other = Other.new(_room.world_3d, camera)
	other.material = material
	other.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(other)


## A camera of its own in the world of another view.
class Other:
	extends Node2D

	var camera := Gen4MapViewCamera.new()
	var _room := SubViewport.new()


	func _init(world: World3D, like: Gen4MapViewCamera) -> void:
		_room.world_3d = world
		_room.transparent_bg = true
		_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_room.size = Gen4Surface.SIZE
		_room.handle_input_locally = false
		camera.environment = null
		camera.near = like.near
		camera.far = like.far
		camera.set_half_view(like.half_view)
		_room.add_child(camera)
		add_child(_room)


	func flush() -> void:
		_room.size = Gen4Surface.SIZE * (maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1)
		_room.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()


	func _draw() -> void:
		draw_texture_rect(_room.get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
