class_name Gen4WorldRegions
extends RefCounted
## One land block cut into the regions a player walks freely, square by square. A square under a bridge belongs to
## one region for each height it is crossed at.

const SIDE: int = Gen4WorldGround.SIDE
const WALL: int = Gen4WorldGround.WALL
const APART: int = Gen4WorldGround.APART
const NORTH: int = Gen4Object.Way.NORTH
const WEST: int = Gen4Object.Way.WEST

var _behaviours: PackedByteArray
var _kinds: PackedByteArray
var _heights: PackedInt32Array
var _layers: Dictionary
var _far: bool ## Platinum's ledges that are jumped two at a time.
var _of := PackedInt32Array() ## A square's label, before those that turned out to be one are joined.
var _over: Dictionary = {} ## Square to `[height, kind, label]`s.
var _parents := PackedInt32Array()
var _needs := PackedByteArray()
var _pairs: Dictionary = {}


func _init(behaviours: PackedByteArray, kinds: PackedByteArray, heights: PackedInt32Array, layers: Dictionary, far: bool) -> void:
	_behaviours = behaviours
	_kinds = kinds
	_heights = heights
	_layers = layers
	_far = far


func read() -> Dictionary: ## See [method Gen4WorldGround.regions].
	_of.resize(_kinds.size())
	_of.fill(-1)
	var leaps := PackedInt32Array()
	for at: int in _kinds.size():
		var kind: int = _kinds[at]
		if kind == WALL:
			_note_ledge(at, leaps)
			continue
		var beside: bool = at & 31 != 0 and _kinds[at - 1] != WALL
		var above: bool = at >= SIDE and _kinds[at - SIDE] != WALL
		var west: bool = kind & APART == 0 and beside and _kinds[at - 1] == kind and _heights[at - 1] == _heights[at]
		var north: bool = kind & APART == 0 and above and _kinds[at - SIDE] == kind and _heights[at - SIDE] == _heights[at]
		if kind & APART != 0:
			_label_apart(at, leaps)
		elif west:
			_of[at] = _of[at - 1]
			if north and _of[at] != _of[at - SIDE]:
				_join(_of[at], _of[at - SIDE])
		else:
			_of[at] = _of[at - SIDE] if north else _add(kind)
		if beside != west:
			_meet(at, at - 1, WEST)
		if above != north:
			_meet(at, at - SIDE, NORTH)
	return _settled(leaps)


func _add(kind: int) -> int:
	_parents.append(_parents.size())
	_needs.append(kind)
	return _parents.size() - 1


func _top(label: int) -> int:
	while _parents[label] != label:
		label = _parents[label]
	return label


func _join(one: int, other: int) -> void:
	one = _top(one)
	other = _top(other)
	_parents[maxi(one, other)] = mini(one, other)


func _note_ledge(at: int, leaps: PackedInt32Array) -> void:
	var way: int = Gen4FieldTiles.JUMPS.find(_behaviours[at])
	if way >= 0:
		leaps.append_array([at, way, 1])
	elif _far and Gen4FieldTiles.DOUBLE_JUMPS.has(_behaviours[at]):
		leaps.append_array([at, Gen4FieldTiles.DOUBLE_JUMPS.find(_behaviours[at]), 2])


## A square with needs of its own, side walls, or a bridge above it.
func _label_apart(at: int, leaps: PackedInt32Array) -> void:
	var kind: int = _kinds[at] & ~APART
	var tile: int = _behaviours[at]
	if _is_ramp(at):
		leaps.append_array([at, Gen4Object.Way.EAST if tile == Gen4FieldTiles.RAMP_EAST else WEST, 0])
	if not _layers.has(at):
		_of[at] = _add(kind)
		return
	var levels: Array = []
	var heights: PackedInt32Array = _layers[at]
	for index: int in heights.size():
		var here: int = kind
		if Gen4FieldTiles.bridge(tile) and kind == Gen4WorldGround.PLAIN:
			here = _under(tile) if index < heights.size() - 1 else Gen4WorldGround.RIDDEN if _far_bike(tile) else kind
		levels.append([heights[index], here, _add(here)])
	_over[at] = levels
	_of[at] = levels[-1][2]


func _is_ramp(at: int) -> bool:
	return _behaviours[at] == Gen4FieldTiles.RAMP_EAST or _behaviours[at] == Gen4FieldTiles.RAMP_WEST


func _under(tile: int) -> int: ## `bridge_over_water`: what flows below.
	return Gen4WorldGround.WATER if tile == 0x73 or tile == 0x78 or tile == 0x7C else Gen4WorldGround.PLAIN


static func _far_bike(tile: int) -> bool:
	return Gen4FieldTiles.bike_bridge_vertical(tile) or Gen4FieldTiles.bike_bridge_horizontal(tile)


func _levels(at: int) -> Array: ## `[height, kind, label]` for each height a square is crossed at.
	return _over.get(at, [[_heights[at], _kinds[at] & ~APART, _of[at]]])


func _meet(at: int, to: int, way: int) -> void: ## Two squares side by side that are not simply the same ground.
	if Gen4FieldTiles.walls(_behaviours[at], way) or Gen4FieldTiles.walls(_behaviours[to], way ^ 1) or _is_ramp(at) or _is_ramp(to):
		return
	for one: Array in _levels(at):
		var other: Array = nearest(_levels(to), one)
		if other.is_empty() or nearest(_levels(at), other) != one:
			continue
		if one[1] == other[1] and one[1] < Gen4WorldGround.RIDDEN:
			_join(one[2], other[2])
		else:
			_pairs[one[2] << 32 | other[2]] = true


## Of the heights a square is crossed at, the one stepped onto from [param from]; empty where the step is too steep.
static func nearest(levels: Array, from: Array) -> Array:
	var out: Array = []
	var least: int = Gen4FieldGround.STEP_LIMIT
	for level: Array in levels:
		var climbed: bool = level[1] in [Gen4WorldGround.FALL, Gen4WorldGround.CLIFF] or from[1] in [Gen4WorldGround.FALL, Gen4WorldGround.CLIFF]
		var rise: int = absi(_flat(level[0]) - _flat(from[0]))
		if rise < least or climbed and out.is_empty():
			least = mini(rise, least)
			out = level
	return out


static func _flat(height: int) -> int:
	return 0 if height == Gen4Heights.NONE else height


func _settled(leaps: PackedInt32Array) -> Dictionary: ## Labels become regions counted from 0.
	var numbers := PackedInt32Array()
	numbers.resize(_parents.size())
	var needs := PackedByteArray()
	for label: int in _parents.size():
		if _parents[label] == label:
			numbers[label] = needs.size()
			needs.append(_needs[label] & ~APART)
		else:
			numbers[label] = numbers[_top(label)]
	for at: int in _of.size():
		if _of[at] >= 0:
			_of[at] = numbers[_of[at]]
	for levels: Array in _over.values():
		for level: Array in levels:
			level[2] = numbers[level[2]]
	var ways: Dictionary = {}
	for pair: int in _pairs:
		ways[numbers[pair >> 32] << 32 | numbers[pair & 0xFFFFFFFF]] = true
	var out := PackedInt32Array()
	for pair: int in ways:
		out.append_array([pair >> 32, pair & 0xFFFFFFFF])
	return {"of": _of, "layers": _over, "heights": _heights, "kinds": _kinds, "needs": needs, "ways": out, "leaps": leaps}
