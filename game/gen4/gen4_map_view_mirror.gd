class_name Gen4MapViewMirror
extends MeshInstance3D

## Somebody upside down in water or in a shining floor (`ov5_021F17B8.c`, HeartGold's
## `ov01_021FDA74`): their own picture of now on the card `mirror`, which waves in water.

const MODELS: Dictionary = {&"heartgold": 35}
const SINNOH_MODEL: int = 20
const FOLLOWER_MODEL: int = 105 ## `mirror_p`
const DEEP: Dictionary[StringName, float] = {&"puddle": 12.0, &"water": 16.0, &"mirror": 12.0}
const HEARTGOLD_DEEP: Dictionary[StringName, float] = {&"puddle": 14.0, &"water": 20.0, &"mirror": 14.0}
const BACK: float = -7.0
const WAVE: float = 1.0 / 64.0
const WIDEST: float = 1.0 / 8.0
const MARGIN: float = 32.0

var kind: StringName
var _person: Gen4MapViewPerson
var _sheet: Gen4MapViewSheet
var _owner: StringName
var _rows: Array = []
var _seen := Vector2i(-1, -1)
var _wide: float = 0.0
var _wave: float = WAVE
var _heartgold: bool = false


func _init(view: Gen4MapView, person: Gen4MapViewPerson, surface: StringName) -> void:
	kind = surface
	_person = person
	_sheet = person.sprite.sheet
	_heartgold = view.family == &"heartgold"
	_owner = StringName("mirror:%d" % get_instance_id())
	extra_cull_margin = MARGIN
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint(view)
	view.add_child(self)
	step()


func _paint(view: Gen4MapView) -> void:
	mesh = _sheet.mirrored_mesh(view.files, FOLLOWER_MODEL if _person.follows() else int(MODELS.get(view.family, SINNOH_MODEL)), _owner)
	if mesh != null:
		_rows = _sheet.atlas.rows_of(_owner, _sheet.mirror.materials[0]["name"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _sheet != null:
		_sheet.atlas.forget_model(_owner)


func serves(person: Gen4MapViewPerson) -> bool: ## False once they wear something else.
	return person.sprite.sheet == _sheet


func step() -> void:
	visible = _person.sprite.visible
	_swing(WIDEST)
	scale = Vector3(1.0 + _wide, 1.0, 1.0)
	var jump: Vector3 = Vector3(_person.who.jump) / Gen4MapViewPerson.UNITS
	var at := Vector3(jump.x, -(HEARTGOLD_DEEP if _heartgold else DEEP)[kind], BACK - jump.z)
	if _heartgold:
		at.y -= jump.y / 6.0
		at.z = BACK + jump.z
	position = _person.stand() + at
	_show()


func _swing(widest: float) -> void:
	if kind == &"mirror":
		return
	_wide += _wave
	if absf(_wide) >= widest:
		_wide = clampf(_wide, -widest, widest)
		_wave = -_wave


func _show() -> void:
	var now: Vector2i = _person.sprite.picture()
	if now != _seen and not _rows.is_empty():
		_seen = now
		_sheet.atlas.set_picture(_rows, _sheet.texture_set, now.x, now.y)
		_sheet.atlas.commit()
