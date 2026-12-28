class_name Gen5MapViewMirror
extends Gen4MapViewMirror
## Somebody upside down in water or in a shining floor (`effect_reflect.c`).

const DOWN: Dictionary[StringName, float] = {&"water": 33.0, &"mirror": 25.0}
const TOWARDS: Array[float] = [12.0, 6.0, 25.0] ## By the size of the picture.
const SWING: float = 0.25
const SPEED: float = 1.0 / 64.0
const SHORTER: float = 1.0 / 16.0
const SPREAD: float = 0x12A / 4096.0 ## How much further out it is for each unit from the middle.
const BIG: int = 2
const BIG_DOWN: Array[float] = [8.0, 3.5]
const HIGHER: float = 1.5 ## Pictures of 32 texels, but in these zones.
const LEVELS: Dictionary[int, float] = {113: -0.5, 143: 0.5, 345: -0.5, 363: -5.5}
const AVENUE: int = 490 ## Its floor shines, and the camera there is low or high.
const AVENUE_BACK: float = 12.0
const AVENUE_DOWN: float = 8.0
const AVENUE_DEEPER: float = 0xEA / 4096.0
const AVENUE_LOW: int = 4000
const AVENUE_HIGH: int = 10000
const AVENUE_CLOSER: float = 0x230 / 4096.0

var _field: Gen5Field


func _paint(view: Gen4MapView) -> void:
	_field = (view as Gen5MapView).field()
	_wave = SPEED / (_sheet as Gen5MapViewSheet).stretch
	mesh = _sheet.mesh(_owner)
	_rows = _sheet.atlas.rows_of(_owner, _sheet.model.materials[0]["name"])
	if _field.puzzle != null:
		for row: int in _rows:
			_sheet.atlas.set_lights(row, _field.puzzle.mirrored_by)


func step() -> void:
	var person := _person as Gen5MapViewPerson
	var stretch: float = (_sheet as Gen5MapViewSheet).stretch
	visible = person.sprite.visible
	_swing(SWING / stretch)
	scale = Vector3(1.0 + _wide, 1.0 - SHORTER / stretch, 1.0)
	var who: Gen4Object = person.who
	var jump: Vector3 = Vector3(who.jump) / Gen4MapViewPerson.UNITS
	var aside: Vector3 = Vector3(who.nudge) / Gen4MapViewPerson.UNITS
	var at: Vector3 = Vector3(who.position) / Gen4MapViewPerson.UNITS + Vector3(jump.x, 0.0, TOWARDS[person.size()] - jump.z)
	var level: int = _field.ground.height(who.position.y, int(at.x * Gen4MapViewPerson.UNITS), int(at.z * Gen4MapViewPerson.UNITS))
	if level != Gen4FieldGround.NO_HEIGHT:
		at.y = level / Gen4MapViewPerson.UNITS
	at += Vector3(aside.x, -DOWN[kind] - aside.y, -aside.z)
	if person.size() == BIG:
		at.y -= BIG_DOWN[int(Gen5FieldTiles.has(who.under, Gen5FieldTiles.Flag.MIRRORS))]
	elif person.size() == 0:
		at.y += LEVELS.get(_field.zone, HIGHER)
	position = _spread(at)
	_show()


func _spread(at: Vector3) -> Vector3:
	var middle: Vector3 = _field.camera.aim.floor()
	var by: float = SPREAD
	if _field.zone == AVENUE:
		var angle: int = _field.camera.pitch
		by -= AVENUE_CLOSER if angle > AVENUE_HIGH else 0.0
		at.z += (floorf(at.z) - middle.z) * AVENUE_DEEPER
		if (_person as Gen5MapViewPerson).size() == 0:
			at.z -= AVENUE_BACK
			at.y -= AVENUE_DOWN * (1.25 if angle <= AVENUE_LOW else 0.5 if angle > AVENUE_HIGH else 1.0)
	at.x += (floorf(at.x) - middle.x) * by
	return at


func _show() -> void:
	var now: Vector2i = _person.sprite.picture()
	if now == _seen or _rows.is_empty() or now.x < 0:
		return
	_seen = now
	var face: int = now.x ^ Gen5ActorMotions.FLIP_UPRIGHT
	_sheet.atlas.set_picture(_rows, _sheet.texture_set, (_sheet as Gen5MapViewSheet).picture(face & Gen5ActorMotions.FACE), now.y)
	for row: int in _rows:
		_sheet.atlas.set_matrix(row, Gen5ActorSprite.flipped(face, _sheet.model.materials[0]["size"]))
	_sheet.atlas.commit()
