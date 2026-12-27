class_name Gen5MapViewPeople
extends Gen4MapViewPeople
## Everybody of a zone on the map view, with their shadows and what water and floors show of them.


func _make_person(who: Gen4Object, look: int) -> Gen4MapViewPerson:
	return Gen5MapViewPerson.new(_view as Gen5MapView, who as Gen5Actor, look)


func _make_mirror(person: Gen4MapViewPerson, surface: StringName) -> Gen4MapViewMirror:
	return Gen5MapViewMirror.new(_view, person, surface)


func _look(who: Gen4Object) -> int:
	return who.gfx
