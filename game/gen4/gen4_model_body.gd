class_name Gen4ModelBody
extends RefCounted

## One model that stands on its own in a 3D scene, with the animation files that move it: those of its joints and of what
## nodes show are read at [member frame], the others are [member player]'s. What is translucent is drawn apart for each
## polygon number, in the order of the model's commands, after whatever has a lower rank.

const AROUND := AABB(Vector3.ONE * -4096.0, Vector3.ONE * 8192.0)
const OPAQUE: int = 31
const COVERS: String = "#ifdef BLENDED\n\thighp float cover" ## In the shader, where a material that is not opaque now is left to the blended group.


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


static var _programs: Dictionary = {}
static var _changing: Dictionary = {} ## The same, for materials that turn from opaque to not.
static var _gone: NdsModelPose.Matrix = _nothing()

var model: NdsModel
var player: NdsModelPlayer ## Of everything but the joints.
var joints: NdsModelJoints
var sight: NdsModelPlayer.Track ## Which nodes show, if that is animated.
var at: Vector3
var frame: int = -1
var parts: Array[Part] = []
var place := Node3D.new()


## [param textures] is the model's set in the atlas, [param owner] whose the atlas's rows are, [param rank] how many parts are
## drawn before these; [param shared] as in [method NdsModelAtlas.add_model].
func _init(atlas: NdsModelAtlas, of: NdsModel, textures: int, movements: Array[PackedByteArray], owner: StringName, shared: bool = false, rank: int = 0) -> void:
	model = of
	var rows: Array[Dictionary] = atlas.add_model(model, textures, owner, shared)
	player = NdsModelPlayer.new(atlas, model, owner, textures)
	for movement: PackedByteArray in movements:
		var moves: NdsModelJoints = NdsModelJoints.parse(movement)
		if moves != null:
			joints = moves
		else:
			player.add(movement)
	_divide(atlas, _over_time(rows), rank)


## The materials' rows, those an animation colours taking theirs as they are drawn, and being in every group they need as it
## makes them more or less opaque.
func _over_time(rows: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = rows.duplicate()
	for track: NdsModelPlayer.Track in player.tracks:
		if track.animation.kind == NdsModelAnimation.SHOWN:
			sight = track
			model.whole = true
		if track.animation.kind != NdsModelAnimation.COLOURS:
			continue
		for index: int in track.animation.materials.size():
			var alphas := Vector2i(OPAQUE, 0)
			for frame: int in track.animation.frames:
				var alpha: int = track.animation.colours(index, frame)[4]
				alphas = Vector2i(mini(alphas.x, alpha), maxi(alphas.y, alpha))
			for number: int in model.materials.size():
				if model.materials[number]["name"] == track.animation.materials[index]:
					out[number] = _grouped(rows[number], alphas)
	return out


static func _grouped(row: Dictionary, alphas: Vector2i) -> Dictionary: ## [param alphas]: the least and the most.
	var out: Dictionary = row.duplicate()
	var kinds := PackedInt32Array(row["kinds"])
	out["hidden"] = alphas.y == 0
	if alphas.y == OPAQUE and NdsModelMesh.CUTOUT not in kinds and NdsModelMesh.SOLID not in kinds:
		kinds.append(NdsModelMesh.CUTOUT)
	if alphas.x < OPAQUE and NdsModelMesh.BLENDED not in kinds:
		kinds.append(NdsModelMesh.BLENDED)
	out["kinds"] = kinds
	out["colour"] = NdsModelList.FROM_ROW
	out["changes"] = alphas.x < OPAQUE and alphas.y == OPAQUE
	return out


func _divide(atlas: NdsModelAtlas, rows: Array[Dictionary], rank: int) -> void:
	var draws: Array[Dictionary] = model.pose()
	var changes: bool = rows.any(func(row: Dictionary) -> bool: return row.get("changes", false))
	for draw: Dictionary in draws:
		var number: int = _number(model, draw)
		if parts.any(func(known: Part) -> bool: return known.number == number):
			continue
		var part := Part.new()
		part.number = number
		part.shapes.add(model, _numbered(model, draws, number), rows, true)
		part.materials = atlas.more_materials()
		part.materials[NdsModelMesh.BLENDED].shader = program(part.materials[NdsModelMesh.BLENDED].shader, number)
		for kind: int in ([NdsModelMesh.SOLID, NdsModelMesh.CUTOUT] if changes else []):
			part.materials[kind].shader = _program_that_changes(part.materials[kind].shader, kind)
		var node := MeshInstance3D.new()
		node.mesh = part.shapes.mesh(part.materials)
		node.custom_aabb = AROUND
		place.add_child(node)
		parts.append(part)
		for made: ShaderMaterial in part.materials:
			made.render_priority = rank + parts.size()


func sort_blended(camera: Transform3D, at_frame: int = 0) -> void: ## As in [NdsModelMesh], for good.
	var draws: Array[Dictionary] = model.pose(joints.pose(model, at_frame) if joints != null else {})
	for index: int in parts.size():
		parts[index].shapes.sort_blended(place.transform.affine_inverse() * camera, _numbered(model, draws, parts[index].number))
		(place.get_child(index) as MeshInstance3D).mesh = parts[index].shapes.mesh(parts[index].materials)


static func _number(model: NdsModel, draw: Dictionary) -> int:
	return int(model.materials[draw["material"]]["attributes"]) >> 24 & 63


static func _numbered(model: NdsModel, draws: Array[Dictionary], number: int) -> Array[Dictionary]:
	return draws.filter(func(draw: Dictionary) -> bool: return _number(model, draw) == number)


static func program(plain: Shader, number: int) -> Shader: ## For what is translucent and has that number.
	var key: Array = [plain, number]
	if number != 0 and not _programs.has(key):
		var out := Shader.new()
		var own: int = 2 if plain.code.contains(NdsModelShader.ONCE % 2) else 1
		out.code = plain.code.replace(NdsModelShader.ONCE % own, NdsModelShader.ONCE % (own + number))
		_programs[key] = out
	return _programs[key] if number != 0 else plain


static func _program_that_changes(plain: Shader, kind: int) -> Shader:
	if not _changing.has(kind):
		var out := Shader.new()
		out.code = plain.code.replace(COVERS, "#ifndef BLENDED\n\tif (solid < 0.99) {\n\t\tdiscard;\n\t}\n#endif\n" + COVERS)
		_changing[kind] = out
	return _changing[kind]


func tint(towards: Vector4) -> void: ## Its textures' colours, by the last of the four; the others are of five bits.
	for part: Part in parts:
		for made: ShaderMaterial in part.materials:
			made.set_shader_parameter(&"tint", towards)


func pose(facing: Basis) -> void: ## As its files have it at [member frame]; [param facing] is the camera's, for the nodes that turn to it.
	stand(joints.pose(model, frame) if joints != null else {}, facing)


func stand(moved: Dictionary, facing: Basis) -> void: ## With those nodes as [method NdsModelJoints.pose] says.
	var draws: Array[Dictionary] = model.pose(moved, place.basis.orthonormalized().inverse() * facing)
	if sight != null:
		_hide(draws)
	for part: Part in parts:
		var bones: PackedVector4Array = part.shapes.matrices(_numbered(model, draws, part.number))
		for made: ShaderMaterial in part.materials:
			made.set_shader_parameter(&"bones", bones)


func _hide(draws: Array[Dictionary]) -> void: ## What the nodes hide at this frame comes down to a point.
	for draw: Dictionary in draws:
		if not sight.animation.shown(draw["node"], sight.frame):
			draw["now"] = _gone
			(draw["stack"] as Array).fill(_gone)


static func _nothing() -> NdsModelPose.Matrix:
	var out := NdsModelPose.Matrix.new()
	out.place = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	return out
