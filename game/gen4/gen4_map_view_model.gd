class_name Gen4MapViewModel
extends RefCounted

## One `build_model` or `room_model` ready to be put on maps: its triangles, its material rows and
## the animations `bm_anime_list` gives it. The ones that always run are shared by every copy, as
## on the cartridge; the others wait for [method Gen4MapViewProp.play].

const WAITS: int = 3 ## Either bit: only played when something asks, a door for one.
const BY_HOUR: int = 8 ## HeartGold: one animation for each part of the day.

var number: int = 0
var owner: StringName ## Of the rows every copy shares.
var model: NdsModel
var animations: Array[PackedByteArray] = []
var texture_set: int = -1
var shared: bool = false ## Lit with the scene's material colours, as props outdoors are.
var looping: bool = false
var by_hour: bool = false
var _hour: int = -1 ## Whose animation runs then.
var moving: bool = false ## A looping one has moving joints, so it cannot be part of a block's mesh.
var player: NdsModelPlayer
var baked := NdsModelMesh.new()
var materials: Array[ShaderMaterial] = []
var faces: bool = false ## It turns with the camera, all of it around [member pivot].
var pivot := Vector3.ZERO
var _pairs: Array[Vector2i] = [] ## `build_model_matshp`: the only (material, shape) pairs to draw, straight from the model's space.
var _atlas: NdsModelAtlas
var _mesh: ArrayMesh


## Null for no model. The area's own textures win over the ones in the model's file, which are now
## and then an older drawing (`Easy3D_BindTextureToResource`); [param set_number] is -1 without any.
static func open(atlas: NdsModelAtlas, which: int, file: PackedByteArray, set_number: int, use_scene: bool, in_file: int = 0) -> Gen4MapViewModel:
	var out := Gen4MapViewModel.new()
	out.model = NdsModel.parse(file, in_file)
	if out.model == null:
		return null
	out._atlas = atlas
	out.number = which
	out.shared = use_scene
	out.texture_set = set_number
	var own: NdsTexture = NdsTexture.open(file) if set_number < 0 else null
	if own != null:
		out.texture_set = atlas.add_set(own)
	return out


func set_pairs(table: PackedByteArray) -> void:
	if table.size() < 4 + number * 4 + 4 or number >= table.decode_u16(0):
		return
	var first: int = 4 + table.decode_u16(0) * 4 + table.decode_u16(4 + number * 4 + 2) * 4
	for index: int in table.decode_u16(4 + number * 4):
		_pairs.append(Vector2i(table.decode_u16(first + index * 4), table.decode_u16(first + index * 4 + 2)))


func set_animations(row: PackedByteArray, archive: Callable) -> void: ## [param archive] gives a `bm_anime` member.
	if row.size() < 20 or row[0] != 1:
		return
	for index: int in 4:
		var id: int = row.decode_s32(row.size() - 16 + index * 4)
		if id < 0:
			break
		animations.append(archive.call(id))
	by_hour = row.size() > 20 and row[1] & BY_HOUR != 0
	looping = row[1] & WAITS == 0 and row[2] == 0


func finish() -> void: ## Once the setters are done: the triangles, and the animations that never stop.
	owner = StringName("model:%d:%d" % [texture_set, number])
	if looping:
		for file: PackedByteArray in animations:
			moving = moving or NdsModelJoints.parse(file) != null
	bake(baked, owner, moving)
	if not looping or animations.is_empty():
		return
	player = NdsModelPlayer.new(_atlas, model, owner, texture_set, baked)
	for file: PackedByteArray in animations:
		player.add(file)


## The model's draws into [param into], with material rows of [param whose]'s own; [param thin] when they are to be faded.
func bake(into: NdsModelMesh, whose: StringName, jointed: bool, thin: bool = false) -> void:
	var rows: Array[Dictionary] = _atlas.add_model(model, texture_set, whose, shared)
	for index: int in rows.size():
		if _will_glow(model.materials[index]["name"]):
			rows[index] = rows[index].merged({"kinds": PackedInt32Array([NdsModelMesh.CUTOUT, NdsModelMesh.BLENDED])}, true)
	if thin:
		for index: int in rows.size():
			rows[index] = rows[index].merged({"kinds": PackedInt32Array([NdsModelMesh.BLENDED])}, true)
	var draws: Array[Dictionary] = []
	if _pairs.is_empty() or jointed:
		draws = model.pose()
		faces = model.faces_camera and model.nodes.size() == 1
		pivot = draws[0]["now"].place.origin if faces else Vector3.ZERO
	else:
		for pair: Vector2i in _pairs:
			if pair.x < model.materials.size() and pair.y < model.shapes.size():
				draws.append(model.single(pair.x, pair.y))
	into.add(model, draws, rows, jointed)


func _will_glow(material: String) -> bool: ## Whether an animation gives it a half see-through picture, as a lamp's at night.
	var textures: NdsTexture = _atlas.texture_set(texture_set)
	var pictures: Dictionary[String, bool] = {}
	for file: PackedByteArray in animations if textures != null else []:
		var animation: NdsModelAnimation = NdsModelAnimation.parse(file)
		var track: int = animation.materials.find(material) if animation != null and animation.kind == NdsModelAnimation.PICTURES else -1
		for frame: int in animation.frames if track >= 0 else 0:
			pictures[animation.picture(track, frame)[0]] = true
	return pictures.keys().any(func(picture: String) -> bool:
		var texture: int = textures.textures.find(picture)
		return texture >= 0 and textures.has_part_alpha(texture))


func is_alone() -> bool: ## No part of a block's mesh.
	return moving or faces


func mesh() -> ArrayMesh: ## For the copies that stand on their own; main thread.
	if _mesh == null:
		if moving:
			materials = _atlas.more_materials()
			var bones: PackedVector4Array = player.bones if player != null else PackedVector4Array()
			rest(materials, baked if bones.is_empty() else null, bones)
			if player != null:
				player.materials = materials
		_mesh = baked.mesh(materials if moving else _atlas.materials)
	return _mesh


func rest(made: Array[ShaderMaterial], shapes: NdsModelMesh, bones := PackedVector4Array()) -> void: ## Its joints where nothing moves them, or at [param bones].
	var there: PackedVector4Array = shapes.matrices(model.pose()) if shapes != null else bones
	for material: ShaderMaterial in made:
		material.set_shader_parameter(&"bones", there)


func step(hour: int) -> void: ## [param hour] is the part of the day, see [method Gen4MapViewLight.part_of_day].
	if player == null:
		return
	if by_hour and mini(hour, 3) != _hour:
		_hour = mini(hour, 3)
		for index: int in player.tracks.size():
			player.tracks[index].running = false
		if _hour < player.tracks.size():
			player.restart(_hour) ## Its pictures, over those of the last.
	player.step()


func rewind() -> void: ## `MapPropAnimation_GoToFirstFrame`, for what runs.
	for index: int in player.tracks.size() if player != null else 0:
		if player.tracks[index].running:
			player.restart(index)
