class_name NdsModelMesh
extends RefCounted

## Triangles ready for the renderer, gathered from any number of models in three groups: solid, cut out (some texels empty) and blended. Every
## material is a row of one [NdsModelAtlas], so a whole map block is at most three draws however many textures it has.

enum { SOLID, CUTOUT, BLENDED }

const KINDS: int = 3
const LINE: float = 0.0015 ## Of the screen, as far off as the camera of a map is.
const LIMIT: int = 64 ## Matrices one jointed model can hand the shader.

static var _no_turns: Array[Basis] = []

var places: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var texels: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
var shades: Array[PackedInt64Array] = [PackedInt64Array(), PackedInt64Array(), PackedInt64Array()]
var corners: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
var joints: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()] ## Which matrix moves each vertex; empty when nothing moves.
var bones: Array[Dictionary] = [] ## `{draw, slot, scale}` of each matrix, for [method matrices].


## [param rows] is what [method NdsModelAtlas.add_model] gave for the model's materials. With
## [param jointed] the vertices stay in their nodes' own space and name the matrix to use.
func add(model: NdsModel, draws: Array[Dictionary], rows: Array[Dictionary], jointed: bool = false) -> void:
	for number: int in draws.size():
		var draw: Dictionary = draws[number]
		var row: Dictionary = rows[draw["material"]]
		if row["hidden"]:
			continue
		var shape: Dictionary = model.shapes[draw["shape"]]
		var list := NdsModelList.new()
		list.decode(model.file, shape["at"], shape["size"], row["row"], row["colour"], _no_turns if jointed else _turns(draw))
		var bone: PackedVector2Array = _name_bones(list, number) if jointed else PackedVector2Array()
		var moved: PackedVector3Array = list.places if jointed else _moved(list, draw)
		for kind: int in row["kinds"]:
			_put(kind, moved, list.texels, list.shades, list.corners, row["double"])
			joints[kind].append_array(bone)


func _put(kind: int, at: PackedVector3Array, texel: PackedVector2Array, shade: PackedInt64Array, corner: PackedInt32Array, double: bool) -> void:
	var base: int = places[kind].size()
	places[kind].append_array(at)
	texels[kind].append_array(texel)
	shades[kind].append_array(shade)
	var out: PackedInt32Array = corners[kind]
	var from: int = out.size()
	out.resize(from + corner.size())
	for index: int in corner:
		out[from] = base + index
		from += 1
	corners[kind] = out
	if double:
		var back: PackedInt32Array = out.slice(from - corner.size())
		back.reverse()
		corners[kind].append_array(back)


func append(other: NdsModelMesh, place: Transform3D) -> void: ## Normals turn with it, but a base scale leaves them alone on the DS.
	var turn: Basis = place.basis.orthonormalized()
	for kind: int in KINDS:
		if not other.corners[kind].is_empty():
			var lights: PackedInt64Array = other.shades[kind] if turn.is_equal_approx(Basis.IDENTITY) else _turned(other.shades[kind], turn)
			_put(kind, place * other.places[kind], other.texels[kind], lights, other.corners[kind], false)


static func _turned(shade: PackedInt64Array, turn: Basis) -> PackedInt64Array:
	var bytes: PackedByteArray = shade.to_byte_array()
	for at: int in range(0, bytes.size(), 8):
		if int(bytes.decode_half(at + 6)) & 1 == 1:
			var normal: Vector3 = turn * Vector3(bytes.decode_half(at), bytes.decode_half(at + 2), bytes.decode_half(at + 4))
			for axis: int in 3:
				bytes.encode_half(at + axis * 2, normal[axis])
	return bytes.to_int64_array()


func is_empty() -> bool:
	return corners[SOLID].is_empty() and corners[CUTOUT].is_empty() and corners[BLENDED].is_empty()


func opaque() -> NdsModelMesh: ## Everything but the blended group, as one cut out group.
	var out := NdsModelMesh.new()
	for kind: int in [SOLID, CUTOUT]:
		out._put(CUTOUT, places[kind], texels[kind], shades[kind], corners[kind], false)
	return out


## Puts the blended polygons in the order of `GX_SORTMODE_AUTO`: whose lowest corner is highest on the screen first, then
## whose highest is. As only the first of them shows at any one place, that says which. It is done once, as [param camera]
## sees them; what is jointed counts as [param draws] pose it.
func sort_blended(camera: Transform3D, draws: Array[Dictionary] = []) -> void:
	var order: PackedInt32Array = corners[BLENDED]
	var stand: PackedVector3Array = places[BLENDED]
	if not joints[BLENDED].is_empty():
		stand = PackedVector3Array()
		for vertex: int in places[BLENDED].size():
			var bone: Dictionary = bones[int(joints[BLENDED][vertex].x)]
			stand.append(_place(draws[bone["draw"]], bone["slot"], bone["scale"]) * places[BLENDED][vertex])
	var sight: Transform3D = camera.affine_inverse()
	var ranks: Array[Vector3] = []
	var at: int = 0
	while at < order.size():
		var size: int = 6 if _is_quad(order, at) else 3
		var span := Vector2(INF, -INF)
		for index: int in size:
			var seen: Vector3 = sight * stand[order[at + index]]
			var down: float = snappedf(seen.y / minf(seen.z, -1.0), LINE)
			span = Vector2(minf(span.x, down), maxf(span.y, down))
		ranks.append(Vector3(span.y, span.x, at))
		at += size
	ranks.sort()
	var out := PackedInt32Array()
	out.resize(order.size())
	var to: int = 0
	for rank: Vector3 in ranks:
		var from: int = int(rank.z)
		var size: int = 6 if _is_quad(order, from) else 3
		for index: int in size:
			out[to + index] = order[from + index]
		to += size
	corners[BLENDED] = out


static func _is_quad(order: PackedInt32Array, at: int) -> bool: ## Two triangles with a side in common, as [NdsModelList] cuts one.
	return at + 5 < order.size() and (order[at] == order[at + 3] and order[at + 2] == order[at + 4] or order[at + 1] == order[at + 3] and order[at + 2] == order[at + 5])


func mesh(materials: Array[ShaderMaterial]) -> ArrayMesh: ## One surface a group that has any triangle; safe off the main thread.
	var out := ArrayMesh.new()
	for kind: int in KINDS:
		if corners[kind].is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = places[kind]
		arrays[Mesh.ARRAY_TEX_UV] = texels[kind]
		arrays[Mesh.ARRAY_CUSTOM0] = shades[kind].to_byte_array()
		arrays[Mesh.ARRAY_INDEX] = corners[kind]
		if not joints[kind].is_empty():
			arrays[Mesh.ARRAY_TEX_UV2] = joints[kind]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.surface_set_material(out.get_surface_count() - 1, materials[kind])
	return out


## Three rows a matrix for the shader's `bones`, from the same draws in a new pose. One inside out, which no turn gives, faces the camera.
func matrices(draws: Array[Dictionary]) -> PackedVector4Array:
	var out := PackedVector4Array()
	for bone: Dictionary in bones:
		var place: Transform3D = _place(draws[bone["draw"]], bone["slot"], bone["scale"])
		var basis: Basis = place.basis * (-1.0 if _matrix(draws[bone["draw"]], bone["slot"]).tilts else 1.0)
		out.append(Vector4(basis.x.x, basis.y.x, basis.z.x, place.origin.x))
		out.append(Vector4(basis.x.y, basis.y.y, basis.z.y, place.origin.y))
		out.append(Vector4(basis.x.z, basis.y.z, basis.z.z, place.origin.z))
	out.resize(LIMIT * 3)
	return out


static func _matrix(draw: Dictionary, slot: int) -> NdsModelPose.Matrix:
	return draw["now"] if slot < 0 else draw["stack"][slot]


static func _place(draw: Dictionary, slot: int, scale: Vector3) -> Transform3D:
	return _matrix(draw, slot).place * Transform3D(Basis.from_scale(scale * NdsModel.FX), Vector3.ZERO)


static func _turns(draw: Dictionary) -> Array[Basis]:
	var out: Array[Basis] = []
	var turned: bool = false
	for slot: int in draw["stack"].size():
		out.append(_matrix(draw, slot).turn)
		turned = turned or out[-1] != Basis.IDENTITY
	out.append(_matrix(draw, -1).turn)
	return out if turned or out[-1] != Basis.IDENTITY else _no_turns


static func _moved(list: NdsModelList, draw: Dictionary) -> PackedVector3Array:
	if list.runs.size() == 1:
		return _place(draw, list.runs[0]["slot"], list.runs[0]["scale"]) * list.places
	var out := PackedVector3Array()
	for index: int in list.runs.size():
		var run: Dictionary = list.runs[index]
		var last: int = list.runs[index + 1]["from"] if index + 1 < list.runs.size() else list.places.size()
		out.append_array(_place(draw, run["slot"], run["scale"]) * list.places.slice(run["from"], last))
	return out


func _name_bones(list: NdsModelList, draw: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(list.places.size())
	for index: int in list.runs.size():
		var run: Dictionary = list.runs[index]
		var last: int = list.runs[index + 1]["from"] if index + 1 < list.runs.size() else list.places.size()
		var bone: Dictionary = {"draw": draw, "slot": run["slot"], "scale": run["scale"]}
		var number: int = bones.find(bone)
		if number < 0 and last > int(run["from"]):
			number = bones.size()
			bones.append(bone)
		for at: int in range(run["from"], last):
			out[at] = Vector2(number, 0.0)
	return out
