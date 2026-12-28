class_name Gen5FieldPuzzleForest
extends Gen5FieldPuzzle
## The Entree Forest and the way into it from the Entralink: a [Gen5Forest] whose clearings are nine maps in turn.

enum Info { MAY_JOIN, DEEPEST, ENTRANCE, SPECIES, FORM }

const GATE := Rect2i(31, 21, 3, 1) ## Of the Entralink.
const GATE_IN := Vector3i(15, 0, 23) ## Behind it, in the forest,
const GATE_OUT := Vector3i(31, 4, 22) ## and before it.
const EXIT_SCRIPT: int = 14
const EXIT := Rect2i(31, 44, 3, 1)
const HERE: int = 9 ## A way that leads nowhere: the clearing begins anew.
const EDGES: Array[int] = [24, 9, 26, 5] ## Where one comes in, by the way they went.
const MON_SCRIPTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x28F0, Gen5Layout.SECOND: 0x28FA}
const MOVES: Array[Array] = [[2, 0, 0], [3, 1, 1], [3, 2, 2], [4, 0, 2], [5, 2, 0], [3, 2, 0], [19, 0, 0], [18, 0, 0]] ## Code and range.
const PLACES: Array[Array] = [ ## Two bytes each: of the Deepest Clearing, of the row before it, of all others.
	[14, 18, 17, 12, 17, 18, 14, 12, 11, 18, 20, 12, 20, 18, 11, 12, 8, 14, 23, 14, 14, 21, 17, 15,
		17, 21, 14, 15, 11, 21, 20, 15, 20, 21, 11, 15, 8, 19, 23, 19],
	[13, 20, 18, 13, 18, 21, 13, 12, 9, 19, 22, 14, 22, 19, 9, 14, 18, 18, 13, 15],
	[14, 18, 17, 15, 17, 18, 14, 15, 11, 21, 20, 12, 20, 21, 11, 12, 14, 21, 17, 12,
		17, 21, 14, 12, 11, 18, 20, 15, 20, 18, 11, 15, 8, 19, 23, 14, 23, 19, 8, 14],
]
const LEVELS: StringName = &"entree_forest"
const DREAM_BALL: int = 25
const STAIRS: StringName = &"SEQ_SE_KAIDAN"

var forest: Gen5Forest


func enter() -> void:
	_know()


func _know() -> void: ## The zone's first scripts ask before the machinery is there.
	if forest == null:
		forest = Gen5Forest.new(field.state)


func on_step() -> bool:
	if field.zone != FOREST:
		return false
	var tile := Vector2i(body().tile.x, body().tile.z)
	if EXIT.has_point(tile):
		field.run_script(EXIT_SCRIPT)
		return true
	if not GATE.has_point(tile):
		return false
	_go(Gen5Forest.FIRST, Gen4Object.Way.NORTH, GATE_IN + Vector3i(tile.x - GATE.position.x, 0, 0), true)
	return true


func _go(area: int, way: Gen4Object.Way, at: Vector3i, sound: bool) -> void:
	forest.record["area"] = area
	_leave({"zone": FOREST + 1 + forest.looks(area), "at": at, "facing": way}, sound)


func _leave(to: Dictionary, sound: bool) -> void:
	if sound:
		field.sound(STAIRS)
	field.run_task(_travel.bind(field, to))


static func _travel(on: Gen5Field, to: Dictionary) -> void: ## The machinery of the map left behind is gone before the end.
	var look: Gen5FieldChanges.Look = Gen5FieldChanges.BY_FACING[to.facing]
	await on.changes.cover(look)
	on.enter_zone(to)
	await on.changes.uncover(look)


func map_change_entree_forest(values: PackedInt32Array) -> void:
	var at: Vector3i = body().tile
	var way := values[0] as Gen4Object.Way
	if values[0] == HERE:
		_go(forest.area(), body().facing as Gen4Object.Way, at, false)
	elif way == Gen4Object.Way.SOUTH and forest.area() == Gen5Forest.FIRST:
		_leave({"zone": FOREST, "at": GATE_OUT + Vector3i(at.x - GATE_IN.x, 0, 0), "facing": way}, true)
	else:
		if way < Gen4Object.Way.WEST:
			at.z = EDGES[way]
		else:
			at.x = EDGES[way]
		_go(forest.beside(way), way, at, true)


func entree_forest_get_info(values: PackedInt32Array) -> int:
	_know()
	match values[0]:
		Info.DEEPEST:
			return int(forest.area() == Gen5Forest.DEEPEST)
		Info.ENTRANCE:
			return int(forest.area() == Gen5Forest.FIRST)
		Info.SPECIES, Info.FORM:
			return int(forest.mon(_slot(field.host.target.id))[values[0] - Info.SPECIES]) if field.host.target != null else 0
	return 1


func _slot(id: int) -> int: ## Of whoever stands there under that number.
	var slots: Array[int] = forest.slots()
	return slots[id] if id < slots.size() else slots[0]


func entree_forest_spawn_all_mon(_values: PackedInt32Array) -> void:
	_know()
	var places: Array = PLACES[0 if forest.area() == Gen5Forest.DEEPEST else 1 if forest.area() < Gen5Forest.FIRST else 2]
	var slots: Array[int] = forest.slots()
	for index: int in slots.size():
		var who: Array = forest.mon(slots[index])
		if not who.is_empty():
			_stand(index, who, Vector2i(places[index * 2], places[index * 2 + 1]))


func _stand(index: int, who: Array, at: Vector2i) -> void:
	var to := at + Vector2i(field.below(2) - 1, field.below(2) - 1)
	if to == Vector2i(body().tile.x, body().tile.z):
		to = Vector2i(at.x, to.y) if to.x != at.x else Vector2i(to.x, at.y) if to.y != at.y else to + Vector2i(1, 0)
	var row: Dictionary = Gen5Actors.row_of(index, Gen5ActorLooks.of_mon(field.files, int(who[0]), int(who[1]), int(who[2])), MON_SCRIPTS[field.family], to)
	var moves: Array = MOVES[int(who[4])]
	field.crowd.add_row(row.merged({"movement": moves[0], "range_x": moves[1], "range_z": moves[2]}, true))


func word_load_entree_forest_mon_name(values: PackedInt32Array) -> void:
	var who: Array = forest.mon(_slot(values[0]))
	if not who.is_empty():
		field.host.names[values[1]] = field.data.gen4_names(&"species_names")[int(who[0])]


func entree_forest_toggle_keep_mon(values: PackedInt32Array) -> int:
	return int(forest.move_across(_slot(values[0])))


func entree_forest_remove_mon(values: PackedInt32Array) -> void:
	forest.remove(_slot(values[0]))


func entree_forest_start_battle(values: PackedInt32Array) -> int: ## Whether it came along: the Dream Ball never fails.
	var who: Array = forest.mon(_slot(values[0]))
	if who.is_empty():
		return 0
	var level: int = field.files.member(LEVELS)[int(who[0])]
	var mon: Dictionary = Gen5Mon.create(field.data, int(who[0]), level, field.state.random, {
		"form": int(who[1]), "gender": int(who[2]), "shiny": Gen5Mon.Shiny.NEVER, "ability_num": 0, "hidden_ability": true, "ot_id": field.state.trainer_id,
	})
	var move: int = int(who[3])
	if move != 0 and move not in mon.moves:
		if not Gen5Mon.add_move(field.data, mon, move):
			Gen5Mon.forget_move(mon, 0)
			Gen5Mon.add_move(field.data, mon, move)
	field.battles.fight({"kind": Gen5FieldBattles.Kind.WILD, "wild": [mon], "dream_ball": DREAM_BALL, "scripted": true})
	while field.battles.busy():
		await field.passed
	return int(field.battles.wild_result() == Gen5FieldBattles.Told.CAUGHT)
