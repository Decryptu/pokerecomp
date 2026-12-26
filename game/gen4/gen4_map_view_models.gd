class_name Gen4MapViewModels
extends RefCounted
## Models that are no part of the land, which a mechanism of the map shows for as long as their animations last:
## the rows `model_add` and `model_remove`.

var _view: Gen4MapView
var _atlas: NdsModelAtlas
var _known: Dictionary[String, Array] = {} ## The model and its texture set.
var _shown: Dictionary[int, Gen4MapViewBurst] = {} ## By tag.


func _init(view: Gen4MapView) -> void:
	_view = view


static func length(files: Gen4Files, archive: StringName, animations: PackedInt32Array) -> int: ## In frames, of the longest.
	var frames: int = 0
	for index: int in animations:
		var file: PackedByteArray = files.member(archive, index)
		var animation: NdsModelAnimation = NdsModelAnimation.parse(file)
		frames = maxi(frames, animation.frames if animation != null else NdsModelJoints.parse(file).frames)
	return frames


func take(row: Dictionary) -> bool:
	match String(row["kind"]):
		"model_add":
			_remove(row["tag"])
			var shown: Gen4MapViewBurst = _made(row["archive"], row["model"], row["animations"])
			shown.position = row["at"]
			_shown[int(row["tag"])] = shown
			return true
		"model_remove":
			_remove(row["tag"])
			return true
	return false


func _made(archive: StringName, model: int, animations: PackedInt32Array) -> Gen4MapViewBurst:
	if _atlas != _view.atlas:
		_atlas = _view.atlas
		_known.clear()
	var key: String = "%s:%d" % [archive, model]
	if not _known.has(key):
		var file: PackedByteArray = _view.files.member(archive, model)
		_known[key] = [NdsModel.parse(file), _atlas.add_set(NdsTexture.open(file))]
	var files: Array[PackedByteArray] = []
	for index: int in animations:
		files.append(_view.files.member(archive, index))
	return Gen4MapViewBurst.new(_view, _known[key][0], _known[key][1], files, 1)


func _remove(tag: int) -> void:
	if _shown.has(tag):
		_shown[tag].drop()
		_shown.erase(tag)


func step() -> void:
	for tag: int in _shown.keys():
		if not _shown[tag].step():
			_remove(tag)


func close() -> void:
	for tag: int in _shown.keys():
		_remove(tag)
