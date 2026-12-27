class_name Gen5FieldRails
extends RefCounted
## The lines that people walk on in zones without squares: bridges, Castelia, towers (`src/field/rail`).

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func ahead(who: Gen5Actor, _way: int) -> Vector3i:
	return _field.rail_of(who)


func at(place: Vector3i) -> Gen5Actor:
	for who: Gen5Actor in _field.crowd.list:
		if who.rail and who != _field.player.body and _field.rail_of(who) == place:
			return who
	return null


func stops(_who: Gen5Actor, _way: int) -> bool:
	return true


func slip_down(_way: int) -> bool:
	return false


func slide_down(who: Gen5Actor, _way: int) -> void:
	who.set_pace(Gen4Object.Pace.STILL)


func enter_zone() -> void:
	pass
