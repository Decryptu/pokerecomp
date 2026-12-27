class_name Gen5FieldCamera
extends RefCounted
## Where the zone is seen from, and what scripts do with it. Angles are 65536ths of a turn, lengths 20.12.

var pitch: int = 0
var yaw: int = 0
var distance: int = 0
var target := Vector3i.ZERO ## Of whom it follows, or of nobody while it is not [member bound].
var nudge := Vector3.ZERO ## Units that a quake moves it by.
var bound: bool = true
var taken: bool = false ## A script holds it.
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func take() -> void: ## `EvCameraInit`: scripts wait for [method ready].
	taken = true


func ready() -> bool:
	return true


func give_back() -> void:
	taken = false
	bound = true


func unbind() -> void:
	bound = false


func rebind() -> void:
	bound = true


func move_to(to_pitch: int, to_yaw: int, to_distance: int, to_target: Vector3, _frames: int) -> void: ## The cartridge's own numbers.
	pitch = to_pitch
	yaw = to_yaw
	distance = to_distance
	target = Vector3i(to_target)


func move_to_common(_member: int, _frames: int) -> void: ## One of `scrcmd_camera`.
	pass


func go_back(_frames: int) -> void: ## To what it was when it was taken.
	pass


func to_default(_frames: int) -> void: ## To the zone's own.
	pass


func moving() -> bool:
	return false


func shake(_values: PackedInt32Array) -> void: ## Amplitudes, period, steps, their decays, and when and how often those come.
	pass


func shaking() -> bool:
	return false
