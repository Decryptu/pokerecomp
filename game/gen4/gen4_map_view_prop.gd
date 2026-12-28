class_name Gen4MapViewProp
extends RefCounted

## One prop standing on a map. Most are part of their block's mesh. One that a script plays an
## animation on, moves or hides gets an instance, material rows and a player of its own first,
## which [method Gen4MapViewBlock.free_prop] asks for.

const AROUND := AABB(Vector3.ONE * -Gen4MapView.BLOCK / 2.0, Vector3.ONE * Gen4MapView.BLOCK) ## For a jointed mesh, whose own box means nothing.

const GLOWS_FIRST: float = 4096.0 ## Before the clouds' shadows and the water, whose corners lie lower on the screen.
const AS_MADE: int = -1 ## In the place of [member alpha].

static var _next: int = 0

var number: int = 0 ## The model the map names, even where the placeholder stands in for it.
var index: int = -1 ## Its place in its block's own list.
var position := Vector3.ZERO ## In DS units.
var turn := Basis.IDENTITY
var stretch := Vector3.ONE
var shown: bool = true
var pace: float = 1.0 ## Pictures a step.
var alpha: int = AS_MADE ## Of 31, see [method fade].
var model: Gen4MapViewModel
var node: MeshInstance3D ## Null while it is part of the block.
var owner: StringName = &"" ## Its rows', once it has its own.
var _player: NdsModelPlayer
var _playing: int = -1
var _due: float = 0.0
var _facing := Basis.IDENTITY ## The camera's, for a model that [member Gen4MapViewModel.faces] it.
var _atlas: NdsModelAtlas


func setup(atlas: NdsModelAtlas, which: int, made: Gen4MapViewModel) -> void:
	_atlas = atlas
	number = which
	model = made


func become(which: int, made: Gen4MapViewModel) -> void: ## Another thing, once it stands alone.
	rest()
	setup(_atlas, which, made)
	node.mesh = made.mesh()
	node.custom_aabb = AROUND if made.moving else AABB()
	update()


func place() -> Transform3D:
	if model != null and model.faces:
		var to: Basis = NdsModelPose.upright_at(turn.y, _facing) if model.model.stands_up else _facing
		return Transform3D(to * Basis.from_scale(stretch), position + turn * (stretch * model.pivot)).translated_local(-model.pivot)
	return Transform3D(turn * Basis.from_scale(stretch), position)


func stand(parent: Node3D) -> void: ## An instance of its own, still drawn with the model's rows.
	if node != null:
		return
	node = MeshInstance3D.new()
	node.mesh = model.mesh()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if model.moving:
		node.custom_aabb = AROUND
		node.sorting_offset = -GLOWS_FIRST if model.model.faces_camera else 0.0
	parent.add_child(node)
	update()


func update() -> void: ## After [member position], [member turn], [member stretch] or [member shown] changed. The map may not be in the scene yet.
	if node != null:
		node.transform = (node.get_parent() as Node3D).transform.affine_inverse() * place()
		node.visible = shown and alpha != 0


## `MapPropOneShotAnimationManager_PlayAnimation`: [param index] is one of the model's own up to
## four. The last frame stays, a door keeps open, until another is played or [method rest].
func play(index: int, loops: int = 1, reversed: bool = false) -> bool:
	if index < 0 or index >= model.animations.size() or not play_files([model.animations[index]], loops, reversed):
		return false
	_playing = index
	return true


func play_files(files: Array[PackedByteArray], loops: int = 1, reversed: bool = false) -> bool: ## All at once; with none it stands as the model was made.
	if node == null:
		return false
	rest()
	owner = StringName("prop:%d" % _next)
	_next += 1
	var mesh := NdsModelMesh.new()
	var jointed: bool = model.moving or files.any(func(file: PackedByteArray) -> bool: return NdsModelJoints.parse(file) != null)
	model.bake(mesh, owner, jointed, alpha != AS_MADE)
	_player = NdsModelPlayer.new(_atlas, model.model, owner, model.texture_set, mesh)
	var materials: Array[ShaderMaterial] = _atlas.more_materials() if jointed else _atlas.materials
	if jointed:
		model.rest(materials, mesh)
		_player.materials = materials
		node.custom_aabb = AROUND
	for file: PackedByteArray in files:
		_player.add(file, loops, reversed)
	node.mesh = mesh.mesh(materials)
	if alpha != AS_MADE:
		_thin()
	return true


func fade(to: int) -> void: ## All of it, however thin its parts are made; whole again it is drawn as before.
	if to == alpha:
		return
	alpha = to
	if owner == &"":
		if to < NdsModelAtlas.FULL:
			play_files([])
	elif to == NdsModelAtlas.FULL and _player.tracks.is_empty():
		rest()
		alpha = AS_MADE
	else:
		_thin()
	update()


func _thin() -> void:
	for material: Dictionary in model.model.materials:
		for row: int in _atlas.rows_of(owner, material["name"]):
			_atlas.set_alpha(row, alpha)


func rest() -> void: ## Back to how the model stands with nothing playing.
	if owner == &"":
		return
	node.mesh = model.mesh()
	_atlas.forget_model(owner)
	owner = &""
	_player = null
	_playing = -1


func end() -> void: ## As if it had played to its end.
	if _player == null:
		return
	for number_of: int in _player.tracks.size():
		var track: NdsModelPlayer.Track = _player.tracks[number_of]
		track.done = true
		_player.seek(number_of, 0 if track.reversed else track.last)


func seek(frame: int, track: int = 0) -> void:
	if _player != null and _player.tracks[track].frame != frame:
		_player.seek(track, frame)


func pause(paused: bool) -> void:
	for track: NdsModelPlayer.Track in _player.tracks if _player != null else ([] as Array[NdsModelPlayer.Track]):
		track.running = not paused


func is_playing() -> bool:
	return _player != null and _player.tracks.any(func(track: NdsModelPlayer.Track) -> bool: return not track.done)


func playing() -> int: ## Which animation it shows, -1 for none; still so once that is over.
	return _playing


func step(facing: Basis) -> void:
	if model.faces and facing != _facing:
		_facing = facing
		update()
	_due += pace
	while _due >= 1.0:
		_due -= 1.0
		if _player != null:
			_player.step()


func leave() -> void: ## Its block goes.
	if node != null:
		rest()
		node.queue_free()
		node = null
