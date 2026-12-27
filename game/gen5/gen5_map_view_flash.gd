class_name Gen5MapViewFlash
extends MeshInstance3D
## The dark of a cave but for what is near the player (`weather_flash.c`): a black tube from the camera's eye onwards, which
## Flash makes wider.

const DARK: float = 3.0
const LIT: float = 10.625
const LONG: float = 4.0
const FRAMES: int = 15

var _view: Gen4MapView
var _atlas := NdsModelAtlas.new()
var _wide: float = DARK
var _left: int = 0


func _init(view: Gen4MapView, lit: bool) -> void:
	_view = view
	_wide = LIT if lit else DARK
	var model: NdsModel = NdsModel.parse(view.files.member(&"field_wipe_3dobj", 0))
	var made := NdsModelMesh.new()
	made.add(model, model.pose(), _atlas.add_model(model, -1, &"flash", false))
	_atlas.set_parameter(&"marked", true)
	_atlas.commit()
	mesh = made.mesh(_atlas.materials)
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	view.camera.add_child(self)
	step()


func light(on: bool) -> void:
	_left = FRAMES if on else 0
	_wide = DARK


func busy() -> bool:
	return _left > 0


func step() -> void:
	if _left > 0:
		_left -= 1
		_wide = lerpf(LIT, DARK, float(_left) / FRAMES)
	var down: float = absf(_view.camera.global_basis.z.y) if _view.camera.is_inside_tree() else 1.0
	scale = Vector3(_wide, _wide * down, LONG)
