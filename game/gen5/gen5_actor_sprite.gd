class_name Gen5ActorSprite
extends Gen4ObjectSprite
## The picture of a person or thing of the field, and its shadow.

const SHADOW_UP := Vector3(0.0, 1.0, 0.0)
const IN_THE_OPEN: int = 1 ## Lights, a bit each.
const IN_SHADE: int = 8
const ROUNDED: float = 0.625 ## Of a texel, that pictures upside down lie further up.

var step: int = 0 ## The one that comes next.
var ended: bool = false ## The animation went through once, whether it starts again or stays.
var _dim: bool = false
var _wait: int = 0
var _loops: int = 0
var _face: int = 0 ## With its flips.


func set_shade_aside(value: Vector3) -> void:
	shade_aside = value
	_shade.position = SHADOW_UP + value


func turn_shadow(yaw: float) -> void: ## It lies along the camera's way.
	_shade.rotation.y = yaw


func wear(id: int) -> bool:
	_dim = _dim and id == graphics
	return super(id)


func dim(on: bool) -> void: ## `FieldActor_SyncLights`: in the shade the last light falls on it, not the first.
	if on == _dim or _rows.is_empty():
		return
	_dim = on
	for row: int in _rows:
		sheet.atlas.set_lights(row, IN_SHADE if on else IN_THE_OPEN)
	sheet.atlas.commit()


func play(which: int) -> void:
	animation = which
	seek(0.0)


func seek(at: float) -> void:
	step = int(at)
	_wait = 0
	_loops = 0
	ended = false
	_shown = Vector2i(-1, -1)


func progress() -> float:
	return float(_clip.tracks[0].frame) if _clip != null else float(step)


func advance(_steps: float = 1.0) -> bool:
	if _clip != null:
		return super(1.0)
	if sheet == null or animation >= _scripts().size():
		_show()
		return true
	if _wait > 0:
		_wait -= 1
	else:
		_take_step()
	_show()
	return ended


func _scripts() -> Array[PackedInt32Array]:
	return (sheet as Gen5MapViewSheet).scripts


func _take_step() -> void:
	var script: PackedInt32Array = _scripts()[animation]
	for guard: int in 8:
		if step >= script.size():
			ended = true
			return
		var word: int = script[step]
		var with: int = word >> 16 & 0xFFFF
		match word & Gen5ActorMotions.FACE:
			Gen5ActorMotions.Command.STAY:
				ended = true
				return
			Gen5ActorMotions.Command.GO_TO:
				step = with
				ended = true
			Gen5ActorMotions.Command.CHANGE:
				play(mini(with, _scripts().size() - 1))
				script = _scripts()[animation]
			Gen5ActorMotions.Command.REPEAT:
				_loops = _loops + 1 if _loops < with >> 8 else 0
				step = with & 0xFF if _loops > 0 else step + 1
			_:
				_face = word & 0xFFFF
				_wait = maxi(with - 1, 0)
				step += 1
				return


func _show() -> void:
	if _rows.is_empty():
		return
	var now := Vector2i(_face, int(shiny))
	if now == _shown:
		return
	_shown = now
	var size: Vector2i = sheet.model.materials[0]["size"]
	sheet.atlas.set_picture(_rows, sheet.texture_set, (sheet as Gen5MapViewSheet).picture(_face & Gen5ActorMotions.FACE), int(shiny), white)
	for row: int in _rows:
		sheet.atlas.set_matrix(row, flipped(_face, size))
	sheet.atlas.commit()


static func flipped(face: int, size: Vector2i) -> Transform2D:
	var across: bool = face & Gen5ActorMotions.FLIP_ACROSS != 0
	var over: bool = face & Gen5ActorMotions.FLIP_UPRIGHT != 0
	return Transform2D(Vector2(-1.0 if across else 1.0, 0.0), Vector2(0.0, -1.0 if over else 1.0),
		Vector2(size.x if across else 0, size.y - ROUNDED if over else 0.0))
