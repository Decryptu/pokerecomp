class_name Gen5MapViewMachinery
extends RefCounted
## What a zone's machinery adds to its map: a body for each [Gen5Thing], and the fog that it has in place of the zone's.

const PALETTE: String = "_pl" ## A texture's name ends so for its own.

var haze: Dictionary = {} ## [member Gen5FieldPuzzle.haze], as last seen.
var _view: Gen4MapView
var _bodies: Dictionary[Gen5Thing, Body] = {}
var _models: Dictionary = {} ## By file and number.
var _sets: Dictionary = {} ## Of textures, by file.
var _bounds: Dictionary = {} ## By file and number too.
var _made: int = 0
var _lit: bool = false
var _glow: int = -1


class Body extends Gen4ModelBody:
	const FULL: int = NdsModelAtlas.FULL
	const SLACK: float = 64.0 ## What its animations may move it by, besides as much again as it is wide.
	var thing: Gen5Thing
	var owner: StringName
	var painted: Array[Gen5Thing.Motion] = [] ## Those that change its materials, in the order of the player's tracks.
	var thin: bool = false ## It was see-through once.
	var plates: Dictionary ## [member Gen5Thing.painted], as it was made.
	var _sheet: int ## The atlas's number of its textures.
	var _likes: Dictionary[String, String] = {}
	var _moving: Dictionary[Gen5Thing.Motion, NdsModelJoints] = {}
	var _seen: Array = []
	var _alpha: int = FULL
	var _own_atlas: NdsModelAtlas
	var _known: Dictionary ## The bounds of every model so far.
	var _clear: bool = false
	var _bounds := AABB() ## Without its animations.
	var _light := Transform3D.IDENTITY


	func _init(atlas: NdsModelAtlas, of_thing: Gen5Thing, of_model: NdsModel, textures: int, files: Gen4Files, whose: StringName, known: Dictionary) -> void:
		thing = of_thing
		owner = whose
		thin = thing.alpha < FULL
		plates = thing.painted
		_sheet = textures
		_own_atlas = atlas
		_known = known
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
		if not _known.has(thing.model):
			var mesh := NdsModelMesh.new()
			mesh.add(model, model.pose(), rows)
			_known[thing.model] = Gen4MapViewDark.bounds_of(mesh)
		_bounds = _known[thing.model]
		var out: Array[Dictionary] = super(rows)
		if thin:
			for index: int in out.size():
				out[index] = _grouped(out[index], Vector2i(0, FULL))
		return out


	func is_stale() -> bool: ## Its materials are no longer changed by the same animations: only a new one has them as they were made.
		var on: Array[Gen5Thing.Motion] = thing.motions.filter(func(motion: Gen5Thing.Motion) -> bool: return motion.on and not _moving.has(motion))
		return on != painted or thing.alpha < FULL and not thin or not is_same(plates, thing.painted)


	static func _first(draws: Array[Dictionary]) -> Transform3D:
		return (draws[0]["now"] as NdsModelPose.Matrix).place


	func space() -> Transform3D: ## What a lamp lights.
		return place.transform * _light


	func _foot() -> Transform3D: ## Of the cone that it is, as [Gen4MapViewDark] has them.
		var wide := Vector3(_bounds.size.x * thing.lamp.x / 2.0, _bounds.size.y, _bounds.size.z * thing.lamp.x / 2.0)
		return Transform3D(Basis.from_scale(wide), _bounds.get_center() - Vector3(0.0, _bounds.size.y / 2.0, 0.0))


	func _is_seen(now: Transform3D, sides: Array[Plane]) -> bool:
		var reach: float = _bounds.size.length() * now.basis.get_scale().abs()[now.basis.get_scale().abs().max_axis_index()] + SLACK
		var middle: Vector3 = now * _bounds.get_center()
		return not sides.any(func(side: Plane) -> bool: return side.distance_to(middle) > reach)


	func _paint(change: Callable) -> void:
		for material: Dictionary in model.materials:
			for row: int in _own_atlas.rows_of(owner, material["name"]):
				change.call(row, material)


	func _colour_plates() -> void:
		for name: String in plates:
			var like: String = plates[name].get("like", name)
			if _likes.get(name, name) == like:
				continue
			_likes[name] = like
			var sheet: NdsTexture = _own_atlas.texture_set(_sheet)
			for material: Dictionary in model.materials:
				if material["texture"] == name:
					var rows: Array = _own_atlas.rows_of(owner, material["name"])
					_own_atlas.set_picture(rows, _sheet, sheet.textures.find(name), sheet.palettes.find(like + PALETTE))


	static func _between(poses: Array[Dictionary]) -> Dictionary: ## Half of each when two animations move it (`NNSi_G3dAnmBlendJnt`).
		if poses.size() < 2:
			return poses[0] if poses.size() == 1 else {}
		var out: Dictionary = {}
		for node: int in poses[0]:
			var sum: Dictionary = {"shift": Vector3.ZERO, "scale": Vector3.ZERO, "x": Vector3.ZERO, "y": Vector3.ZERO}
			for pose_of: Dictionary in poses:
				var one: Dictionary = pose_of[node]
				sum.shift += one["shift"] / poses.size()
				sum.scale += one["scale"] / poses.size()
				sum.x += one["turn"].x
				sum.y += one["turn"].y
			out[node] = {"shift": sum.shift, "turn": Basis(sum.x, sum.y, sum.x.cross(sum.y)).orthonormalized(), "scale": sum.scale}
		return out


	func follow(facing: Basis, sides: Array[Plane]) -> void: ## [param sides]: of what the camera sees.
		var now := Transform3D(thing.turn * Basis.from_scale(thing.size), thing.at)
		place.visible = thing.shown and thing.alpha > 0 and _is_seen(now, sides)
		if not place.visible:
			return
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
		_colour_plates()
		var seen: Array = [now.basis, facing if model.faces_camera else null, sight.frame if sight != null else 0]
		for motion: Gen5Thing.Motion in _moving:
			if motion.on:
				seen.append(motion)
				seen.append(int(motion.at))
		if seen == _seen:
			return
		_seen = seen
		var poses: Array[Dictionary] = []
		for index: int in range(3, seen.size(), 2):
			poses.append(_moving[seen[index]].pose(model, seen[index + 1]))
		var moved: Dictionary = _between(poses)
		stand(moved, facing)
		if thing.lamp != Vector2.ZERO:
			_light = _first(model.pose(moved)) * _first(model.pose()).affine_inverse() * _foot()


func _init(view: Gen4MapView) -> void:
	_view = view


func step(field: Gen5Field) -> void: ## After each of the field's.
	var puzzle: Gen5FieldPuzzle = field.puzzle
	var things: Array[Gen5Thing] = puzzle.things if puzzle != null else ([] as Array[Gen5Thing])
	if field.flare.thing != null:
		things = things + ([field.flare.thing] as Array[Gen5Thing])
	var sides: Array[Plane] = _view.camera.get_frustum() if _view.camera.is_inside_tree() else ([] as Array[Plane])
	for gone: Gen5Thing in _bodies.keys():
		if gone not in things:
			_drop(gone)
	for thing: Gen5Thing in things:
		if _bodies.has(thing) and _bodies[thing] != null and _bodies[thing].is_stale():
			_drop(thing)
		if not _bodies.has(thing):
			_bodies[thing] = _build(thing)
		if _bodies[thing] != null:
			_bodies[thing].follow(_view.camera.basis, sides)
	_shine(puzzle.covers if puzzle != null else ([] as Array[Transform3D]))
	haze = puzzle.haze if puzzle != null else {}
	if puzzle != null and puzzle.glow != _glow:
		_glow = puzzle.glow
		(_view as Gen5MapView).field_light().strike(_glow, 1)


func _shine(covers: Array[Transform3D] = []) -> void: ## And the lamps nearest to what the camera looks at.
	var around: Vector3 = _view.camera.target
	var lamps: Array[Transform3D] = []
	var tip: float = 0.0
	for body: Body in _bodies.values():
		if body != null and body.thing.lamp != Vector2.ZERO and body.place.visible:
			lamps.append(body.space())
			tip = body.thing.lamp.y
	if lamps.is_empty() and covers.is_empty() and not _lit:
		return
	_lit = not lamps.is_empty() or not covers.is_empty()
	lamps.sort_custom(func(first: Transform3D, second: Transform3D) -> bool:
		return first.origin.distance_squared_to(around) < second.origin.distance_squared_to(around))
	Gen4MapViewDark.light(_view.atlases(), covers + lamps, tip, covers.size())


func _build(thing: Gen5Thing) -> Body:
	if not _models.has(thing.model):
		_models[thing.model] = NdsModel.parse(_view.files.member(thing.model[0], thing.model[1]), thing.model[2])
	if not _sets.has(thing.texture):
		_sets[thing.texture] = _set_of(thing)
	if _models[thing.model] == null:
		return null
	_made += 1
	var sheet: int = _sets[thing.texture] if thing.painted.is_empty() else _set_of(thing)
	var out := Body.new(_view.atlas, thing, _models[thing.model], sheet, _view.files, StringName("thing:%d" % _made), _bounds)
	_view.add_child(out.place)
	return out


func _set_of(thing: Gen5Thing) -> int: ## Its textures, with what is painted over them.
	var textures: NdsTexture = NdsTexture.open(_view.files.member(thing.texture[0], thing.texture[1]))
	if textures == null:
		return -1
	for name: String in thing.painted:
		textures.paint(name, name + PALETTE, thing.painted[name].pixels, thing.painted[name].words)
	return _view.atlas.add_set(textures)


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
