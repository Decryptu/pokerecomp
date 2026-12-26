class_name Gen4MapViewBurst
extends MeshInstance3D

## One little model with all its animations at once: of `hiden_effect` for [Gen4MapViewMoves], of any archive for
## [Gen4MapViewModels].

static var _next: int = 0

var _atlas: NdsModelAtlas
var _owner: StringName
var _player: NdsModelPlayer


## [param model] and [param textures], its set in the atlas, are shared by all of a kind.
func _init(view: Gen4MapView, model: NdsModel, textures: int, files: Array[PackedByteArray], loops: int) -> void:
	_atlas = view.atlas
	_owner = StringName("burst:%d" % _next)
	_next += 1
	var jointed: bool = files.any(func(file: PackedByteArray) -> bool: return NdsModelJoints.parse(file) != null)
	var baked := NdsModelMesh.new()
	var rows: Array[Dictionary] = _atlas.add_model(model, textures, _owner, false)
	for file: PackedByteArray in files:
		_blend(rows, model, NdsModelAnimation.parse(file))
	baked.add(model, model.pose(), rows, jointed)
	_player = NdsModelPlayer.new(_atlas, model, _owner, textures, baked)
	var materials: Array[ShaderMaterial] = _atlas.more_materials() if jointed else _atlas.materials
	if jointed:
		_player.materials = materials
	for file: PackedByteArray in files:
		_player.add(file, loops)
	mesh = baked.mesh(materials)
	custom_aabb = Gen4MapViewProp.AROUND
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(self)


## Solid at first by the model's own word, so what an animation fades has to be drawn for it from the start.
static func _blend(rows: Array[Dictionary], model: NdsModel, colours: NdsModelAnimation) -> void:
	if colours == null or colours.kind != NdsModelAnimation.COLOURS:
		return
	for track: int in colours.materials.size():
		if not range(colours.frames).any(func(frame: int) -> bool: return colours.colours(track, frame)[4] < NdsModelAtlas.FULL):
			continue
		for index: int in rows.size():
			if model.materials[index]["name"] == colours.materials[track]:
				rows[index]["kinds"] = PackedInt32Array([NdsModelMesh.BLENDED])


func step() -> bool: ## False once all of it is over.
	_player.step()
	for track: int in _player.tracks.size():
		if not _player.is_done(track):
			return true
	return false


func drop() -> void:
	_atlas.forget_model(_owner)
	queue_free()
