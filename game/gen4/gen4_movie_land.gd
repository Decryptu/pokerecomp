class_name Gen4MovieLand
extends Gen4CutsceneView

## The maps an opening movie flies over: models that do not move, whose textures are in a file of their own, all in the
## light the movie sets for them.

const LIGHTS: int = 13 ## `NNS_G3dGlbPolygonAttr`: which of the four they are under, whatever their files say.
const LIGHT_MASK: int = 15
const WAYS: Array[Vector3] = [Vector3(-2043, -3548, 110), Vector3.ZERO, Vector3(0, 0, 4096), Vector3(0, 0, 4096)] ## In 4096ths.
const COLOURS: Array[Vector3] = [Vector3(24, 24, 18), Vector3.ZERO, Vector3(2, 2, 12), Vector3(31, 31, 31)]
const MATERIAL: Array[Vector3i] = [Vector3i(16, 16, 16), Vector3i(10, 12, 12), Vector3i(18, 18, 18), Vector3i(14, 14, 14)] ## Diffuse, ambient, specular, emission.
const ANGLE: int = -0x29FE
const DISTANCE: int = 0x29AEC1
const CLIP := Vector2(150, 900)
const BY_DISTANCE := Vector3(0, 0, 8) ## `GX_BUFFERMODE_W`: a unit is so much depth.

var target := Vector3i.ZERO ## What the camera looks at, in 4096ths.
var turned: int = 0 ## The camera, about the vertical.
var half_view: int = 0
var _ground := MeshInstance3D.new()


func _init() -> void:
	super()
	_room.add_child(_ground)
	_ground.custom_aabb = Gen4ModelBody.AROUND
	outline(NdsEdgeLines.BLACK_FIRST)


static func on_background(surface: Gen4Surface, priority: int) -> Gen4MovieLand:
	var out := Gen4MovieLand.new()
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	return out


func lay(files: Gen4Files, archive: StringName, textures: int, models: Array) -> void: ## In place of the last. Its people face the camera as it is now, which only moves along.
	clear()
	_light()
	var pictures: int = _atlas.add_set(NdsTexture.open(files.unpacked(archive, textures)))
	var shapes := NdsModelMesh.new()
	for member: int in models:
		var model: NdsModel = NdsModel.parse(files.unpacked(archive, member))
		for material: Dictionary in model.materials:
			material["attributes"] = int(material["attributes"]) & ~LIGHT_MASK | LIGHTS
		shapes.add(model, model.pose({}, camera.basis), _atlas.add_model(model, pictures, StringName(str(member)), true))
	_ground.mesh = shapes.mesh(_atlas.materials)


func _light() -> void:
	_atlas.set_parameter(&"light_ways", PackedVector3Array(WAYS.map(func(way: Vector3) -> Vector3: return ten_bits(way / Gen4MapViewCamera.UNITS))))
	_atlas.set_parameter(&"light_colours", PackedVector3Array(COLOURS))
	_atlas.set_scene_colours(PackedInt32Array(MATERIAL.map(func(five: Vector3i) -> int: return five.x | five.y << 5 | five.z << 10)))


func fog(slope: int, offset: int, colour: Color, table: PackedByteArray) -> void: ## `G3X_SetFog`, on what [method lay] last put there.
	Gen4MapView.fog_in(_atlas, {"slope": slope, "offset": offset, "colour": colour, "table": table}, BY_DISTANCE)


func watch() -> void: ## Sends the camera where the members have it.
	aim(target, DISTANCE, Vector2i(ANGLE, turned), half_view, CLIP)


func turn_head(by: int) -> void: ## `Camera_AdjustAngleAroundSelf`
	watch()
	var stood: Vector3 = camera.position
	turned += by
	watch()
	target += Vector3i((stood - camera.position) * Gen4MapViewCamera.UNITS)
