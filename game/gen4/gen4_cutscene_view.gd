class_name Gen4CutsceneView
extends Gen4TitleView

## The models of a cutscene on background 0 of a surface: each keeps the frames of its own animations (`Easy3DAnim`),
## which the page moves on. What a step left is drawn on the next one, so the page calls [method step] first.


class Film extends RefCounted: ## One animation file on one model.
	var joints: NdsModelJoints
	var track: int = -1 ## In the body's player, when it is of another kind.
	var frames: int
	var frame: float = 0.0


	func forward(speed: float) -> bool: ## `Easy3DAnim_Update`: true once it is over.
		frame = minf(frame + speed, frames)
		return frame == frames


	func turn(speed: float) -> void: ## `Easy3DAnim_UpdateLooped`
		frame = fmod(frame + speed, frames)


class Actor extends RefCounted:
	var body: Gen4ModelBody
	var films: Array[Film] = []
	var size := Vector3.ONE
	var shown: bool = true
	var at: Vector3:
		get:
			return body.at
		set(value):
			body.at = value


	func most() -> bool: ## Whether an animation has a frame left.
		return films.any(func(film: Film) -> bool: return film.frame + 1.0 < film.frames)


var actors: Array[Actor] = []
var brightness: int = 0: ## `G2_SetBlendBrightness` of the models and what is behind them, not of what [method carry] took.
	set(value):
		brightness = value
		_shade.color = Color(Color.WHITE if value > 0 else Color.BLACK, absi(value) / 16.0)
var _outline: Gen4CutsceneOutline
var _shade := ColorRect.new()
var _carried: Gen4Layer
var _past: Gen4Afterimage
var _stepped: bool = false ## Since it was last drawn.


func _init() -> void:
	super()
	_shade.size = Gen4Surface.SIZE
	_shade.color = Color.TRANSPARENT
	_room.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_room.add_child(_shade)


static func over(surface: Gen4Surface, priority: int) -> Gen4CutsceneView:
	var out := Gen4CutsceneView.new()
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	return out


func outline(edges: Array[Color]) -> void: ## `G3X_SetEdgeColorTable`, before any model is there.
	camera.cull_mask &= ~Gen4CutsceneOutline.LAYER
	_outline = Gen4CutsceneOutline.new(_room, edges)
	_room.move_child(_shade, -1)


func act(files: Gen4Files, archive: StringName, member: int, movements: Array[int] = [], at: Vector3 = Vector3.ZERO, shared: bool = false) -> Actor:
	var out := Actor.new()
	out.body = add(files, archive, member, movements, at, shared)
	if _outline != null:
		for part: Gen4ModelBody.Part in out.body.parts:
			_outline.add(part, out.body.place, _atlas.more_materials())
	var track: int = 0
	for number: int in movements:
		var film := Film.new()
		if NdsModelDict.block(files.unpacked(archive, number), NdsModelJoints.MAGIC) >= 0:
			film.joints = out.body.joints
			film.frames = film.joints.frames
		else:
			film.track = track
			film.frames = out.body.player.tracks[track].last + 1
			track += 1
		out.films.append(film)
	actors.append(out)
	return out


func carry(layer: Gen4Layer) -> void: ## Draws a background of the surface over the models, for [method trail] to hold it too.
	if _carried != null:
		_carried.queue_free()
	_carried = layer
	layer.reparent(_room, false)


func clear() -> void: ## For the models of another scene.
	for body: Gen4ModelBody in bodies:
		body.place.queue_free()
	bodies.clear()
	actors.clear()
	_owners.clear()
	_count = 0
	_atlas = NdsModelAtlas.new()


## `Camera_InitWithTarget`, numbers as in the cartridge.
func aim(target: Vector3i, distance: int, angles: Vector2i, half_view: int, clip: Vector2) -> void:
	for eye: Gen4MapViewCamera in _eyes():
		eye.distance = distance / Gen4MapViewCamera.UNITS
		eye.set_half_view(half_view * Gen4MapViewCamera.TURN)
		eye.set_clip(clip)
	point(target, angles)


func point(target: Vector3i, angles: Vector2i) -> void: ## The same camera, towards something else.
	for eye: Gen4MapViewCamera in _eyes():
		eye.angles = Vector3(angles.x, angles.y, 0.0) * Gen4MapViewCamera.TURN
		eye.jump(Vector3(target) / Gen4MapViewCamera.UNITS)


func _eyes() -> Array[Gen4MapViewCamera]:
	return [camera] if _outline == null else [camera, _outline.camera]


func trail(parts: Vector2i) -> void: ## From now on, a picture is that many sixteenths of the new one and of the last.
	_past = Gen4Afterimage.new(self, _room, parts)


func trail_off() -> void:
	_past.close()
	_past = null


func step() -> void:
	_stepped = true
	for actor: Actor in actors:
		actor.body.place.visible = actor.shown
		if actor.shown:
			actor.body.place.position = actor.at
			actor.body.place.scale = actor.size
			_film(actor)


func _film(actor: Actor) -> void:
	for film: Film in actor.films:
		var frame: int = mini(int(film.frame), film.frames - 1)
		if film.joints != null:
			actor.body.frame = frame
		else:
			actor.body.player.seek(film.track, frame)
	actor.body.pose(camera.basis)


func flush() -> void:
	super()
	_room.canvas_transform = Transform2D().scaled(Vector2(_room.size) / Vector2(Gen4Surface.SIZE))
	if _outline != null:
		_outline.draw(_room.size)
	if _carried != null:
		_carried.flush()
		for window: Node in _carried.get_children():
			window.call(&"flush")
	if _past != null and _stepped:
		_past.mix(_room.size)
	_stepped = false


func _draw() -> void:
	draw_texture_rect(_room.get_texture() if _past == null else _past.picture(), Rect2(Vector2.ZERO, Gen4Surface.SIZE), false)
