class_name Gen4FieldGoldCamera
extends RefCounted
## The camera of HeartGold's scenes on the map (`legend_cutscene_camera.c`, `camera_translation.c`): put at a place
## counted from whoever it follows, taken there little by little, and given back.

class Pose extends RefCounted:
	var look := Vector3.ZERO
	var angles := Vector3.ZERO
	var half_view: float = 0.0
	var distance: float = 0.0
	var clip := Vector2.ZERO

var _shows: Gen4FieldShows
var _kept: Pose = null


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows


func _camera() -> Gen4MapViewCamera:
	return _shows.page.view.camera


func _pose() -> Pose:
	var camera: Gen4MapViewCamera = _camera()
	var now := Pose.new()
	now.look = camera.target
	now.angles = camera.angles
	now.half_view = camera.half_view
	now.distance = camera.distance
	now.clip = camera.clip
	return now


func _asked(row: Dictionary, from: Vector3) -> Pose:
	var there: Pose = _pose()
	there.look = from + row["offset"]
	there.angles = Vector3(row["angle"], 0.0, 0.0) * Gen4MapViewCamera.TURN
	there.half_view = row["half_view"] * Gen4MapViewCamera.TURN
	there.distance = row["distance"]
	return there


func _put(there: Pose) -> void:
	var camera: Gen4MapViewCamera = _camera()
	camera.target = there.look
	camera.set_angles(there.angles)
	camera.set_half_view(there.half_view)
	camera.set_distance(there.distance)


func on_camera_keep(_row: Dictionary) -> void:
	_kept = _pose()


func on_camera_go(row: Dictionary) -> void: ## `LegendCutscene_MoveCamera`
	_put(_asked(row, _kept.look))
	_camera().set_clip(row["clip"])


func on_camera_path(row: Dictionary) -> void: ## `SetCameraTranslationPath`
	var camera: Gen4MapViewCamera = _camera()
	if row.has("clip"):
		camera.set_clip(row["clip"])
	_shows.start(_travel.bind(_asked(row, camera.followed() - camera.shift), row["frames"]))


func on_camera_back(row: Dictionary) -> void:
	if _kept == null:
		return
	if row["frames"] > 0:
		_shows.start(_travel.bind(_kept, row["frames"]))
	else:
		_put(_kept)
		_camera().set_clip(_kept.clip)


func _travel(there: Pose, frames: int) -> void:
	var from: Pose = _pose()
	var now: Pose = _pose()
	for frame: int in frames:
		var part: float = float(frame + 1) / frames
		now.look = from.look.lerp(there.look, part)
		now.angles = Vector3(lerpf(from.angles.x, there.angles.x, part), 0.0, 0.0)
		now.half_view = lerpf(from.half_view, there.half_view, part)
		now.distance = lerpf(from.distance, there.distance, part)
		_put(now)
		await _shows.ticked
	if there == _kept:
		_camera().set_clip(there.clip)


func on_camera_roll(row: Dictionary) -> void: ## `CelebiCutscene_SwirlEffect`
	_shows.start(_roll.bind(row["turns"], row["frames"]))


func _roll(turns: float, frames: int) -> void:
	var camera: Gen4MapViewCamera = _camera()
	for frame: int in frames:
		camera.up = Vector3.UP.rotated(Vector3.BACK, turns * TAU * (frame + 1) / frames)
		camera.set_angles(camera.angles)
		await _shows.ticked
	camera.up = Vector3.UP
