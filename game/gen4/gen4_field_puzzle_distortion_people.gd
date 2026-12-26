class_name Gen4FieldPuzzleDistortionPeople
extends RefCounted
## Whom the overlay itself puts on the Distortion World's floors, when the story has come that far (`ov9_02249960.c`,
## `DistWorldObjectEvent`): they stay while the player goes from one floor to the next, whatever map that is.

const PIT_TEXTS := Vector2i(135, 143) ## Unseen, to be read over a pit's edge: a boulder may go there.
const PIT_FLOOR: int = 580

var _world: Gen4FieldPuzzleDistortion
var _field: Gen4Field


func _init(world: Gen4FieldPuzzleDistortion) -> void:
	_world = world
	_field = world.field


func leave() -> void:
	_world = null


func find(map: int, id: int) -> Gen4Object:
	for who: Gen4Object in _field.crowd.list:
		if who.map == map and who.id == id:
			return who
	return null


func bring(map: int) -> void: ## `AddMapObjectsForMap`: also takes over those of a save.
	for row: Dictionary in _world.data.people(map):
		_bring(map, row, false)


func add(map: int, id: int) -> Gen4Object: ## `AddMapObjectWithLocalID`, for those who come only when they are called.
	for row: Dictionary in _world.data.people(map):
		if row.row.id == id:
			var who: Gen4Object = _bring(map, row, true)
			if who != null and map == PIT_FLOOR and id >= PIT_TEXTS.x and id <= PIT_TEXTS.y:
				who.solid = false
			sort()
			return who
	return null


func _bring(map: int, row: Dictionary, called: bool) -> Gen4Object: ## `AddMapObjectFromEvent`
	var who: Gen4Object = find(map, row.row.id)
	if who == null:
		var there: bool = called if row.when == Gen4FieldPuzzleDistortion.When.BY_HAND else _world.holds(row.when, row.value)
		if not there or _field.state.flag(row.row.flag):
			return null
		who = _field.crowd.add(row.row, map)
	who.persistent = true
	who.flies = true
	who.no_shadow = true
	who.tilt = row.angle if row.turned else 0
	return who


func drop(map: int) -> void: ## `DeleteMapObjectsForMap`
	for who: Gen4Object in _field.crowd.list.duplicate():
		if who.map == map and who != _field.player.body:
			_field.crowd.remove(who)


func remove(id: int) -> void: ## `DistWorld_DeleteMapObjectWithLocalID`
	var who: Gen4Object = find(_field.map, id)
	if who != null:
		_field.crowd.remove(who)


func sort() -> void: ## Two floors may have somebody of the same number: a script means the one on the player's.
	var here: Array[Gen4Object] = []
	var elsewhere: Array[Gen4Object] = []
	for who: Gen4Object in _field.crowd.list:
		(here if who == _field.player.body or who.map == _field.map else elsewhere).append(who)
	_field.crowd.list.assign(here + elsewhere)


func walk(who: Gen4Object, actions: Array) -> void: ## One after the other, for tasks (`MapObject_StartAnimation`).
	for action: int in actions:
		while not who.ready():
			await _field.ticked
		who.order(action)
		while not who.finished():
			await _field.ticked
	who.release()
