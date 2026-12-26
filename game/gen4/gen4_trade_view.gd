class_name Gen4TradeView
extends Gen4StarterView

## The ball of a trade (`3d_scene.c`), as background 0 of whichever screen has the models just then. The numbers are
## the cartridge's own: 4096ths, 65536ths of a turn, and a solidity of 31.

const ARCHIVE_OF_BALL: StringName = &"demo_trade"
const BALL: int = 27
const DISTANCE: float = 300.0
const HALF_OF_VIEW: int = 4004
const CLOSEST: float = 1.0 ## The cartridge's own near plane is at 0, with which its far one hides nothing.
const LIGHT: float = -296.0 / TEN_BITS ## Along each axis, as `NNS_G3dInit` leaves the first one.
const SOLID: int = 31
const BRIGHT: int = 16
const WIDE: float = 4.0 / 3.0
const BOX: int = NdsModel.INFO + 24 ## In a model: six halves for a corner and a size, then their scale.
const PAINTING: String = """
uniform bool edged = true;
uniform float bright = 0.0;
uniform float solid = 1.0;

void fragment() {"""
const FINISH: String = """	COLOR.rgb = mix(COLOR.rgb, vec3(COLOR.a), bright);
	COLOR *= solid;
}
"""

static var _shaded: Shader

var at := Vector3i.ZERO
var turned := Vector3i.ZERO
var size: int = NdsFixed.ONE
var solid: int = SOLID ## 0 hides it.
var shown: bool = false
var bright: int = 0 ## Sixteenths of white, `G2_SetBlendBrightness`.
var edged: bool = true ## `G3X_EdgeMarking`, which leaves out what is seen through.
var _ball: Gen4ModelBody
var _box: AABB
var _angle: int = 0
var _half: int = HALF_OF_VIEW
var _level: bool = false


func _init(files: Gen4Files) -> void:
	super(CLOSEST, FARTHEST)
	if _shaded == null:
		_shaded = Shader.new()
		_shaded.code = OUTLINE.replace("\nvoid fragment() {", PAINTING).replace("if (own.x != other.x", "if (edged && own.x != other.x").trim_suffix("}\n") + FINISH
	(material as ShaderMaterial).shader = _shaded
	light([Vector3.ONE * LIGHT, Vector3.ZERO])
	_ball = put(files, BALL, [], Vector3.ZERO, ARCHIVE_OF_BALL)
	_box = _box_of(_ball.model.file)
	aim(0)


static func _box_of(file: PackedByteArray) -> AABB:
	var block: int = NdsModelDict.block(file, NdsModel.BLOCK_MAGIC)
	var from: int = block + file.decode_u32(NdsModelDict.read(file, block + 8).offsets[0]) + BOX
	var unit: float = file.decode_s32(from + 12) * NdsModel.FX * NdsModel.FX
	return AABB(_three(file, from) * unit, _three(file, from + 6) * unit)


static func _three(file: PackedByteArray, from: int) -> Vector3:
	return Vector3(file.decode_s16(from), file.decode_s16(from + 2), file.decode_s16(from + 4))


func reset() -> void: ## For the next scene, out of either screen.
	if get_parent() != null:
		get_parent().remove_child(self)
	turned = Vector3i.ZERO
	size = NdsFixed.ONE
	solid = SOLID
	shown = false
	bright = 0
	edged = true


func move_to(surface: Gen4Surface, priority: int = 0) -> void: ## `GX_SetDispSelect`
	if get_parent() != null:
		get_parent().remove_child(self)
	over(surface, priority)


func aim(angle: int, half_view: int = HALF_OF_VIEW, level: bool = false) -> void: ## `Camera_SetAngleAroundTarget`, [param level] for lines that never meet.
	_angle = angle
	_half = half_view
	_level = level
	for each: Gen4MapViewCamera in [camera, _second]:
		each.set_flat(level)
	look_down(angle, half_view, DISTANCE, Vector3.ZERO)


func tip(by: int) -> void: ## `Camera_AdjustAngleAroundSelf`
	_angle += by
	look_down(_angle, _half, DISTANCE, camera.position - Vector3(0, NdsFixed.sine(-_angle), NdsFixed.cosine(_angle)) / NdsFixed.ONE * DISTANCE)


func in_view() -> bool: ## `GFXBoxTest_IsModelInView`
	_stand()
	var seen: Transform3D = camera.transform.affine_inverse() * _ball.place.transform
	var outside: int = -1
	for corner: int in 8:
		outside &= _sides(seen * _box.get_endpoint(corner))
	return outside == 0


func _sides(point: Vector3) -> int: ## A bit for each side of what the camera sees that [param point] is beyond.
	var reach: float = NdsFixed.slope(_half) * (DISTANCE if _level else -point.z) / NdsFixed.ONE
	return int(point.y > reach) | int(point.y < -reach) << 1 | int(point.x > reach * WIDE) << 2 | int(point.x < -reach * WIDE) << 3 | int(point.z > 0.0) << 4


func _stand() -> void:
	var turn := Basis.IDENTITY
	for axis: int in 3:
		turn = turn * Basis(Basis.IDENTITY[axis], (turned[axis] & 0xFFFF) * Gen4MapViewCamera.TURN)
	_ball.place.transform = Transform3D(turn * (float(size) / NdsFixed.ONE), Vector3(at) / NdsFixed.ONE)
	_ball.place.visible = shown and solid > 0


func flush() -> void:
	_stand()
	var paint: ShaderMaterial = material
	paint.set_shader_parameter(&"edged", edged and solid == SOLID)
	paint.set_shader_parameter(&"bright", float(bright) / BRIGHT)
	paint.set_shader_parameter(&"solid", float(solid) / SOLID)
	super()
