class_name Gen4MapViewPeople
extends RefCounted

## Everybody of a [Gen4Objects] on the map view, the player too, with their reflections. [method
## step] goes after the field's own step, thirty times a second, and after [method
## Gen4MapViewEffects.take] was given the step's rows.

const SPROUT: int = 4096 ## The graphics ids of the berry plants start here.
const PICTURES: int = 12 ## Bytes a berry has in its table: growing, blooming, with fruit.

var crowd: Gen4Objects
var changed: Array[Gen4MapViewPerson] = [] ## The berry patches that look different since the last step.
var _view: Gen4MapView
var _berries: Gen4FieldBerries
var _shown: Dictionary[Gen4Object, Gen4MapViewPerson] = {}
var _mirrors: Dictionary[Gen4Object, Gen4MapViewMirror] = {}


func _init(view: Gen4MapView, objects: Gen4Objects, berries: Gen4FieldBerries = null) -> void:
	_view = view
	_berries = berries
	crowd = objects


func step() -> void:
	changed.clear()
	_part()
	for who: Gen4Object in crowd.list:
		_show(who)
	if crowd.player != null and not crowd.list.has(crowd.player):
		_show(crowd.player)


func close() -> void:
	for who: Gen4Object in _shown.keys():
		_drop(who)


func person_of(who: Gen4Object) -> Gen4MapViewPerson: ## Null for somebody who is not on the map.
	return _shown.get(who)


func everybody() -> Array[Gen4MapViewPerson]:
	return _shown.values()


func patch(who: Gen4Object) -> Dictionary: ## What the field knows about a berry patch.
	return _berries.patch(who) if _berries != null else {}


func _show(who: Gen4Object) -> void:
	var look: int = _look(who)
	var person: Gen4MapViewPerson = _shown.get(who)
	if person == null:
		person = _make_person(who, look)
		_shown[who] = person
	elif crowd.paused:
		return
	elif who.gfx == Gen4MapViewPerson.PATCH and person.sprite.graphics != look:
		changed.append(person)
	person.step(look, who.no_ground and not who.on_plates and who != crowd.player)
	_reflect(who, person)


func _make_person(who: Gen4Object, look: int) -> Gen4MapViewPerson:
	return Gen4MapViewPerson.new(_view, who, look)


func _make_mirror(person: Gen4MapViewPerson, surface: StringName) -> Gen4MapViewMirror:
	return Gen4MapViewMirror.new(_view, person, surface)


func _look(who: Gen4Object) -> int: ## `BerryPatchGraphics_GetGraphicsResourceID` for a patch.
	var gold: bool = _view.family == &"heartgold"
	if who.gfx == Gen4MapViewPerson.SNOWBALL and not gold:
		return Gen4MapViewEffect.look(Gen4MapViewEffect.Kind.SNOWBALL)
	if gold and who.gfx == Gen4FieldBerries.TREE and _berries != null: ## `sub_02063E70`
		return who.gfx + 1 + _berries.apricorn(who)
	if who.gfx != Gen4MapViewPerson.PATCH or gold:
		return crowd.graphics(who.gfx)
	var found: Dictionary = patch(who)
	var stage: int = int(found.get("stage", 0))
	if stage < Gen4FieldBerries.Stage.SPROUTED:
		return -1
	if stage == Gen4FieldBerries.Stage.SPROUTED:
		return SPROUT
	var at: int = (int(found["berry"]) - 1) * PICTURES + (stage - Gen4FieldBerries.Stage.GROWING) * 4
	return _view.files.member(&"table/berry_pictures").decode_s32(at)


## `sub_02063D30`, `sub_02063DA8`: a reflection starts with a step and only ends when one is over.
func _reflect(who: Gen4Object, person: Gen4MapViewPerson) -> void:
	var mirror: Gen4MapViewMirror = _mirrors.get(who)
	var sheet: Gen4MapViewSheet = person.sprite.sheet
	var surface: StringName = crowd.reflection(who) if sheet != null and sheet.mirrored else &""
	if mirror != null and (not mirror.serves(person) or surface == &"" and not who.walking):
		mirror.queue_free()
		_mirrors.erase(who)
		mirror = null
	if mirror != null:
		mirror.step()
	elif surface != &"":
		_mirrors[who] = _make_mirror(person, surface)


func _part() -> void: ## Lets go of whoever left.
	for who: Gen4Object in _shown.keys():
		if who != crowd.player and not crowd.list.has(who):
			_drop(who)


func _drop(who: Gen4Object) -> void:
	_shown[who].drop()
	_shown.erase(who)
	if _mirrors.has(who):
		_mirrors[who].queue_free()
		_mirrors.erase(who)
