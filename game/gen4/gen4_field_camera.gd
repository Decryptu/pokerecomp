class_name Gen4FieldCamera
extends RefCounted

## What the field does with its camera besides following somebody: leaning in at a door, swaying for
## a quake, and moving aside for a script or a shop's list.

const FIELD: float = TAU / 65536.0 ## A step of the field of view.
const NEARER: int = 12 ## `ov5_021D4798`: each step, nine times.
const NEARER_STEPS: int = 9
const BACK: int = 16 ## `ov5_021D47DC`: each step, from [constant LEANT] nearer.
const LEANT: int = 96

const SHIVER: Array[int] = [1, 2, 3, 2, 1, 0] ## `Field_DoPoisonEffect`: how far aside each band is, step by step.
const BAND: int = 10 ## Lines.

var view: Gen4MapView
var aside: float = 0.0 ## To the right, in DS units: a shop's.
var _nudge := Vector3.ZERO ## Tiles.
var _sway := Vector2.ZERO ## DS units, as far as it goes.
var _frames: int = 0
var _times: int = 0
var _swayed: int = 0
var _whole: float = 0.0 ## The map's own field of view.
var _shivered: int = -1
var _lens: Gen4TransitionLens
var _lean: int = 0
var _leaning: int = 0


func _init(over: Gen4MapView) -> void:
	view = over


func open() -> void: ## Another map was opened.
	_whole = view.camera.half_view
	_lean = 0
	_leaning = 0
	_times = 0
	_nudge = Vector3.ZERO


func zoom(nearer: bool) -> void:
	_leaning = 1 if nearer else -1
	_swayed = 0
	if not nearer:
		_lean = LEANT
		_look()
	else:
		_lean = 0


func shift(by: Vector3i) -> void:
	_nudge = Gen4FieldPage.tiles(by)


func lean(row: Dictionary) -> void: ## A map's own camera, and the angles it leans to, in 65536ths of a turn.
	if row.has("distance"):
		view.camera.set_flat(false)
		view.camera.set_distance(row["distance"])
		view.camera.set_clip(row["clip"])
		_whole = row["half_view"] * FIELD
		view.camera.set_half_view(_whole)
	view.camera.set_angles(Vector3(row["angles"]) * FIELD)


func shake(across: int, down: int, frames: int, times: int) -> void:
	_sway = Vector2(across, down)
	_frames = frames
	_times = times
	_swayed = 0


func shiver(screen: Gen4Surface) -> void: ## A poisoned step: the picture comes apart in bands, and closes.
	if _shivered < 0:
		_lens = Gen4TransitionLens.new()
		screen.add_child(_lens)
		_shivered = 0


func _shake_bands() -> void:
	if _shivered >= SHIVER.size():
		_lens.queue_free()
		_shivered = -1
		return
	var lines := PackedInt32Array()
	for line: int in Gen4TransitionLens.LINES:
		lines.append(SHIVER[_shivered] * (1 if line / BAND % 2 == 1 else -1))
	_lens.shift(lines)
	_shivered += 1


func target(at: Vector3) -> Vector3: ## One step's, for whoever is followed at [param at], in tiles.
	if _shivered >= 0:
		_shake_bands()
	if _leaning != 0:
		_lean += NEARER if _leaning > 0 else -BACK
		if _lean <= 0 or _lean >= NEARER * NEARER_STEPS:
			_leaning = 0
		_look()
	var out: Vector3 = at + _nudge + Vector3(aside / Gen4MapView.TILE, 0.0, 0.0)
	if _times > 0:
		_swayed += 1
		var how_far: float = sin(TAU * _swayed / _frames) / Gen4MapView.TILE
		out += Vector3(_sway.x * how_far, _sway.y * how_far, 0.0)
		if _swayed >= _frames:
			_swayed = 0
			_times -= 1
	return out


func _look() -> void:
	view.camera.set_half_view(maxf(_whole - _lean * FIELD, FIELD))
