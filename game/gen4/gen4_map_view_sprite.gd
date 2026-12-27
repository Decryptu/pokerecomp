class_name Gen4ObjectSprite
extends Node3D

## A person or thing of the overworld, as the `billboard` code shows it, with its shadow. Whoever
## owns it says where it stands, which animation it plays and when it advances: nothing moves by
## itself. A walking person has a standing or walking animation for each way it can face (north,
## south, west, east), then the four running ones where its picture has them.

const SHADOW_AT := Vector3(-0.5, -4.0, 1.0) ## `ov5_021F1670`.
const MARGIN: float = 32.0 ## The renderer's idea of where a card is does not know that it turns.

static var _next: int = 0

var graphics: int = -1
var sheet: Gen4MapViewSheet
var animation: int = 0
var frame: float = 0.0 ## Along the whole sequence, not within the animation.
var lift := Vector3.ZERO: set = set_lift ## A jump's height and the like, in DS units; the shadow stays on the ground.
var shade_aside := Vector3.ZERO: set = set_shade_aside ## Where the shadow lies, from where it does most often.
var tilt: float = 0.0: set = set_tilt ## Degrees its card is turned about its middle.
var casts: bool = true: set = set_casts ## False hides the shadow: in tall grass or on water.
var shiny: bool = false: set = set_shiny ## A following Pokémon in its other colours.
var white: int = 0: set = set_white ## Of sixteen: how far its colours are blended to white, below 0 to black.
var _clip: NdsModelPlayer ## For the models that have an animation file.
var _view: Gen4MapView
var _body := MeshInstance3D.new()
var _shade := MeshInstance3D.new()
var _owner: StringName
var _rows: Array = []
var _shown := Vector2i(-1, -1)


func _init(view: Gen4MapView, id: int) -> void:
	_view = view
	_next += 1
	_owner = StringName("sprite:%d" % _next)
	for part: MeshInstance3D in [_shade, _body]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = MARGIN
		add_child(part)
	set_shade_aside(shade_aside)
	wear(id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and sheet != null:
		sheet.atlas.forget_model(_owner)


func wear(id: int) -> bool: ## Another graphics id, false when it shows nothing.
	if id == graphics:
		return sheet != null
	graphics = id
	if sheet != null:
		_body.mesh = null
		sheet.atlas.forget_model(_owner)
	sheet = _view.sheet(id)
	_rows = []
	_shown = Vector2i(-1, -1)
	_shade.mesh = null
	_clip = null
	if sheet == null:
		return false
	_lay_out()
	if sheet.flat:
		_rows = sheet.atlas.rows_of(_owner, sheet.model.materials[0]["name"])
	if sheet.shadow > 0:
		_shade.mesh = _view.shadow_mesh(sheet.shadow)
	set_lift(lift)
	set_casts(casts)
	play(0)
	return true


func _lay_out() -> void: ## Its mesh, and what plays the sheet's animation files on it.
	var jointed: bool = sheet.clips.any(func(file: PackedByteArray) -> bool: return NdsModelJoints.parse(file) != null)
	var made: NdsModelMesh = sheet.bake(_owner, jointed)
	var materials: Array[ShaderMaterial] = sheet.atlas.more_materials() if jointed else sheet.atlas.materials
	if not sheet.clips.is_empty():
		_clip = NdsModelPlayer.new(sheet.atlas, sheet.model, _owner, sheet.texture_set, made)
		if jointed:
			_clip.materials = materials
		for file: PackedByteArray in sheet.clips:
			_clip.add(file, sheet.loops)
	_body.custom_aabb = Gen4MapViewProp.AROUND if jointed else AABB()
	_body.mesh = made.mesh(materials)


func place(at: Vector3) -> void: ## In tiles, half a tile in for the middle of one.
	position = at * Gen4MapView.TILE
	_shade.scale = _view.light.shade_size


func set_lift(value: Vector3) -> void:
	lift = value
	_body.position = value + (sheet.offset if sheet != null else Vector3.ZERO)


func set_shade_aside(value: Vector3) -> void:
	shade_aside = value
	_shade.position = SHADOW_AT + value


func set_tilt(value: float) -> void: ## `player_rotation.nsbta` turns the picture on the card; here the card itself turns.
	if value == 0.0 and tilt == 0.0:
		return
	tilt = value
	_body.basis = Basis(Vector3.BACK, deg_to_rad(-value))
	var middle: Vector3 = _body.mesh.get_aabb().get_center() if _body.mesh != null else Vector3.ZERO
	set_lift(lift)
	_body.position += _view.camera.global_basis * (middle - _body.basis * middle)


func set_casts(value: bool) -> void:
	casts = value
	_shade.visible = value and _shade.mesh != null
	_shade.scale = _view.light.shade_size


func set_shiny(value: bool) -> void:
	shiny = value
	_shown = Vector2i(-1, -1)
	_show()


func set_white(value: int) -> void:
	white = value
	_shown = Vector2i(-1, -1)
	_show()


func stretch(by: Vector2) -> void: ## Its card about its feet, and not the shadow.
	_body.scale = Vector3(by.x, by.y, 1.0)


func set_alpha(alpha: int) -> void: ## 0 to 31.
	if sheet == null:
		return
	for material: Dictionary in sheet.model.materials:
		for row: int in sheet.atlas.rows_of(_owner, material["name"]):
			sheet.atlas.set_alpha(row, alpha)
	sheet.atlas.commit()


func picture() -> Vector2i: ## The texture and the palette it shows now.
	return _shown


func play(which: int) -> void: ## `Billboard_SetAnimNum`, from its first frame.
	animation = which
	seek(0.0)


func seek(at: float) -> void: ## `Billboard_SetAnimFrameNum`: [param at] counts from the animation's first frame.
	var motion: Vector3i = _motion()
	frame = motion.x + at
	_show()


func progress() -> float: ## Frames since the animation's first.
	return frame - _motion().x


func advance(steps: float) -> bool: ## `AdvanceAnim`; true once an animation that does not loop is over.
	if _clip != null:
		_clip.step()
		sheet.atlas.commit()
		return _clip.is_done(0)
	var motion: Vector3i = _motion()
	var done: bool = sheet == null
	if frame < motion.x or frame > motion.y:
		frame = motion.x
	elif frame + steps > motion.y:
		done = motion.z != 0
		frame = motion.y if done else motion.x
	else:
		frame += steps
	_show()
	return done


func _motion() -> Vector3i:
	if sheet == null or sheet.motions.is_empty():
		return Vector3i.ZERO
	return sheet.motions[clampi(animation, 0, sheet.motions.size() - 1)]


func _show() -> void:
	if _rows.is_empty():
		return
	var now: Vector2i = sheet.picture_at(frame, shiny)
	if now != _shown:
		_shown = now
		sheet.atlas.set_picture(_rows, sheet.texture_set, now.x, now.y, white)
		sheet.atlas.commit()
