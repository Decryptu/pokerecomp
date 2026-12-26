class_name Gen4FieldPillarModel
extends RefCounted

## A model that a scene of the Spear Pillar puts on the map (`Easy3DObject`). The scene moves its animations on by
## itself (`Easy3DAnim`), all at the same frame.

const LEAST: float = 0.001
const FIRST: int = 8 ## Drawn after what the map has that is translucent.

static var _made: int = 0

var place: Node3D
var _view: Gen4MapView
var _turned: Basis
var _body: Gen4ModelBody
var _owner: StringName
var _frame: float = 0.0
var _frames: int = 0


func _init(view: Gen4MapView, archive: StringName, member: int, movements: Array[int] = [], at: Vector3 = Vector3.ZERO, turned: Basis = Basis.IDENTITY) -> void:
	_view = view
	_turned = turned
	_owner = StringName("pillar:%d" % _made)
	_made += 1
	var files: Array[PackedByteArray] = []
	for movement: int in movements:
		files.append(view.files.member(archive, movement))
	var file: PackedByteArray = view.files.member(archive, member)
	_body = Gen4ModelBody.new(view.atlas, NdsModel.parse(file), view.atlas.add_set(NdsTexture.open(file)), files, _owner, false, FIRST)
	if _body.joints != null:
		_frames = _body.joints.frames
	place = _body.place
	place.transform = Transform3D(turned, at)
	view.add_child(place)
	_show()


func turn_order() -> void: ## The last of its parts is drawn first: the hardware goes by how low each reaches on the screen.
	for index: int in _body.parts.size():
		for made: ShaderMaterial in _body.parts[index].materials:
			made.render_priority = FIRST + _body.parts.size() - index


func size(by: Vector3) -> void: ## Never nothing: the renderer has to turn the matrix back.
	place.basis = _turned * Basis.from_scale(Vector3(_some(by.x), _some(by.y), _some(by.z)))


static func _some(by: float) -> float:
	return by if absf(by) > LEAST else LEAST


func forward() -> bool: ## `Easy3DAnim_Update`: true once it is over.
	_frame = minf(_frame + 1.0, _frames)
	_show()
	return _frame == _frames


func turn(speed: float) -> void: ## `Easy3DAnim_UpdateLooped`, which makes good a turn backwards only once.
	_frame += speed
	if speed > 0.0:
		_frame = fmod(_frame, _frames)
	elif _frame < 0.0:
		_frame += _frames
	_show()


func _show() -> void:
	_body.frame = clampi(int(_frame), 0, maxi(_frames - 1, 0))
	for track: int in _body.player.tracks.size():
		_body.player.seek(track, _body.frame)
	_body.pose(_view.camera.global_basis)


func leave() -> void:
	_view.atlas.forget_model(_owner)
	_view.remove_child(place)
	place.queue_free()
