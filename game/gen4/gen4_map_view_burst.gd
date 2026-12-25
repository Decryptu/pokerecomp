class_name Gen4MapViewBurst
extends MeshInstance3D

## One little model of `hiden_effect` with all its animations, for [Gen4MapViewMoves].

enum Kind { LEAVES, RUBBLE, SPRAY, FOAM, WHIRLPOOL }

const ARCHIVE: StringName = &"hiden_effect"
const MODELS: Array[Vector3i] = [Vector3i(3, 0, 3), Vector3i(8, 4, 4), Vector3i(14, 12, 2), Vector3i(11, 9, 2), Vector3i(16, 15, 1)] ## The model, its first animation and how many.

static var _next: int = 0

var kind: Kind
var _atlas: NdsModelAtlas
var _owner: StringName
var _player: NdsModelPlayer


## [param model] and [param textures], its set in the atlas, are shared by all of a kind.
func _init(view: Gen4MapView, which: Kind, model: NdsModel, textures: int, loops: int) -> void:
	kind = which
	_atlas = view.atlas
	_owner = StringName("burst:%d" % _next)
	_next += 1
	var files: Array[PackedByteArray] = []
	for index: int in MODELS[kind].z:
		files.append(view.files.member(ARCHIVE, MODELS[kind].y + index))
	var jointed: bool = NdsModelJoints.parse(files[0]) != null
	var baked := NdsModelMesh.new()
	var rows: Array[Dictionary] = _atlas.add_model(model, textures, _owner, false)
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


func step() -> bool: ## False once all of it is over.
	_player.step()
	for track: int in _player.tracks.size():
		if not _player.is_done(track):
			return true
	return false


func drop() -> void:
	_atlas.forget_model(_owner)
	queue_free()
