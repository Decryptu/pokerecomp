class_name Gen5FieldProps
extends RefCounted
## The things of the land that scripts and doors move, known by a number each: the zone's own, once found, and new ones.

enum Play { FORWARD, BACKWARD, LOOP, HOLD }

const NONE: int = -1

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func find(_model: int, _x: int, _z: int) -> int: ## The one of that model on a tile, or [constant NONE].
	return NONE


func create(_model: int, _x: int, _y: int, _z: int, _turn: int, _slot: int) -> int:
	return NONE


func release(_prop: int) -> void:
	pass


func play(_prop: int, _animation: int, _how: Play = Play.FORWARD, _with_sound: bool = false) -> void:
	pass


func pause(_prop: int, _on: bool) -> void:
	pass


func to_end(_prop: int, _animation: int) -> void: ## Shows the last frame of it.
	pass


func playing(_prop: int) -> bool: ## False once a play forward or backward has ended.
	return false


func show(_prop: int, _on: bool) -> void:
	pass


func change_model(_prop: int, _model: int) -> void:
	pass
