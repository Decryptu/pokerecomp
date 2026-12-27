class_name Gen5MapViewMachinery
extends RefCounted
## What a zone's machinery adds to its map: a body for each [Gen5Thing] of [member Gen5FieldPuzzle.things], as its
## animations have it that frame, and the fog that it has in place of the zone's.

var haze: Dictionary = {} ## [member Gen5FieldPuzzle.haze], as last seen.
var _view: Gen4MapView
var _bodies: Dictionary[Gen5Thing, Body] = {}
var _models: Dictionary = {} ## By file and number.
var _sets: Dictionary = {} ## Of textures, by file.
var _made: int = 0
var _lit: bool = false


class Body extends Gen4ModelBody:
	const FULL: int = NdsModelAtlas.FULL
	const FAR: float = 480.0 ## No lamp is that wide.
	var thing: Gen5Thing
	var owner: StringName
	var painted: Array[Gen5Thing.Motion] = [] ## Those that change its materials, in the order of the player's tracks.
	var thin: bool = false ## It was see-through once.
	var _moving: Dictionary[Gen5Thing.Motion, NdsModelJoints] = {}
	var _seen: Array = []
	var _alpha: int = FULL
	var _own_atlas: NdsModelAtlas
	var _clear: bool = false
	var _foot := Transform3D.IDENTITY ## Of the cone that a lamp is, as [Gen4MapViewDark] has them.
	var _light := Transform3D.IDENTITY


	func _init(atlas: NdsModelAtlas, of_thing: Gen5Thing, of_model: NdsModel, textures: int, files: Gen4Files, whose: StringName) -> void:
		thing = of_thing
		owner = whose
		thin = thing.alpha < FULL
		_own_atlas = atlas
		var movements: Array[PackedByteArray] = []
		for motion: Gen5Thing.Motion in thing.motions:
			var bytes: PackedByteArray = files.member(motion.file[0], motion.file[1])
			var moves: NdsModelJoints = NdsModelJoints.parse(bytes, motion.file[2])
			if moves != null:
				_moving[motion] = moves
			elif motion.on:
				painted.append(motion)
				movements.append(bytes)
		super(atlas, of_model, textures, movements, owner)


	func _over_time(rows: Array[Dictionary]) -> Array[Dictionary]:
		if thing.lamp != Vector2.ZERO:
			var mesh := NdsModelMesh.new()
			mesh.add(model, model.pose(), rows)
			var bounds: AABB = Gen4MapViewDark.bounds_of(mesh)
			var wide := Vector3(bounds.size.x * thing.lamp.x / 2.0, bounds.size.y, bounds.size.z * thing.lamp.x / 2.0)
			_foot = _first(model.pose()).affine_inverse() * Transform3D(Basis.from_scale(wide), bounds.get_center() - Vector3(0.0, bounds.size.y / 2.0, 0.0))
		var out: Array[Dictionary] = super(rows)
		if thin:
			for index: int in out.size():
				out[index] = _grouped(out[index], Vector2i(0, FULL))
		return out


	func is_stale() -> bool: ## Its materials are no longer changed by the same animations: only a new one has them as they were made.
		var on: Array[Gen5Thing.Motion] = thing.motions.filter(func(motion: Gen5Thing.Motion) -> bool: return motion.on and not _moving.has(motion))
		return on != painted or thing.alpha < FULL and not thin


	static func _first(draws: Array[Dictionary]) -> Transform3D:
		return (draws[0]["now"] as NdsModelPose.Matrix).place


	func space() -> Transform3D: ## What a lamp lights.
		return place.transform * _light


	func _paint(change: Callable) -> void:
		for material: Dictionary in model.materials:
			for row: int in _own_atlas.rows_of(owner, material["name"]):
				change.call(row, material)


	func follow(facing: Basis, around: Vector3) -> void:
		place.visible = thing.shown and thing.alpha > 0 and (thing.lamp == Vector2.ZERO or thing.at.distance_squared_to(around) < FAR * FAR)
		if not place.visible:
			return
		var now := Transform3D(thing.turn * Basis.from_scale(thing.size), thing.at)
		if now != place.transform:
			place.transform = now
		for track: int in painted.size():
			if player.tracks[track].frame != int(painted[track].at):
				player.seek(track, int(painted[track].at))
		if thin and _alpha != thing.alpha:
			_alpha = thing.alpha
			_paint(func(row: int, material: Dictionary) -> void: _own_atlas.set_alpha(row, (material["attributes"] >> 16 & FULL) * _alpha / FULL))
		if _clear != thing.clear:
			_clear = thing.clear
			_paint(func(row: int, material: Dictionary) -> void: _own_atlas.set_fogged(row, not _clear and material["attributes"] & NdsModelAtlas.FOG != 0))
		var moved: Dictionary = {}
		var seen: Array = [now.basis, facing if model.faces_camera else null, sight.frame if sight != null else 0]
		for motion: Gen5Thing.Motion in _moving:
			if motion.on:
				seen.append(motion)
				seen.append(int(motion.at))
		if seen == _seen:
			return
		_seen = seen
		for index: int in range(3, seen.size(), 2):
			moved.merge(_moving[seen[index]].pose(model, seen[index + 1]), true)
		stand(moved, facing)
		if thing.lamp != Vector2.ZERO:
			_light = _first(model.pose(moved)) * _foot


func _init(view: Gen4MapView) -> void:
	_view = view


func step(puzzle: Gen5FieldPuzzle) -> void: ## After each of the field's.
	var things: Array[Gen5Thing] = puzzle.things if puzzle != null else ([] as Array[Gen5Thing])
	for gone: Gen5Thing in _bodies.keys():
		if gone not in things:
			_drop(gone)
	for thing: Gen5Thing in things:
		if _bodies.has(thing) and _bodies[thing].is_stale():
			_drop(thing)
		if not _bodies.has(thing):
			_bodies[thing] = _build(thing)
		if _bodies[thing] != null:
			_bodies[thing].follow(_view.camera.basis, _view.camera.target)
	_shine()
	haze = puzzle.haze if puzzle != null else {}


func _shine() -> void: ## The lamps nearest to what the camera looks at.
	var around: Vector3 = _view.camera.target
	var lamps: Array[Transform3D] = []
	var tip: float = 0.0
	for body: Body in _bodies.values():
		if body != null and body.thing.lamp != Vector2.ZERO and body.place.visible:
			lamps.append(body.space())
			tip = body.thing.lamp.y
	if lamps.is_empty() and not _lit:
		return
	_lit = not lamps.is_empty()
	lamps.sort_custom(func(first: Transform3D, second: Transform3D) -> bool:
		return first.origin.distance_squared_to(around) < second.origin.distance_squared_to(around))
	Gen4MapViewDark.light(_view.atlases(), lamps, tip)


func _build(thing: Gen5Thing) -> Body:
	if not _models.has(thing.model):
		_models[thing.model] = NdsModel.parse(_view.files.member(thing.model[0], thing.model[1]), thing.model[2])
	if not _sets.has(thing.texture):
		var textures: NdsTexture = NdsTexture.open(_view.files.member(thing.texture[0], thing.texture[1]))
		_sets[thing.texture] = _view.atlas.add_set(textures) if textures != null else -1
	if _models[thing.model] == null:
		return null
	_made += 1
	var out := Body.new(_view.atlas, thing, _models[thing.model], _sets[thing.texture], _view.files, StringName("thing:%d" % _made))
	_view.add_child(out.place)
	return out


func _drop(thing: Gen5Thing) -> void:
	var body: Body = _bodies[thing]
	_bodies.erase(thing)
	if body != null:
		body.place.queue_free()
		_view.atlas.forget_model(body.owner)


func close() -> void:
	for thing: Gen5Thing in _bodies.keys():
		_drop(thing)
	_shine()
