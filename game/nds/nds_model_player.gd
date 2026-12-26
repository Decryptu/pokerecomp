class_name NdsModelPlayer
extends RefCounted

## Plays animation files on one model: its material rows in a [NdsModelAtlas], and the matrices of
## its joints when it has moving ones. Everything drawn with those rows moves together, the way
## the copies of a looping map prop do. [method step] is one 30 Hz step.

const FOREVER: int = -1


class Track extends RefCounted:
	var animation: NdsModelAnimation
	var joints: NdsModelJoints
	var frame: int = 0
	var loops: int = FOREVER
	var reversed: bool = false
	var running: bool = true
	var done: bool = false
	var last: int = 0
	var targets: Array[Array] = [] ## The rows of each of the animation's materials.
	var sources: Array[Dictionary] = [] ## Their records in the model.
	var written: Array = [] ## The pictures last put there.


static var _gone: NdsModelPose.Matrix = _nothing()

var tracks: Array[Track] = []
var bones := PackedVector4Array() ## For the `bones` of [member materials], when there are joints.
var materials: Array[ShaderMaterial] = [] ## The jointed ones this player feeds.
var _atlas: NdsModelAtlas
var _model: NdsModel
var _owner: StringName
var _set: int = -1
var _mesh: NdsModelMesh


func _init(atlas: NdsModelAtlas, model: NdsModel, owner: StringName, set_number: int, mesh: NdsModelMesh = null) -> void:
	_atlas = atlas
	_model = model
	_owner = owner
	_set = set_number
	_mesh = mesh


func add(file: PackedByteArray, loops: int = FOREVER, reversed: bool = false) -> int: ## The track's number, -1 for a file that holds no animation.
	var track := Track.new()
	track.animation = NdsModelAnimation.parse(file)
	track.joints = NdsModelJoints.parse(file) if track.animation == null else null
	if track.animation == null and track.joints == null:
		return -1
	track.last = maxi((track.animation.frames if track.animation != null else track.joints.frames) - 1, 0)
	if track.animation != null and track.animation.kind != NdsModelAnimation.SHOWN:
		for name: String in track.animation.materials:
			track.targets.append(_atlas.rows_of(_owner, name))
			track.sources.append(_source(name))
			track.written.append(PackedStringArray())
	tracks.append(track)
	restart(tracks.size() - 1, loops, reversed)
	return tracks.size() - 1


func _source(name: String) -> Dictionary:
	for material: Dictionary in _model.materials:
		if material["name"] == name:
			return material
	return {}


func restart(number: int, loops: int = FOREVER, reversed: bool = false) -> void:
	var track: Track = tracks[number]
	track.loops = loops
	track.reversed = reversed
	track.running = true
	track.done = false
	track.frame = track.last if reversed else 0
	_apply(track)


func seek(number: int, frame: int) -> void:
	tracks[number].frame = clampi(frame, 0, tracks[number].last)
	_apply(tracks[number])


func step() -> void:
	for track: Track in tracks:
		if track.running and not track.done:
			_advance(track)


func is_done(number: int) -> bool:
	return tracks[number].done


## `MapPropAnimationManager_AdvanceAnimations`: done as soon as the last loop shows its last frame.
func _advance(track: Track) -> void:
	track.frame += -1 if track.reversed else 1
	if track.frame < 0 or track.frame > track.last:
		track.frame = track.last if track.reversed else 0
	_apply(track)
	if track.loops > 0 and track.frame == (0 if track.reversed else track.last):
		track.loops -= 1
		track.done = track.loops == 0


func _apply(track: Track) -> void:
	if track.joints != null:
		if _mesh != null:
			var draws: Array[Dictionary] = _model.pose(track.joints.pose(_model, track.frame))
			for sight: Track in tracks:
				if sight.animation != null and sight.animation.kind == NdsModelAnimation.SHOWN:
					hide(draws, sight)
			bones = _mesh.matrices(draws)
			for material: ShaderMaterial in materials:
				material.set_shader_parameter(&"bones", bones)
		return
	for index: int in track.targets.size():
		if not track.targets[index].is_empty():
			_paint(track, index)


static func _nothing() -> NdsModelPose.Matrix:
	var out := NdsModelPose.Matrix.new()
	out.place = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	return out


static func hide(draws: Array[Dictionary], sight: Track) -> void: ## What the nodes hide at this frame comes down to a point.
	for draw: Dictionary in draws:
		if not sight.animation.shown(draw["node"], sight.frame):
			draw["now"] = _gone
			(draw["stack"] as Array).fill(_gone)


func _paint(track: Track, index: int) -> void:
	var animation: NdsModelAnimation = track.animation
	var source: Dictionary = track.sources[index]
	match animation.kind:
		NdsModelAnimation.SHIFTS:
			var matrix: Transform2D = animation.shift(index, track.frame, source["size"])
			for row: int in track.targets[index]:
				_atlas.set_matrix(row, matrix)
		NdsModelAnimation.PICTURES:
			var names: PackedStringArray = animation.picture(index, track.frame)
			if names != track.written[index]:
				track.written[index] = names
				_picture(track.targets[index], names[0], names[1] if names[1] != "" else String(source["palette"]))
		NdsModelAnimation.COLOURS:
			var colours: PackedInt32Array = animation.colours(index, track.frame)
			for row: int in track.targets[index]:
				_atlas.set_colours(row, colours)
				_atlas.set_alpha(row, colours[4])


func _picture(rows: Array, texture: String, palette: String) -> void:
	var textures: NdsTexture = _atlas.texture_set(_set)
	if textures != null:
		_atlas.set_picture(rows, _set, textures.textures.find(texture), textures.palettes.find(palette))
