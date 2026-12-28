class_name NdsModel
extends RefCounted

## An NSBMD: nodes, materials, shapes and the render commands (`SBC`) that put them together. Matrices are the DS' own, rows as [Basis] axes, so a
## vector goes through them the same way. [method pose] walks the commands once and says which matrix each run of a shape is drawn with;
## [NdsModelMesh] turns the display lists into triangles.

const BLOCK_MAGIC: String = "MDL0"
const FX: float = 1.0 / 4096.0
const INFO: int = 0x14
const NODES: int = 0x40
const NO_SHIFT: int = 1 ## A node record's flags.
const NO_TURN: int = 2
const NO_SCALE: int = 4
const PIVOT: int = 8
const TEXTURE_SCALE_ONE: int = 2 ## A material's.
const TEXTURE_TURN_NONE: int = 4
const TEXTURE_SHIFT_NONE: int = 8
const TEXTURE_EFFECT: int = 0x2000
const BY_VERTEX: int = 3 ## A texture coordinate mode: the place in the world makes it.
const VERTEX_COLOUR: int = 0x8000 ## In the diffuse word: the diffuse colour is also the vertex colour to start from.
const STACK: int = 32
## `pivotUtil_`: for each place of the one in a rotation, where its four other cells sit.
const PIVOTS: Array[int] = [
	4, 5, 7, 8, 3, 5, 6, 8, 3, 4, 6, 7, 1, 2, 7, 8, 0, 2, 6, 8, 0, 1, 6, 7, 1, 2, 4, 5, 0, 2, 3, 5, 0, 1, 3, 4,
]

var name: String = ""
var nodes: Array[Dictionary] = [] ## `{name, shift: Vector3, turn: Basis, scale: Vector3}`.
var materials: Array[Dictionary] = [] ## See [method _material].
var shapes: Array[Dictionary] = [] ## `{name, at, size}`, a display list in [member file].
var file := PackedByteArray()
var box := AABB() ## What the game takes it to fill when it asks whether any of it is in sight.
var faces_camera: bool = false ## Known after a [method pose]: some node turns with the camera,
var stands_up: bool = false ## upright.
var whole: bool = false ## Whether [method pose] also gives what its nodes hide at rest, for an animation that shows it.
var _commands: int = 0
var _binds: int = 0
var _scale: float = 1.0


static func parse(bytes: PackedByteArray, number: int = 0) -> NdsModel: ## Null when there is no such model.
	var block: int = NdsModelDict.block(bytes, BLOCK_MAGIC)
	if block < 0:
		return null
	var models: NdsModelDict = NdsModelDict.read(bytes, block + 8)
	if number >= models.names.size():
		return null
	var out := NdsModel.new()
	var at: int = block + bytes.decode_u32(models.offsets[number])
	out.file = bytes
	out.name = models.names[number]
	out._commands = at + bytes.decode_u32(at + 4)
	out._binds = at + bytes.decode_u32(at + 16)
	out._scale = bytes.decode_s32(at + INFO + 8) * FX
	out.box = out._box(at + INFO + 24)
	out._read_nodes(at + NODES)
	out._read_materials(at + bytes.decode_u32(at + 8))
	out._read_shapes(at + bytes.decode_u32(at + 12))
	return out


func _box(at: int) -> AABB:
	var unit: float = file.decode_s32(at + 12) * FX * FX
	var sides: Array = range(6).map(func(side: int) -> float: return file.decode_s16(at + side * 2) * unit)
	return AABB(Vector3(sides[0], sides[1], sides[2]), Vector3(sides[3], sides[4], sides[5]))


func _read_nodes(at: int) -> void:
	var records: NdsModelDict = NdsModelDict.read(file, at)
	for index: int in records.names.size():
		nodes.append(_node(records.names[index], at + file.decode_u32(records.offsets[index])))


func _node(title: String, at: int) -> Dictionary:
	var flags: int = file.decode_u16(at)
	var first: float = file.decode_s16(at + 2) * FX
	var shift := Vector3.ZERO
	var turn := Basis.IDENTITY
	var stretch := Vector3.ONE
	at += 4
	if flags & NO_SHIFT == 0:
		shift = _vector(at)
		at += 12
	if flags & NO_TURN == 0 and flags & PIVOT != 0:
		turn = pivot(flags >> 4 & 15, file.decode_s16(at) * FX, file.decode_s16(at + 2) * FX, flags >> 8)
		at += 4
	elif flags & NO_TURN == 0:
		var cells: Array[float] = [first]
		for index: int in 8:
			cells.append(file.decode_s16(at + index * 2) * FX)
		turn = _basis(cells)
		at += 16
	if flags & NO_SCALE == 0:
		stretch = _vector(at)
	return {"name": title, "shift": shift, "turn": turn, "scale": stretch}


func expect(file: PackedByteArray) -> void: ## An animation that will show materials which are clear by themselves.
	var animation: NdsModelAnimation = NdsModelAnimation.parse(file)
	for material: Dictionary in materials if animation != null and animation.kind == NdsModelAnimation.COLOURS else []:
		if animation.materials.has(material["name"]):
			material["fades"] = true


## A rotation with a single one in it: its place, the two other values, and which are negated
## (bit 0 the one itself, bit 1 the second value's copy, bit 2 the first value's).
static func pivot(place: int, first: float, second: float, signs: int) -> Basis:
	var cells: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var others: int = mini(place, 8) * 4
	cells[mini(place, 8)] = -1.0 if signs & 1 != 0 else 1.0
	cells[PIVOTS[others]] = first
	cells[PIVOTS[others + 1]] = second
	cells[PIVOTS[others + 2]] = -second if signs & 2 != 0 else second
	cells[PIVOTS[others + 3]] = -first if signs & 4 != 0 else first
	return _basis(cells)


static func _basis(cells: Array[float]) -> Basis:
	return Basis(Vector3(cells[0], cells[1], cells[2]), Vector3(cells[3], cells[4], cells[5]), Vector3(cells[6], cells[7], cells[8]))


func _vector(at: int) -> Vector3:
	return Vector3(file.decode_s32(at), file.decode_s32(at + 4), file.decode_s32(at + 8)) * FX


func _read_materials(at: int) -> void:
	var records: NdsModelDict = NdsModelDict.read(file, at + 4)
	for index: int in records.names.size():
		materials.append(_material(records.names[index], at + file.decode_u32(records.offsets[index])))
	for key: String in ["texture", "palette"]:
		var links: NdsModelDict = NdsModelDict.read(file, at + file.decode_u16(at + (0 if key == "texture" else 2)))
		for index: int in links.names.size():
			var word: int = file.decode_u32(links.offsets[index])
			for number: int in word >> 16 & 0xFF:
				materials[file[at + (word & 0xFFFF) + number]][key] = links.names[index]


## `diffuse`, `ambient`, `specular`, `emission` are 15-bit colours; `attributes` is the polygon
## attribute word (lights, culling, alpha, polygon id); `wrap` has repeat S, T then flip S, T.
func _material(title: String, at: int) -> Dictionary:
	var first: int = file.decode_u32(at + 4)
	var second: int = file.decode_u32(at + 8)
	var word: int = file.decode_u32(at + 20)
	var flags: int = file.decode_u16(at + 30)
	var area := Vector2(file.decode_u16(at + 32), file.decode_u16(at + 34))
	var stretch := Vector2.ONE
	var turn := Vector2(0.0, 1.0)
	var shift := Vector2.ZERO
	var from: int = at + 44
	if flags & TEXTURE_SCALE_ONE == 0:
		stretch = Vector2(file.decode_s32(from), file.decode_s32(from + 4)) * FX
		from += 8
	if flags & TEXTURE_TURN_NONE == 0:
		turn = Vector2(file.decode_s16(from), file.decode_s16(from + 2)) * FX
		from += 4
	if flags & TEXTURE_SHIFT_NONE == 0:
		shift = Vector2(file.decode_s32(from), file.decode_s32(from + 4)) * FX
		from += 8
	var out: Dictionary = {
		"name": title, "texture": "", "palette": "", "attributes": file.decode_u32(at + 12), "wrap": word >> 16 & 15,
		"diffuse": first & 0x7FFF, "coloured": first & VERTEX_COLOUR != 0, "ambient": first >> 16 & 0x7FFF,
		"specular": second & 0x7FFF, "emission": second >> 16 & 0x7FFF,
		"size": area, "matrix": texture_matrix(area, stretch, turn, shift) if word >> 30 == 1 else Transform2D.IDENTITY,
	}
	if word >> 30 == BY_VERTEX:
		out["cast"] = _cast(area, from if flags & TEXTURE_EFFECT != 0 else -1)
	return out


## `NNSi_G3dFuncSbc_PRJMAP`: what a place in the world and a one are multiplied by for each of the two texels.
func _cast(area: Vector2, effect: int) -> Array[Vector4]:
	var out: Array[Vector4] = [Vector4(1.0, 0.0, 0.0, 0.0), Vector4(0.0, 1.0, 0.0, 0.0)]
	for index: int in 8 if effect >= 0 else 0:
		out[index & 1][index >> 1] = file.decode_s32(effect + (index >> 1) * 16 + (index & 1) * 4) * FX
	out[0] = (out[0] + Vector4(0.0, 0.0, 0.0, 1.0)) * area.x * 0.5
	out[1] = (Vector4(0.0, 0.0, 0.0, 1.0) - out[1]) * area.y * 0.5
	return out


## `texmtxCalc_flag_`, the Maya way every file of the five games uses: from texels to texels. [param turn] is the sine and the cosine.
static func texture_matrix(area: Vector2, stretch: Vector2, turn: Vector2, shift: Vector2) -> Transform2D:
	var aspect: float = area.y / maxf(area.x, 1.0)
	var across := Vector2(stretch.x * turn.y, -stretch.y * turn.x * aspect)
	var down := Vector2(stretch.x * turn.x / maxf(aspect, FX), stretch.y * turn.y)
	var left: float = area.x * (stretch.x * (1.0 - turn.x - turn.y) * 0.5 - stretch.x * shift.x)
	var top: float = area.y * ((stretch.y * (turn.x - turn.y - 1.0) + 2.0) * 0.5 + stretch.y * shift.y)
	return Transform2D(across, down, Vector2(left, top))


func _read_shapes(at: int) -> void:
	var records: NdsModelDict = NdsModelDict.read(file, at)
	for index: int in records.names.size():
		var shape: int = at + file.decode_u32(records.offsets[index])
		shapes.append({"name": records.names[index], "at": shape + file.decode_u32(shape + 8), "size": file.decode_u32(shape + 12)})


## The rest pose: what a node's record says, or what [param joints] (node number to `{shift, turn, scale}`, see [NdsModelJoints]) puts in its place.
## Each draw is `{material, shape, now, stack}`: [NdsModelPose] matrices, the current one and the 32 a display list can restore.
func pose(joints: Dictionary = {}, facing: Basis = Basis.IDENTITY) -> Array[Dictionary]:
	var walk := NdsModelPose.new(self, joints, facing)
	var out: Array[Dictionary] = walk.run(_commands, _scale, _binds)
	faces_camera = walk.faced
	stands_up = walk.stands
	return out


func single(material: int, shape: int) -> Dictionary: ## `NNS_G3dDraw1Mat1Shp`: one shape on its own, no node in it.
	var now := NdsModelPose.Matrix.new()
	now.place = Transform3D(Basis.from_scale(Vector3.ONE * _scale), Vector3.ZERO)
	return {"material": material, "shape": shape, "now": now, "stack": []}
