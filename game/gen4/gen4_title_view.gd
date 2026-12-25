class_name Gen4TitleView
extends Node2D

## The models of a title screen (`TitleScreen_Render`), as background 0 of its surface: under the
## same two lights, and seen from where the page puts the camera. Each plays its files in a loop.

const HALF_VIEW: int = 0xB60
const NEAREST: float = 8.0
const FARTHEST: float = 4096.0 ## The cartridge's own planes hide nothing: its near one is at 0.
const AROUND := AABB(Vector3.ONE * -FARTHEST, Vector3.ONE * FARTHEST * 2.0)
const WHITE := Vector3.ONE * 31.0
const TEN_BITS: int = 512 ## 1.0 in a light's way, which wraps round to -1.0.


class Shapes extends NdsModelMesh: ## These display lists change matrix hundreds of times, but between a few: each goes to the shader once.
	var _draws: Array[Dictionary] = []
	var _known: Dictionary = {} ## `[matrix, scale]` to its number.


	func add(model: NdsModel, draws: Array[Dictionary], rows: Array[Dictionary], jointed: bool = false) -> void:
		_draws = draws
		super(model, draws, rows, jointed)


	func _name_bones(list: NdsModelList, draw: int) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(list.places.size())
		for index: int in list.runs.size():
			var run: Dictionary = list.runs[index]
			var last: int = list.runs[index + 1]["from"] if index + 1 < list.runs.size() else list.places.size()
			var key: Array = [_matrix(_draws[draw], run["slot"]), run["scale"]]
			if not _known.has(key):
				_known[key] = bones.size()
				bones.append({"draw": draw, "slot": run["slot"], "scale": run["scale"]})
			for at: int in range(run["from"], last):
				out[at] = Vector2(_known[key], 0.0)
		return out


class Part extends RefCounted: ## What has one polygon number: the hardware blends no translucent polygon over another of its own number.
	var number: int = 0
	var shapes := Shapes.new()
	var materials: Array[ShaderMaterial] = []


class Body extends RefCounted:
	var model: NdsModel
	var player: NdsModelPlayer ## Of everything but the joints.
	var joints: NdsModelJoints
	var at: Vector3
	var frame: int = -1
	var parts: Array[Part] = []
	var place := Node3D.new()


static var _programs: Dictionary = {}

var bodies: Array[Body] = []
var camera := Gen4MapViewCamera.new()
var _room := SubViewport.new()
var _atlas := NdsModelAtlas.new()
var _from: Vector3
var _target: Vector3
var _drawn: Array[Vector3] = [] ## The camera's two points and every body's, as they were on the last step.
var _count: int = 0 ## Of parts.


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


func add(files: Gen4Files, archive: StringName, member: int, movements: Array[int], at: Vector3 = Vector3.ZERO) -> Body:
	var body := Body.new()
	var file: PackedByteArray = files.unpacked(archive, member)
	var owner_name := StringName("%s %d" % [archive, member])
	body.model = NdsModel.parse(file)
	var textures: int = _atlas.add_set(NdsTexture.open(file))
	var rows: Array[Dictionary] = _atlas.add_model(body.model, textures, owner_name, false)
	body.player = NdsModelPlayer.new(_atlas, body.model, owner_name, textures)
	for number: int in movements:
		var movement: PackedByteArray = files.unpacked(archive, number)
		var joints: NdsModelJoints = NdsModelJoints.parse(movement)
		if joints != null:
			body.joints = joints
		else:
			body.player.add(movement)
	body.at = at
	_room.add_child(body.place)
	_divide(body, rows)
	bodies.append(body)
	return body


func _divide(body: Body, rows: Array[Dictionary]) -> void:
	var draws: Array[Dictionary] = body.model.pose()
	for draw: Dictionary in draws:
		var number: int = _number(body.model, draw)
		if body.parts.any(func(known: Part) -> bool: return known.number == number):
			continue
		var part := Part.new()
		part.number = number
		part.shapes.add(body.model, _numbered(body.model, draws, number), rows, true)
		part.materials = _atlas.more_materials()
		part.materials[NdsModelMesh.BLENDED].shader = _program(part.materials[NdsModelMesh.BLENDED].shader, number)
		var node := MeshInstance3D.new()
		node.mesh = part.shapes.mesh(part.materials)
		node.custom_aabb = AROUND
		body.place.add_child(node)
		body.parts.append(part)
		_count += 1
		for made: ShaderMaterial in part.materials:
			made.render_priority = _count


static func _number(model: NdsModel, draw: Dictionary) -> int:
	return int(model.materials[draw["material"]]["attributes"]) >> 24 & 63


static func _numbered(model: NdsModel, draws: Array[Dictionary], number: int) -> Array[Dictionary]:
	return draws.filter(func(draw: Dictionary) -> bool: return _number(model, draw) == number)


static func _program(plain: Shader, number: int) -> Shader:
	if number != 0 and not _programs.has(number):
		var out := Shader.new()
		out.code = plain.code.replace(NdsModelShader.ONCE % 1, NdsModelShader.ONCE % (number + 1))
		_programs[number] = out
	return _programs[number] if number != 0 else plain


func light(ways: Array[Vector3], colours: Array[Vector3] = [WHITE, WHITE]) -> void: ## `NNS_G3dGlbLightVector` and `NNS_G3dGlbLightColor`.
	_atlas.set_parameter(&"light_ways", PackedVector3Array([ten_bits(ways[0]), ten_bits(ways[1]), Vector3.ZERO, Vector3.ZERO]))
	_atlas.set_parameter(&"light_colours", PackedVector3Array([colours[0], colours[1], Vector3.ZERO, Vector3.ZERO]))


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
	for body: Body in bodies:
		_drawn.append(body.at)


func _advance(body: Body) -> void:
	if body.frame >= 0:
		body.player.step()
	body.frame += 1
	if body.joints != null:
		body.frame %= body.joints.frames
	_pose(body)


func _pose(body: Body) -> void:
	var joints: Dictionary = body.joints.pose(body.model, body.frame) if body.joints != null else {}
	var draws: Array[Dictionary] = body.model.pose(joints, body.place.basis.inverse() * camera.basis)
	for part: Part in body.parts:
		var bones: PackedVector4Array = part.shapes.matrices(_numbered(body.model, draws, part.number))
		for made: ShaderMaterial in part.materials:
			made.set_shader_parameter(&"bones", bones)


func flush() -> void:
	_atlas.commit()
	_room.size = Gen4Surface.SIZE * (maxi(roundi(get_canvas_transform().get_scale().x), 1) if is_inside_tree() else 1)
	_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_room.get_texture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
