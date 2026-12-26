class_name Gen4MapViewModels
extends RefCounted
## Models that are no part of the land, which a mechanism of the map shows for as long as their animations last:
## the rows `model_add`, `model_set` and `model_remove`.

const EFFECTS: StringName = &"fldeff"

var _view: Gen4MapView
var _atlas: NdsModelAtlas ## The land's, which goes with it.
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
			var shown: Gen4MapViewBurst = _made(row["archive"], row["model"], row["animations"], row.get("loops", 1))
			_shown[int(row["tag"])] = shown
			if row.has("faces"): ## Drawn flat on the floor by its own word.
				shown.basis = _view.camera.basis * Basis(Vector3.RIGHT, PI / 2.0)
			_change(shown, row)
			return true
		"model_set":
			if _shown.has(row["tag"]):
				_change(_shown[row["tag"]], row)
			return true
		"model_remove":
			_remove(row["tag"])
			return true
	return false


func _change(shown: Gen4MapViewBurst, row: Dictionary) -> void:
	if row.has("at"):
		shown.at = row["at"]
		shown.position = shown.at
	if row.has("over"):
		shown.over = row["over"]
	if row.has("size"):
		shown.scale = Vector3.ONE * float(row["size"])
	shown.visible = row.get("shown", shown.visible)
	shown.plays = row.get("plays", shown.plays)
	shown.stays = row.get("stays", shown.stays)
	if row.has("span"):
		shown.span = row["span"]


func _made(archive: StringName, model: int, animations: PackedInt32Array, loops: int) -> Gen4MapViewBurst:
	if _atlas != _view.atlas:
		_atlas = _view.atlas
		_known.clear()
	var atlas: NdsModelAtlas = _view.effects_atlas() if archive == EFFECTS else _view.atlas ## The field's effects are drawn nearer, with the people.
	var key: String = "%s:%d" % [archive, model]
	if not _known.has(key):
		var file: PackedByteArray = _view.files.member(archive, model)
		_known[key] = [NdsModel.parse(file), atlas.add_set(NdsTexture.open(file))]
	var files: Array[PackedByteArray] = []
	for index: int in animations:
		files.append(_view.files.member(archive, index))
	return Gen4MapViewBurst.new(_view, _known[key][0], _known[key][1], files, loops if loops > 0 else NdsModelPlayer.FOREVER, atlas)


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
