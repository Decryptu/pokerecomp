class_name NdsReach
extends RefCounted
## The squares of one map somebody can walk or swim to, with the height of each, found a few at a time so that no
## step waits for it. Where the ground is not loaded yet it goes on once the player comes near. Generation 5 reads its ground in its own way.

const WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT] ## By [enum Gen4Object.Way].

var map: int
var swims: bool
var heights: Dictionary[Vector2i, int] = {} ## 20.12.
var wild: Dictionary[StringName, PackedVector2Array] = {&"grass": PackedVector2Array(), &"surf": PackedVector2Array()}
var revision: int = 0 ## Moves with [member wild].
var _ground: Gen4FieldGround
var _doors: Dictionary[Vector2i, bool] = {}
var _open: Array[Vector2i] = []
var _waiting: Array[Vector2i] = []


func _init(ground: Gen4FieldGround, number: int, from: Gen4Object, in_water: bool, warps: Array[Dictionary]) -> void:
	_ground = ground
	map = number
	swims = in_water
	for row: Dictionary in warps:
		_doors[Vector2i(row.x, row.z)] = true
	_add(Vector2i(from.tile.x, from.tile.z), from.position.y)


func resume() -> void: ## Other ground was loaded.
	_open.append_array(_waiting)
	_waiting.clear()


func grow(squares: int) -> bool: ## Up to so many squares; true while there is more to look at.
	for _square: int in mini(squares, _open.size()):
		_look_around(_open.pop_back())
	return not _open.is_empty()


func _look_around(cell: Vector2i) -> void:
	for way: int in WAYS.size():
		var to: Vector2i = cell + WAYS[way]
		if heights.has(to) or not _is_inside(to):
			continue
		if not _ground.loaded(to.x, to.y):
			if not _waiting.has(cell):
				_waiting.append(cell)
			continue
		if _leads(cell, way, to):
			_add(to, _ground.height(heights[cell], Gen4FieldGround.centre(to.x), Gen4FieldGround.centre(to.y)))


func _is_inside(cell: Vector2i) -> bool:
	return _ground.matrix.header(cell.x >> 5, cell.y >> 5, map) == map


func _leads(cell: Vector2i, way: int, to: Vector2i) -> bool: ## Whether a step comes there.
	var next: int = _ground.behaviour(to.x, to.y)
	if _ground.tiles.surfable(next) and not swims or Gen4FieldTiles.walls(_ground.behaviour(cell.x, cell.y), way) \
			or Gen4FieldTiles.walls(next, Gen4Object.opposite(way)):
		return false
	return _ground.collision(heights[cell], to.x, to.y) == 0


func _wild_at(cell: Vector2i) -> StringName: ## How one is met there, or none.
	var tile: int = _ground.behaviour(cell.x, cell.y)
	return &"" if not _ground.tiles.wild(tile) else &"surf" if _ground.tiles.surfable(tile) else &"grass"


func _add(cell: Vector2i, y: int) -> void:
	heights[cell] = y if y != Gen4FieldGround.NO_HEIGHT else 0
	_open.append(cell)
	var method: StringName = _wild_at(cell)
	if method != &"" and not _doors.has(cell):
		wild.get_or_add(method, PackedVector2Array())
		wild[method].append(Vector2(cell))
		revision += 1
