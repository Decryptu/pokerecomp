class_name Gen4MapViewBurst
extends Node3D

## One little model with all its animations at once: of `hiden_effect` for [Gen4MapViewMoves], of any archive for
## [Gen4MapViewModels].

static var _next: int = 0

var plays: bool = true
var stays: bool = false ## Its last picture, once all of it is over.
var span := Vector2i.ZERO: ## The pictures it goes round in, up to the second.
	set(value):
		span = value
		_go(value.x)
var at := Vector3.ZERO
var over: Gen4Object ## Whom it goes along with, [member at] away.
var _view: Gen4MapView
var _atlas: NdsModelAtlas
var _owner: StringName
var _body: Gen4ModelBody
var _loops: int
var _longest: int = 1 ## Its longest animation, in pictures.
var _at: int = 0


## [param model] and [param textures], its set in the atlas, are shared by all of a kind.
func _init(view: Gen4MapView, model: NdsModel, textures: int, files: Array[PackedByteArray], loops: int, atlas: NdsModelAtlas = view.atlas) -> void:
	_view = view
	_atlas = atlas
	_owner = StringName("burst:%d" % _next)
	_next += 1
	_loops = loops
	_body = Gen4ModelBody.new(atlas, model, textures, files, _owner)
	if _body.joints != null:
		_longest = _body.joints.frames
	for track: NdsModelPlayer.Track in _body.player.tracks:
		_longest = maxi(_longest, track.last + 1)
	add_child(_body.place)
	view.add_child(self)
	_go(0)


func _go(to: int) -> void:
	_at = to
	for track: int in _body.player.tracks.size():
		_body.player.seek(track, _picture(_body.player.tracks[track].last + 1))
	if _body.joints != null:
		_body.frame = _picture(_body.joints.frames)
	_body.pose(basis.orthonormalized().inverse() * _view.camera.basis)


func _picture(count: int) -> int: ## Of an animation of so many: a shorter one waits at its end for the others.
	return _at % count if _loops == NdsModelPlayer.FOREVER or _at < count * _loops else count - 1


func step() -> bool: ## False once all of it is over.
	if over != null:
		position = Vector3(over.position) / Gen4MapViewPerson.UNITS + at
	if not plays:
		return true
	_go(span.x if span.y > 0 and _at + 1 >= span.y else _at + 1)
	return stays or span.y > 0 or _loops == NdsModelPlayer.FOREVER or _at < _longest * _loops - 1


func drop() -> void:
	_atlas.forget_model(_owner)
	queue_free()
