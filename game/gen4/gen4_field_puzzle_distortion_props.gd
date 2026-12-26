class_name Gen4FieldPuzzleDistortionProps
extends RefCounted
## What floats in the Distortion World: the platforms and plants of each floor, which bob, and which appear and vanish by
## groups as the player goes by (`ov9_02249960.c`, ghost props), the waterfall and the portals, and Giratina's shadow.

enum Kind { SMALL = 0, LAST_PLATFORM = 19, SHADOW = 20, FLOWER = 22, ROCK = 23 }

const BOB: Array[float] = [0.0, -1.0, -2.0, -4.0, -5.0, -5.5, -5.75, -6.0] ## `sPlatformPropAnimOffsets`
const BOB_STEP: float = 0.5
const WHOLE: int = 31
const NEAR: int = 28 ## Squares from the player within which they bob: beyond nothing is seen.
const FIRST_TAG: int = 0x3000
const SHADOW_TAG: int = 0x2FFF
const SHADOW_ROW: int = 36
const SHADOW_NUMBER: int = 8 ## Its polygons', for edges of its own colour.
const APPEAR: StringName = &"SEQ_SE_PL_SYUWA3"
const NOISES: Dictionary[int, Array] = {Kind.FLOWER: [&"SEQ_SE_PL_MEKI2", &"SEQ_SE_PL_MEKI"], Kind.ROCK: [&"SEQ_SE_PL_FW089_2", &"SEQ_SE_PL_FW089_2"]}
const SHADOW_ANGLES: Array[Vector3] = [Vector3.ZERO, Vector3(0, 180, 0), Vector3(0, 90, 0), Vector3(0, 270, 0), Vector3(90, 0, 0)]
const DEGREE: float = 65536.0 / 360.0
const GIRATINA: int = 487


class Ghost extends RefCounted:
	var tag: int = 0
	var kind: int = 0
	var group: int = 0
	var square := Vector3i.ZERO
	var at := Vector3.ZERO
	var alpha: int = 0
	var bob: float = 0.0
	var rises: bool = false
	var frame: int = 0 ## Of a plant's growing.
	var last: int = 0


var _field: Gen4Field
var _data: Gen4FieldPuzzleDistortionData
var _ghosts: Dictionary[int, Array] = {} ## Map to its [Ghost]s.
var _hidden: Dictionary[int, int] = {} ## Map to a bit for each group that is not there.
var _simple: Dictionary[int, Array] = {} ## Map to the tags of its waterfall or portal.
var _next: int = FIRST_TAG


func _init(field: Gen4Field, data: Gen4FieldPuzzleDistortionData) -> void:
	_field = field
	_data = data


func spot(square: Vector3i, kind: int) -> Vector3: ## In units. The height is half a tile more than the square's, `MAP_OBJECT_COORD_CENTER_TO_FX32`.
	return Vector3(square * 16) + Vector3.ONE * 8.0 + Vector3(_data.offset(kind)) / Gen4FieldPuzzleDistortionData.UNITS


func add(kind: int, at: Vector3, angles: Vector3 = Vector3.ZERO) -> int: ## The tag of a new one.
	_next += 1
	_field.props.add_effect(_next, _data.model(kind), _data.moves(kind), at, angles)
	return _next


func hidden(map: int) -> int:
	return _hidden.get(map, 0)


func raise(floor: Gen4FieldPuzzleDistortionFloor, unseen: int) -> void: ## The ghosts of a floor.
	var all: Array[Ghost] = []
	_hidden[floor.map] = unseen
	for row: Dictionary in floor.ghosts:
		var ghost := Ghost.new()
		ghost.kind = row.kind
		ghost.group = row.group
		ghost.square = row.at
		ghost.at = spot(row.at, row.kind)
		ghost.alpha = 0 if unseen >> ghost.group & 1 != 0 else WHOLE
		ghost.bob = _field.state.random.next() % (0x1000 * BOB.size()) / 4096.0
		ghost.rises = true
		ghost.tag = add(row.kind, ghost.at)
		if NOISES.has(ghost.kind):
			_plant(ghost)
		if ghost.alpha == 0:
			_field.props.fade(ghost.tag, 0)
		all.append(ghost)
	_ghosts[floor.map] = all


func _plant(ghost: Ghost) -> void: ## One that grows, or crumbles, as it comes and goes.
	ghost.last = NdsModelJoints.parse(_field.files.member(&"fldeff", _data.moves(ghost.kind)[0])).frames
	if ghost.alpha == WHOLE:
		ghost.frame = ghost.last
		_field.props.leave_at_end(ghost.tag, 0)
	_field.props.pace(ghost.tag, 2.0)


func drop(map: int) -> void: ## All that is on a floor.
	for ghost: Ghost in _ghosts.get(map, []):
		_field.props.take_away(ghost.tag)
	_ghosts.erase(map)
	_hidden.erase(map)
	stand(map, [])


func stand(map: int, rows: Array[Dictionary]) -> void: ## `InitSimplePropsForMap`: they move for ever.
	for tag: int in _simple.get(map, []):
		_field.props.take_away(tag)
	_simple.erase(map)
	for row: Dictionary in rows:
		var tag: int = add(row.kind, spot(row.at, row.kind))
		_field.props.play(tag, 0, &"", 0)
		(_simple.get_or_add(map, []) as Array).append(tag)


func show_group(map: int, group: int, shown: bool) -> void:
	_hidden[map] = hidden(map) & ~(1 << group) if shown else hidden(map) | 1 << group


func step() -> void:
	for map: int in _ghosts:
		var unseen: int = hidden(map)
		for ghost: Ghost in _ghosts[map]:
			if NOISES.has(ghost.kind):
				_grow(ghost, unseen >> ghost.group & 1 == 0)
			else:
				_float(ghost, unseen >> ghost.group & 1 == 0)


func _float(ghost: Ghost, shown: bool) -> void: ## `DistWorldPlatformProp_AnimTick`
	if ghost.alpha != (WHOLE if shown else 0):
		if ghost.alpha == (0 if shown else WHOLE):
			_hum(APPEAR)
		ghost.alpha += 1 if shown else -1
		_field.props.fade(ghost.tag, ghost.alpha)
	var was: float = BOB[int(ghost.bob)]
	ghost.bob += BOB_STEP if ghost.rises else -BOB_STEP
	if ghost.bob < 0.0 or ghost.bob >= BOB.size():
		ghost.bob = clampf(ghost.bob, 0.0, BOB.size() - BOB_STEP)
		ghost.rises = not ghost.rises
	var feet: Vector3i = _field.player.body.tile
	if ghost.alpha == 0 or maxi(absi(feet.x - ghost.square.x), absi(feet.z - ghost.square.z)) > NEAR:
		return
	var now: float = BOB[int(ghost.bob)]
	if now != was or ghost.kind == Kind.SMALL:
		_field.props.move(ghost.tag, ghost.at + Vector3.UP * now * (0.5 if ghost.kind == Kind.SMALL and _is_stood_on(ghost.square) else 1.0))


func _is_stood_on(square: Vector3i) -> bool:
	for who: Gen4Object in _field.crowd.list:
		if who.tile == Vector3i(square.x, square.y * 2, square.z):
			return true
	return false


func _grow(ghost: Ghost, shown: bool) -> void: ## `DistWorldObstacleProp_AnimTick`
	var was: int = ghost.alpha
	var noises: Array = NOISES[ghost.kind]
	if shown:
		if ghost.alpha == 0:
			_hum(noises[1])
			_field.props.fade(ghost.tag, 2)
			_field.props.play(ghost.tag, 0)
		ghost.alpha = mini(ghost.alpha + 2, WHOLE)
		ghost.frame = mini(ghost.frame + 2, ghost.last)
	elif ghost.alpha > 0:
		if ghost.frame == ghost.last:
			_field.props.fade(ghost.tag, WHOLE - 1)
			_field.props.play(ghost.tag, 0, &"", 1, true)
		ghost.frame = maxi(ghost.frame - 2, 0)
		if ghost.alpha >= ghost.frame:
			if ghost.alpha == WHOLE:
				_hum(noises[0])
			ghost.alpha = maxi(ghost.alpha - 2, 0)
	if ghost.alpha != was:
		_field.props.fade(ghost.tag, ghost.alpha)


func _hum(noise: StringName) -> void: ## `PlaySoundIfNotActive`
	if not _field.sounds(&"effect"):
		_field.sound(noise)


## Giratina goes by under the ground or beside it (`DistWorldGiratinaShadowProp_AnimTick`); [param address] is a
## `DistWorldGiratinaShadowTemplate`.
func pass_by(address: int) -> void:
	var angles: int = _data.bytes[address + 6 - Gen4FieldPuzzleDistortionData.BASE]
	var at: Vector3 = Vector3(_data.square(address) * 16) + (Vector3.RIGHT * 8.0 if angles == 4 else Vector3.ZERO)
	var by: Vector3 = Vector3(_data.vector(address + 20)) / Gen4FieldPuzzleDistortionData.UNITS
	_field.props.add_effect(SHADOW_TAG, _data.model(Kind.SHADOW), _data.moves(Kind.SHADOW), at, SHADOW_ANGLES[angles] * DEGREE, false, SHADOW_NUMBER)
	_field.props.stretch(SHADOW_TAG, Vector3(_data.vector(address + 8)) / Gen4FieldPuzzleDistortionData.UNITS)
	_field.props.play(SHADOW_TAG, 0, &"", 0)
	match _data.bytes[address + 7 - Gen4FieldPuzzleDistortionData.BASE]:
		1:
			_field.put({"kind": "cry", "species": GIRATINA})
		2:
			_field.sound(&"SEQ_SE_DP_FW019")
	for left: int in _data.number(address + 32):
		await _field.passed
		if not _field.props.has(SHADOW_TAG):
			return
		at += by
		_field.props.move(SHADOW_TAG, at)
	_field.props.show(SHADOW_TAG, false)


func end_shadow() -> void:
	if _field.props.has(SHADOW_TAG):
		_field.props.take_away(SHADOW_TAG)
