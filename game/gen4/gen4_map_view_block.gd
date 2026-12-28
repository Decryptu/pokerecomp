class_name Gen4MapViewBlock
extends Node3D

## One 32 by 32 tile block of a map: `land_data.c`'s ground and props as a single mesh, made on a worker thread by [method build] and put in the scene
## by [method attach]. Props that move on their own, or that something plays with, stand beside it.

const UNDER := Vector3(0.2, -0.2, 0.0) ## How far the second ground is off, less than a pixel of the DS.

var cell := Vector2i.ZERO
var span: float = Gen4MapView.BLOCK
var corner := Vector3.INF ## Where a floor's block begins instead, in DS units; it has no props.
var seen_from: Transform3D ## The camera, were it over the middle.
var land: Gen4Land
var area: Gen4MapViewArea
var entered: Gen4MapViewArea ## That of the place where the player is, whose props Unova lays on its neighbours too.
var props: Array[Gen4MapViewProp] = []
var _atlas: NdsModelAtlas
var _mesh: ArrayMesh
var _under: ArrayMesh
var _ground := NdsModelMesh.new() ## The land alone, for when a prop has to leave the mesh.
var _instance: MeshInstance3D
var _stale: bool = false


## [param areas] are the areas to try, the likeliest first: the ground of a zone nobody warped to is drawn with the textures of its own area.
func build(files: Gen4Files, atlas: NdsModelAtlas, member: int, altitude: int, areas: Callable) -> void:
	_atlas = atlas
	land = _read(files.member(&"land_data", member))
	var model: NdsModel = NdsModel.parse(land.model)
	area = areas.call(model, cell)
	entered = areas.call(null, cell)
	position = Vector3(cell.x + 0.5, 0.0, cell.y + 0.5) * span
	position.y = altitude * Gen4MapView.STOREY
	if is_floor():
		position = corner + Vector3(0.5, 0.0, 0.5) * Gen4MapView.BLOCK
	if model != null:
		_bake(model)
	if not is_floor():
		_lay_props()
	_mesh = _gather()
	_under = _ground.opaque().mesh(_atlas.materials)


func _bake(model: NdsModel) -> void:
	area.bake_land(model, _ground)


func _read(bytes: PackedByteArray) -> Gen4Land:
	return Gen4Land.parse(bytes)


func _lay_props() -> void:
	for index: int in land.props.size():
		var prop: Gen4MapViewProp = _prop(land.props[index])
		if prop != null:
			prop.index = index
			props.append(prop)


func is_floor() -> bool: ## One of [method Gen4MapView.add_floor]'s.
	return corner != Vector3.INF


func _prop(record: Dictionary) -> Gen4MapViewProp: ## `LandData_RenderMapProps` leaves the block's height and the record's rotation out.
	var model: Gen4MapViewModel = area.model(record["model"])
	if model == null:
		return null
	var out := Gen4MapViewProp.new()
	out.setup(_atlas, record["model"], model)
	out.position = record["position"] + Vector3(position.x, 0.0, position.z)
	out.stretch = record["scale"]
	return out


func _gather() -> ArrayMesh:
	var all := NdsModelMesh.new()
	all.append(_ground, Transform3D.IDENTITY)
	for prop: Gen4MapViewProp in props:
		if prop.node == null and not prop.model.is_alone():
			all.append(prop.model.baked, prop.place().translated(-position))
	all.sort_blended(seen_from)
	return all.mesh(_atlas.materials)


## The ground is drawn a second time a little off and behind, under everything: where a long edge meets two short ones the renderer leaves a pixel out
## now and then, and the black behind it would twinkle as the camera moves.
func attach(backing: ShaderMaterial) -> void:
	_instance = _stand(_mesh)
	var under: MeshInstance3D = _stand(_under)
	under.material_override = backing
	under.position = UNDER
	for prop: Gen4MapViewProp in props:
		if prop.model.is_alone():
			prop.stand(self)


func _stand(mesh: ArrayMesh) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


func free_prop(prop: Gen4MapViewProp) -> void: ## Takes it out of the mesh so that it can change alone.
	if prop.node == null:
		prop.stand(self)
		_stale = true


func step(facing: Basis) -> void: ## [param facing] is the camera's.
	if _stale:
		_stale = false
		_mesh = _gather()
		_instance.mesh = _mesh
	for prop: Gen4MapViewProp in props:
		if prop.node != null:
			prop.step(facing)


func leave() -> void:
	for prop: Gen4MapViewProp in props:
		prop.leave()
	queue_free()
