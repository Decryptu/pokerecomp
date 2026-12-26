class_name Gen4Reach
extends RefCounted
## The squares of one map somebody can walk or swim to, with the height of each, found a few at a time so that no
## step waits for it. Where the ground is not loaded yet it goes on once the player comes near.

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
	var y: int = heights[cell]
	var tile: int = _ground.behaviour(cell.x, cell.y)
	for way: int in WAYS.size():
		var to: Vector2i = cell + WAYS[way]
		if heights.has(to) or _ground.matrix.header(to.x >> 5, to.y >> 5, map) != map:
			continue
		if not _ground.loaded(to.x, to.y):
			if not _waiting.has(cell):
				_waiting.append(cell)
			continue
		var next: int = _ground.behaviour(to.x, to.y)
		if _ground.tiles.surfable(next) and not swims or Gen4FieldTiles.walls(tile, way) or Gen4FieldTiles.walls(next, Gen4Object.opposite(way)):
			continue
		if _ground.collision(y, to.x, to.y) == 0:
			_add(to, _ground.height(y, Gen4FieldGround.centre(to.x), Gen4FieldGround.centre(to.y)))


func _add(cell: Vector2i, y: int) -> void:
	heights[cell] = y if y != Gen4FieldGround.NO_HEIGHT else 0
	_open.append(cell)
	var tile: int = _ground.behaviour(cell.x, cell.y)
	if _ground.tiles.wild(tile) and not _doors.has(cell):
		wild[&"surf" if _ground.tiles.surfable(tile) else &"grass"].append(Vector2(cell))
		revision += 1
