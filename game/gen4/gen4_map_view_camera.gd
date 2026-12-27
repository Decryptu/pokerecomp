class_name Gen4MapViewCamera
extends Camera3D

## `camera.c` and `field_camera.c`: a camera a fixed way off from what it follows, from the row of
## the cartridge's own table a map header names. The DS shows 192 lines; when the window holds
## more, [member lines] says how many, and the picture grows around the same middle.

signal stretched

const LINES: float = 192.0
const ASPECT: float = 4.0 / 3.0
const UNITS: float = 4096.0
const TURN: float = TAU / 65536.0
const TABLE: float = TAU / 4096.0 ## A step of `FX_SinCosTable_`, which every angle is cut down to.
const CORNER := Vector2(-0.5, 0.5)
const HISTORY: int = 7
const DELAY: int = 6 ## Steps the camera's height stays behind what it follows.
const ORTHOGRAPHIC: int = 1
const HALF_DEPTH: float = 16384.0

var lines: float = LINES: set = set_lines
var tilt: float = 0.0 ## How far up the picture is moved, on the nearest plane, with the eye where it is.
var target := Vector3.ZERO ## What it looks at, in DS units.
var distance: float = 0.0
var angles := Vector3.ZERO
var half_view: float = 0.0 ## Of the vertical field of view, in radians.
var shift := Vector3.ZERO ## HeartGold: added to both ends.
var stretch := Vector2.ONE: ## Of all it sees: the rows of `MTX_OrthoW`, too coarse for square pixels.
	set(value):
		if stretch != value:
			stretch = value
			stretched.emit()
var clip := Vector2.ZERO ## The cartridge's own near and far, which its fog is measured with.
var delayed: bool = true
var up := Vector3.UP
var edges: NdsEdgeLines ## Null where `G3X_EdgeMarking` is off.
var _last := Vector3.ZERO
var _heights := PackedFloat32Array()
var _at: int = 0
var _flat: bool = false


func _init() -> void:
	keep_aspect = Camera3D.KEEP_HEIGHT
	process_physics_priority = 1
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK


## [param type] is the map header's `camera`; HeartGold's rows are longer.
func open(table: PackedByteArray, type: int, long_rows: bool) -> void:
	var size: int = 36 if long_rows else 24
	var row: PackedByteArray = table.slice(clampi(type, 0, table.size() / size - 1) * size)
	distance = row.decode_s32(0) / UNITS
	angles = Vector3(row.decode_u16(4), row.decode_u16(6), row.decode_u16(8)) * TURN
	_flat = row[12] == ORTHOGRAPHIC
	half_view = row.decode_u16(14) * TURN
	shift = Vector3(row.decode_s32(24), row.decode_s32(28), row.decode_s32(32)) / UNITS if long_rows else Vector3.ZERO
	set_clip(Vector2(row.decode_s32(16), row.decode_s32(20)) / UNITS)


func set_clip(value: Vector2) -> void: ## `Camera_SetClipping`
	clip = value
	near = clip.x
	far = clip.y
	_frame()


## What the DS's fog takes for a depth, 0..32767: a part of its own, one by the distance's inverse, one by the distance.
func fog_depth() -> Vector3:
	var span: float = clip.y - clip.x
	var both: float = (clip.x + clip.y) / span
	if _flat: # `MTX_OrthoW` rounds to a 4096th, which is a sixth of what the distance counts for.
		return Vector3(HALF_DEPTH * (1.0 - roundf(both * UNITS) / UNITS) - 1.0, 0.0, HALF_DEPTH * roundf(2.0 * UNITS / span) / UNITS)
	return Vector3(HALF_DEPTH * (1.0 + both) - 1.0, -2.0 * HALF_DEPTH * clip.x * clip.y / span, 0.0)


func set_lines(value: float) -> void:
	lines = value
	if edges != null:
		edges.count_lines(lines)
	_frame()


func mark_edges(atlas: NdsModelAtlas, colours: Array[Vector3i], bare: bool = false) -> void: ## As in [NdsEdgeLines]; another atlas takes the place of the last. No colours: no lines.
	if edges != null:
		edges.free()
		edges = null
	if colours.is_empty():
		return
	edges = NdsEdgeLines.new(atlas, colours, bare)
	edges.count_lines(lines)
	add_child(edges)


func set_distance(value: float) -> void:
	distance = value
	_frame()
	_place()


func set_angles(value: Vector3) -> void:
	angles = value
	_place()


func set_half_view(value: float) -> void:
	half_view = value
	_frame()


func set_tilt(value: float) -> void:
	tilt = value
	_frame()


func set_flat(on: bool) -> void: ## `Camera_ComputeProjectionMatrix` with the other type.
	_flat = on
	_frame()


static func _sine(angle: float) -> float: ## `FX_SinIdx`, as coarse as the cartridge's.
	return roundf(sin(floorf(angle / TABLE + 0.001) * TABLE) * UNITS) / UNITS


static func _cosine(angle: float) -> float:
	return roundf(cos(floorf(angle / TABLE + 0.001) * TABLE) * UNITS) / UNITS


## The DS looks through the corner of a pixel, not its middle, hence [constant CORNER].
func _frame() -> void:
	var slope: float = _sine(half_view) / maxf(_cosine(half_view), 1.0 / UNITS)
	projection = Camera3D.PROJECTION_ORTHOGONAL if _flat else Camera3D.PROJECTION_FRUSTUM
	size = maxf(slope * (distance if _flat else near) * 2.0 * lines / LINES, 0.001)
	stretch = _coarse(slope * distance) if _flat else Vector2.ONE
	var corner: Vector2 = CORNER * size / lines
	h_offset = corner.x if _flat else 0.0
	v_offset = corner.y if _flat else 0.0
	frustum_offset = Vector2.ZERO if _flat else corner + Vector2(0.0, tilt)


static func _coarse(tall: float) -> Vector2: ## What a 4096th makes of one over half the picture.
	var half := Vector2(tall * ASPECT, tall)
	return (Vector2(UNITS, UNITS) / half).round() * half / UNITS


func jump(to: Vector3) -> void: ## Straight there, with no height still to catch up on.
	target = to
	_last = to
	_heights.resize(HISTORY)
	_heights.fill(0.0)
	_at = 0
	_place()


func track(to: Vector3) -> void: ## One 30 Hz step: `Camera_AdjustDeltaPos` keeps the height a few steps late.
	var move: Vector3 = to - _last
	_last = to
	if delayed:
		_heights[_at] = move.y
		_at = (_at + 1) % HISTORY
		move.y = _heights[_at]
	target += move
	_place()


func keep_late(on: bool) -> void: ## `Camera_SetHistoryUnk24`
	delayed = on
	_heights.fill(0.0)


func followed() -> Vector3:
	return _last


func away() -> Vector3: ## From what it looks at to where it stands.
	var across: float = distance * _cosine(angles.x)
	return Vector3(_sine(angles.y) * across, _sine(-angles.x) * distance, _cosine(angles.y) * across)


func stand() -> Transform3D: ## From where it sees what lies at the origin.
	return Transform3D(Basis.looking_at(-away(), up), away()) if not away().is_zero_approx() else Transform3D.IDENTITY


func _place() -> void:
	if not away().is_zero_approx():
		look_at_from_position(target + shift + away(), target + shift, up)
