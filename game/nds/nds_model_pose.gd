class_name NdsModelPose
extends RefCounted

## One walk through a model's render commands (`NNSi_G3dFuncSbc_*`), keeping the geometry engine's
## matrix stack. A [Matrix] is never changed once it is made, so draws and stack slots can share it.

const RETURN: int = 1
const NODE: int = 2
const RESTORE: int = 3
const MATERIAL: int = 4
const SHAPE: int = 5
const NODE_MATRIX: int = 6
const FACE_CAMERA: int = 7
const FACE_CAMERA_UPRIGHT: int = 8
const MIX: int = 9
const CALL: int = 10
const POSITION_SCALE: int = 11
const LENGTHS: Array[int] = [1, 1, 3, 2, 2, 2, 4, 2, 2, 3, 9, 1, 3, 3]
const STORES: int = 0x20 ## Added to a matrix command: it also stores, or first restores, a slot.
const RESTORES: int = 0x40
const APART: int = 1 ## `NNS_G3D_SBC_NODEDESC_FLAG_MAYASSC_APPLY`: a node that does not take its parent's scale.
const BIND: int = 84 ## An envelope record: a position matrix of twelve words and a direction one of nine.


class Matrix extends RefCounted:
	var place := Transform3D.IDENTITY
	var turn := Basis.IDENTITY ## What normals go through: the rotations alone.
	var turns: bool = false ## It is of a node that turns with the camera.
	var tilts: bool = false ## It faces a camera that nobody told of: the shader turns it.


var faced: bool = false ## Whether [method run] met a node that turns with the camera,
var stands: bool = false ## and one that stays upright as it does.
var _model: NdsModel
var _joints: Dictionary
var _facing: Basis ## The camera's rotation, for the nodes that face it.
var _now := Matrix.new()
var _stack: Array[Matrix] = []


func _init(model: NdsModel, joints: Dictionary, facing: Basis) -> void:
	_model = model
	_joints = joints
	_facing = facing
	_stack.resize(NdsModel.STACK)
	_stack.fill(_now)


func run(at: int, scale: float, binds: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var file: PackedByteArray = _model.file
	var material: int = 0
	var node: int = 0
	var shown: bool = true
	while at < file.size():
		var command: int = file[at]
		var kind: int = command & 31
		match kind:
			RETURN:
				return out
			NODE:
				node = file[at + 1]
				shown = _model.whole or file[at + 2] & 1 != 0
			RESTORE:
				_now = _stack[file[at + 1] & 31]
			MATERIAL:
				material = file[at + 1]
			SHAPE:
				if shown:
					out.append({"material": material, "shape": file[at + 1], "node": node, "now": _now, "stack": _stack.duplicate()})
			NODE_MATRIX, FACE_CAMERA, FACE_CAMERA_UPRIGHT:
				_matrix(at, command)
			MIX:
				_now = _mixed(at, binds)
				_stack[file[at + 1] & 31] = _now
				at += file[at + 2] * 3
			POSITION_SCALE:
				_now = _scaled(_now, 1.0 / scale if command & STORES != 0 else scale)
		at += LENGTHS[kind] if kind < LENGTHS.size() else 1
		if kind >= NODE_MATRIX and kind <= FACE_CAMERA_UPRIGHT:
			at += (command >> 5 & 1) + (command >> 6 & 1)
	return out


func _matrix(at: int, command: int) -> void:
	var file: PackedByteArray = _model.file
	var slot: int = at + LENGTHS[command & 31]
	if command & RESTORES != 0:
		_now = _stack[file[slot + (1 if command & STORES != 0 else 0)] & 31]
	if command & 31 == NODE_MATRIX:
		_now = _joined(_now, _node(file[at + 1]), _node(file[at + 2])["scale"] if file[at + 3] & APART != 0 else Vector3.ONE)
	else:
		_now = _faced(_now, command & 31 == FACE_CAMERA_UPRIGHT)
	if command & STORES != 0:
		_stack[file[slot] & 31] = _now


func _node(number: int) -> Dictionary:
	return _joints.get(number, _model.nodes[number])


static func _joined(parent: Matrix, node: Dictionary, undone: Vector3) -> Matrix: ## [param undone]: the parent's scale, for what it only moves (`NNSi_G3dSendJointSRTMaya`).
	var out := Matrix.new()
	var turn: Basis = node["turn"]
	var basis: Basis = turn * Basis.from_scale(node["scale"])
	if undone != Vector3.ONE and undone.x * undone.y * undone.z != 0.0:
		basis = Basis.from_scale(Vector3.ONE / undone) * basis
	out.place = parent.place * Transform3D(basis, node["shift"])
	out.turn = parent.turn * turn
	return out


static func _scaled(from: Matrix, scale: float) -> Matrix:
	var out := Matrix.new()
	out.place = from.place * Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO)
	out.turn = from.turn
	out.tilts = from.tilts
	out.turns = from.turns
	return out


static func upright_at(up: Vector3, facing: Basis) -> Basis: ## Towards the camera, but for the way that is up.
	var across: Vector3 = up.cross(facing.z).normalized()
	return Basis(across, up.normalized(), across.cross(up.normalized()))


func _faced(from: Matrix, upright: bool) -> Matrix: ## The rotation goes, the size stays.
	var out := Matrix.new()
	faced = true
	out.turns = true
	var basis: Basis = from.place.basis
	var turn: Basis = _facing if not upright else upright_at(basis.y, _facing)
	out.tilts = not upright and _facing == Basis.IDENTITY
	stands = stands or upright
	out.place = Transform3D(turn * Basis.from_scale(Vector3(basis.x.length(), basis.y.length(), basis.z.length())), from.place.origin)
	out.turn = turn
	return out


func _mixed(at: int, binds: int) -> Matrix: ## `NODEMIX`: a weighted sum of slots, each through its node's inverse rest matrix.
	var file: PackedByteArray = _model.file
	var out := Matrix.new()
	var place := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	var turn := Basis.from_scale(Vector3.ZERO)
	for index: int in file[at + 2]:
		var row: int = at + 3 + index * 3
		var bind: int = binds + file[row + 1] * BIND
		var weight: float = file[row + 2] / 256.0
		var from: Matrix = _stack[file[row] & 31]
		var moved: Transform3D = from.place * Transform3D(_cells(bind), _vector(bind + 36))
		place = Transform3D(_sum(place.basis, moved.basis, weight), place.origin + moved.origin * weight)
		turn = _sum(turn, from.turn * _cells(bind + 48), weight)
	out.place = place
	out.turn = turn
	return out


static func _sum(first: Basis, second: Basis, weight: float) -> Basis:
	return Basis(first.x + second.x * weight, first.y + second.y * weight, first.z + second.z * weight)


func _cells(at: int) -> Basis:
	return Basis(_vector(at), _vector(at + 12), _vector(at + 24))


func _vector(at: int) -> Vector3:
	var file: PackedByteArray = _model.file
	return Vector3(file.decode_s32(at), file.decode_s32(at + 4), file.decode_s32(at + 8)) * NdsModel.FX
